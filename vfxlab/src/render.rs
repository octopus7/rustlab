use crate::catalog::Effect;
use anyhow::{Result, bail};
use eframe::wgpu::{self, util::DeviceExt};
use std::sync::mpsc;

const FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8Unorm;
// The same files are counted once in a standalone effect's source footprint.
const SHARED_WGSL: [&str; 3] = [
    include_str!("common.wgsl"),
    include_str!("light.wgsl"),
    include_str!("screen.wgsl"),
];
pub const SHARED_BYTES: u64 =
    (SHARED_WGSL[0].len() + SHARED_WGSL[1].len() + SHARED_WGSL[2].len()) as u64;

#[derive(Clone, Copy, clap::Args)]
pub struct Camera {
    /// Horizontal orbit angle in degrees. 0 looks from +Z, 90 from +X.
    #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
    pub yaw: f32,
    /// Downward orbit angle in degrees (0..80).
    #[arg(long, default_value_t = 12.0)]
    pub pitch: f32,
    /// Dolly magnification (0.5..2).
    #[arg(long, default_value_t = 1.0)]
    pub zoom: f32,
}

impl Camera {
    pub fn validate(&self) -> Result<()> {
        anyhow::ensure!(self.yaw.is_finite(), "expected a finite yaw");
        anyhow::ensure!(
            (0.0..=80.0).contains(&self.pitch),
            "pitch must be 0..80 degrees"
        );
        anyhow::ensure!((0.5..=2.0).contains(&self.zoom), "zoom must be 0.5..2.0");
        Ok(())
    }
}

pub struct Noise {
    view: wgpu::TextureView,
    sampler: wgpu::Sampler,
}

impl Noise {
    pub fn new(device: &wgpu::Device, queue: &wgpu::Queue) -> Self {
        // Fixed seed keeps the world identical across threads, runs and viewpoints.
        let mut state = 0x12ce_45d7_u32;
        let bytes: Vec<u8> = (0..64 * 64 * 64)
            .map(|_| {
                state ^= state << 13;
                state ^= state >> 17;
                state ^= state << 5;
                (state >> 24) as u8
            })
            .collect();
        let texture = device.create_texture_with_data(
            queue,
            &wgpu::TextureDescriptor {
                label: Some("noise"),
                size: wgpu::Extent3d {
                    width: 64,
                    height: 64,
                    depth_or_array_layers: 64,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: wgpu::TextureDimension::D3,
                format: wgpu::TextureFormat::R8Unorm,
                usage: wgpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            &bytes,
        );
        let sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            address_mode_u: wgpu::AddressMode::Repeat,
            address_mode_v: wgpu::AddressMode::Repeat,
            address_mode_w: wgpu::AddressMode::Repeat,
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            ..Default::default()
        });
        Self {
            view: texture.create_view(&Default::default()),
            sampler,
        }
    }
}

pub struct Scene {
    pipeline: wgpu::RenderPipeline,
    uniform: wgpu::Buffer,
    group: wgpu::BindGroup,
}

impl Scene {
    pub fn compile(device: &wgpu::Device, noise: &Noise, effect: &Effect) -> Result<Self> {
        Self::compile_source(device, noise, effect, &effect.source()?)
    }

    pub fn compile_source(
        device: &wgpu::Device,
        noise: &Noise,
        effect: &Effect,
        wgsl: &str,
    ) -> Result<Self> {
        // Put user code first so diagnostics refer to the original WGSL line numbers.
        let [common, light, screen] = SHARED_WGSL;
        let source = [wgsl, common, light, screen].join("\n");
        let scope = device.push_error_scope(wgpu::ErrorFilter::Validation);
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(&effect.id),
            source: wgpu::ShaderSource::Wgsl(source.into()),
        });
        let layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: None,
            entries: &[
                wgpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Buffer {
                        ty: wgpu::BufferBindingType::Uniform,
                        has_dynamic_offset: false,
                        min_binding_size: wgpu::BufferSize::new(32),
                    },
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 1,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Texture {
                        sample_type: wgpu::TextureSampleType::Float { filterable: true },
                        view_dimension: wgpu::TextureViewDimension::D3,
                        multisampled: false,
                    },
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 2,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                    count: None,
                },
            ],
        });
        let pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: None,
            bind_group_layouts: &[Some(&layout)],
            immediate_size: 0,
        });
        let pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some(&effect.id),
            layout: Some(&pipeline_layout),
            vertex: wgpu::VertexState {
                module: &shader,
                entry_point: Some("vs_main"),
                compilation_options: Default::default(),
                buffers: &[],
            },
            fragment: Some(wgpu::FragmentState {
                module: &shader,
                entry_point: Some("fs_main"),
                compilation_options: Default::default(),
                targets: &[Some(FORMAT.into())],
            }),
            primitive: Default::default(),
            depth_stencil: None,
            multisample: Default::default(),
            multiview_mask: None,
            cache: None,
        });
        if let Some(err) = pollster::block_on(scope.pop()) {
            bail!("{err}");
        }
        let uniform = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some(&effect.id),
            size: 32,
            mapped_at_creation: false,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
        });
        let group = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &layout,
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: uniform.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 1,
                    resource: wgpu::BindingResource::TextureView(&noise.view),
                },
                wgpu::BindGroupEntry {
                    binding: 2,
                    resource: wgpu::BindingResource::Sampler(&noise.sampler),
                },
            ],
        });
        Ok(Self {
            pipeline,
            group,
            uniform,
        })
    }

    pub fn draw(
        &self,
        queue: &wgpu::Queue,
        encoder: &mut wgpu::CommandEncoder,
        target: &wgpu::Texture,
        time: f32,
        camera: Camera,
    ) {
        let values = [
            target.width() as f32,
            target.height() as f32,
            time,
            1.75 / camera.zoom,
            camera.yaw.rem_euclid(360.0).to_radians(),
            camera.pitch.to_radians(),
            0.0,
            0.0,
        ];
        queue.write_buffer(
            &self.uniform,
            0,
            values.map(f32::to_le_bytes).as_flattened(),
        );
        let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
            color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                view: &target.create_view(&Default::default()),
                resolve_target: None,
                ops: wgpu::Operations::default(),
                depth_slice: None,
            })],
            ..Default::default()
        });
        pass.set_pipeline(&self.pipeline);
        pass.set_bind_group(0, &self.group, &[]);
        pass.draw(0..3, 0..1);
    }
}

pub fn texture(device: &wgpu::Device, width: u32, height: u32) -> wgpu::Texture {
    device.create_texture(&wgpu::TextureDescriptor {
        label: None,
        size: wgpu::Extent3d {
            width,
            height,
            depth_or_array_layers: 1,
        },
        mip_level_count: 1,
        sample_count: 1,
        dimension: wgpu::TextureDimension::D2,
        format: FORMAT,
        usage: wgpu::TextureUsages::RENDER_ATTACHMENT
            | wgpu::TextureUsages::TEXTURE_BINDING
            | wgpu::TextureUsages::COPY_SRC,
        view_formats: &[],
    })
}

const SIDE: u32 = 480;
const ROW: usize = SIDE as usize * 4;

/// One reusable render target and padded readback buffer per capture worker.
pub struct CaptureTarget<'a> {
    device: &'a wgpu::Device,
    queue: &'a wgpu::Queue,
    texture: wgpu::Texture,
    readback: wgpu::Buffer,
    pitch: u32,
    pub image: image::RgbaImage,
}

impl<'a> CaptureTarget<'a> {
    pub fn new(device: &'a wgpu::Device, queue: &'a wgpu::Queue) -> Self {
        let pitch = (ROW as u32).next_multiple_of(wgpu::COPY_BYTES_PER_ROW_ALIGNMENT);
        let readback = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: (pitch * SIDE) as u64,
            usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        Self {
            device,
            queue,
            texture: texture(device, SIDE, SIDE),
            readback,
            pitch,
            image: image::RgbaImage::new(SIDE, SIDE),
        }
    }

    pub fn render(&mut self, scene: &Scene, time: f32, camera: Camera) -> Result<()> {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        scene.draw(self.queue, &mut encoder, &self.texture, time, camera);
        encoder.copy_texture_to_buffer(
            self.texture.as_image_copy(),
            wgpu::TexelCopyBufferInfo {
                buffer: &self.readback,
                layout: wgpu::TexelCopyBufferLayout {
                    bytes_per_row: Some(self.pitch),
                    ..Default::default()
                },
            },
            self.texture.size(),
        );
        let submission = self.queue.submit([encoder.finish()]);
        let (tx, rx) = mpsc::channel();
        self.readback
            .slice(..)
            .map_async(wgpu::MapMode::Read, move |r| {
                let _ = tx.send(r);
            });
        self.device.poll(wgpu::PollType::Wait {
            submission_index: Some(submission),
            timeout: None,
        })?;
        rx.recv()??;
        let bytes = self.readback.slice(..).get_mapped_range()?;
        for (row, src) in self
            .image
            .as_chunks_mut::<ROW>()
            .0
            .iter_mut()
            .zip(bytes.chunks_exact(self.pitch as usize))
        {
            row.copy_from_slice(&src[..ROW]);
        }
        drop(bytes);
        self.readback.unmap();
        Ok(())
    }
}
