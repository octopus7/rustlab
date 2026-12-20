use crate::{
    effect::{Camera, Effect, Settings},
    mesh::{Mesh, Vertex},
};
use eframe::wgpu::{self as gpu, util::DeviceExt};
use glam::vec3;
use skillbook::render::{AA, Bloom, DEPTH, Film, HDR};

/// Linear RGB, from cooling embers to the blue-white center of a fireball.
/// The lookup is indexed by relative heat, independent of HDR brightness.
fn heat_ramp() -> [[u8; 4]; 256] {
    let stops = [
        (0.00, vec3(0.05, 0.001, 0.002)),
        (0.25, vec3(0.74, 0.006, 0.007)),
        (0.50, vec3(1.00, 0.095, 0.003)),
        (0.72, vec3(1.00, 0.600, 0.016)),
        (0.86, vec3(1.00, 0.950, 0.480)),
        (1.00, vec3(0.28, 0.720, 1.000)),
    ];
    std::array::from_fn(|i| {
        let heat = i as f32 / 255.;
        let end = stops.partition_point(|&(t, _)| t < heat).max(1);
        let (a, cold) = stops[end - 1];
        let (b, hot) = stops[end];
        let color = cold.lerp(hot, (heat - a) / (b - a));
        color
            .extend(1.)
            .to_array()
            .map(|v| (v * 255.).round() as u8)
    })
}

pub struct Scene {
    pub settings: Settings,
    group: gpu::BindGroup,
}

pub struct Renderer {
    film: Film,
    bloom: Bloom,
    pipeline: gpu::RenderPipeline,
    camera: gpu::Buffer,
    ramp: gpu::TextureView,
    mesh: Mesh,
    vertices: Option<gpu::Buffer>,
}

impl Renderer {
    pub fn new(device: &gpu::Device, queue: &gpu::Queue, size: [u32; 2]) -> Self {
        let shader = device.create_shader_module(gpu::include_wgsl!("scene.wgsl"));
        let pipeline = device.create_render_pipeline(&gpu::RenderPipelineDescriptor {
            label: Some("ClassicFX"),
            layout: None,
            vertex: gpu::VertexState {
                module: &shader,
                entry_point: Some("vertex"),
                compilation_options: Default::default(),
                buffers: &[Some(gpu::VertexBufferLayout {
                    array_stride: size_of::<Vertex>() as u64,
                    step_mode: gpu::VertexStepMode::Vertex,
                    attributes: &const {
                        gpu::vertex_attr_array![0=>Float32x3, 1=>Float32x2, 2=>Float32x3, 3=>Uint32, 4=>Float32x4]
                    },
                })],
            },
            fragment: Some(gpu::FragmentState {
                module: &shader,
                entry_point: Some("fragment"),
                compilation_options: Default::default(),
                targets: &[Some(gpu::ColorTargetState {
                    format: HDR,
                    blend: Some(gpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),
                    write_mask: gpu::ColorWrites::ALL,
                })],
            }),
            primitive: Default::default(),
            depth_stencil: Some(gpu::DepthStencilState {
                format: DEPTH,
                depth_write_enabled: Some(false),
                depth_compare: Some(gpu::CompareFunction::LessEqual),
                stencil: Default::default(),
                bias: Default::default(),
            }),
            multisample: gpu::MultisampleState {
                count: AA,
                ..Default::default()
            },
            multiview_mask: None,
            cache: None,
        });
        let camera = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("View projection"),
            size: size_of::<glam::Mat4>() as u64,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let ramp = device
            .create_texture_with_data(
                queue,
                &gpu::TextureDescriptor {
                    label: Some("Fire temperature"),
                    size: gpu::Extent3d {
                        width: 256,
                        height: 1,
                        depth_or_array_layers: 1,
                    },
                    dimension: gpu::TextureDimension::D1,
                    format: gpu::TextureFormat::Rgba8Unorm,
                    mip_level_count: 1,
                    sample_count: 1,
                    usage: gpu::TextureUsages::TEXTURE_BINDING,
                    view_formats: &[],
                },
                Default::default(),
                bytemuck::cast_slice(&heat_ramp()),
            )
            .create_view(&Default::default());
        let bloom = Bloom::new(device);
        let film = Film::new(device, &bloom, size);
        Self {
            film,
            bloom,
            pipeline,
            camera,
            ramp,
            mesh: Mesh::default(),
            vertices: None,
        }
    }

    pub fn prepare(&self, device: &gpu::Device, queue: &gpu::Queue, effect: Effect) -> Scene {
        let atlas = device.create_texture_with_data(
            queue,
            &gpu::TextureDescriptor {
                label: Some("ClassicFX masks"),
                size: gpu::Extent3d {
                    width: effect.atlas.width(),
                    height: effect.atlas.height(),
                    depth_or_array_layers: 1,
                },
                dimension: gpu::TextureDimension::D2,
                format: gpu::TextureFormat::R8Unorm,
                mip_level_count: 1,
                sample_count: 1,
                usage: gpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            &effect.atlas,
        );
        let sampler = device.create_sampler(&gpu::SamplerDescriptor {
            mag_filter: gpu::FilterMode::Linear,
            min_filter: gpu::FilterMode::Linear,
            ..Default::default()
        });
        let group = device.create_bind_group(&gpu::BindGroupDescriptor {
            label: None,
            layout: &self.pipeline.get_bind_group_layout(0),
            entries: &[
                gpu::BindGroupEntry {
                    binding: 0,
                    resource: self.camera.as_entire_binding(),
                },
                gpu::BindGroupEntry {
                    binding: 1,
                    resource: gpu::BindingResource::TextureView(
                        &atlas.create_view(&Default::default()),
                    ),
                },
                gpu::BindGroupEntry {
                    binding: 2,
                    resource: gpu::BindingResource::Sampler(&sampler),
                },
                gpu::BindGroupEntry {
                    binding: 3,
                    resource: gpu::BindingResource::TextureView(&self.ramp),
                },
            ],
        });
        Scene {
            settings: effect.settings,
            group,
        }
    }

    pub fn image(&self) -> &gpu::Texture {
        self.film.image()
    }

    pub fn resize(&mut self, device: &gpu::Device, size: [u32; 2]) -> bool {
        if [self.image().width(), self.image().height()] == size {
            return false;
        }
        self.film = Film::new(device, &self.bloom, size);
        true
    }

    pub fn draw(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        scene: &Scene,
        camera: Camera,
        time: f32,
    ) -> gpu::CommandEncoder {
        let aspect = self.image().width() as f32 / self.image().height() as f32;
        let matrix = self.mesh.frame(&scene.settings, camera, aspect, time);
        queue.write_buffer(&self.camera, 0, bytemuck::bytes_of(&matrix));
        let data = bytemuck::cast_slice(&self.mesh.vertices);
        // Bursts and live count changes can add geometry at any point in a loop.
        if self
            .vertices
            .as_ref()
            .is_some_and(|v| v.size() < data.len() as u64)
        {
            self.vertices = None;
        }
        let buffer = self.vertices.get_or_insert_with(|| {
            device.create_buffer(&gpu::BufferDescriptor {
                label: Some("ClassicFX geometry"),
                size: data.len().next_power_of_two() as u64,
                usage: gpu::BufferUsages::VERTEX | gpu::BufferUsages::COPY_DST,
                mapped_at_creation: false,
            })
        });
        queue.write_buffer(buffer, 0, data);
        let mut encoder = device.create_command_encoder(&Default::default());
        self.film.record(&mut encoder, &self.bloom, |pass| {
            pass.set_pipeline(&self.pipeline);
            pass.set_bind_group(0, &scene.group, &[]);
            pass.set_vertex_buffer(0, buffer.slice(..));
            pass.draw(0..self.mesh.vertices.len() as u32, 0..1);
        });
        encoder
    }
}
