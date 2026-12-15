//! Asset-driven outdoor stage. The same HDR target and bloom are used by the rig viewer.
mod batch;
mod lens;

use self::{
    batch::{Batch, DrawList},
    lens::Lens,
};
use crate::{
    data::{Effect, curve},
    engine::{self, Controls},
};
use anyhow::Result;
use bytemuck::{Pod, Zeroable};
use eframe::wgpu::{self as gpu, util::DeviceExt};
use glam::{Mat4, Vec3, Vec4};
use image::RgbaImage;
use skillbook::{
    camera::Camera,
    render::{AA, Bloom, DEPTH, Film, HDR},
};
use std::sync::OnceLock;

const SHARED: &str = include_str!("shared.wgsl");
const LAND: &str = include_str!("land.wgsl");
const GEOMETRY: &str = include_str!("geometry.wgsl");
const IDENTITY: &str = "fn warp(local:vec3f,uv:vec2f,fx:vec4f,t:f32)->vec3f {return local;}";

pub fn source(effect: &Effect) -> String {
    let warp = if effect
        .material
        .split_whitespace()
        .collect::<Vec<_>>()
        .windows(2)
        .any(|pair| pair[0] == "fn" && pair[1].split('(').next() == Some("warp"))
    {
        ""
    } else {
        IDENTITY
    };
    [SHARED, GEOMETRY, &effect.material, warp].join("\n")
}

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
struct Environment {
    camera: Mat4,
    sun: Mat4,
    eye: Vec4,
    right: Vec4,
    up: Vec4,
    sight: Vec4,
    flash: Vec4,
    anchors: [Vec4; 8],
    lights: [Vec4; 8],
}

#[derive(Default)]
struct Lighting {
    points: Vec<(Vec4, Vec3)>,
    flash: Vec3,
}
impl Lighting {
    fn environment(&mut self, lens: &Lens, t: f32, landscape: bool) -> Environment {
        let [x, y] = lens.extents;
        let view = &lens.view;
        let mut env = Environment {
            camera: view.matrix,
            sun: lens.shadow,
            eye: view.eye.extend(t),
            right: view.right.extend(x),
            up: view.up.extend(y),
            sight: lens.forward.extend(landscape as u8 as f32),
            flash: self.flash.extend(0.),
            ..Environment::zeroed()
        };
        self.points
            .sort_by(|a, b| b.1.max_element().total_cmp(&a.1.max_element()));
        for (i, &(p, rgb)) in self.points.iter().take(8).enumerate() {
            env.anchors[i] = p;
            env.lights[i] = rgb.extend(0.);
        }
        env
    }
}

#[derive(Clone, Copy, PartialEq)]
enum Pass {
    Solid,
    Alpha,
    Shadow,
    Land,
}

fn pipeline(
    device: &gpu::Device,
    shader: &gpu::ShaderModule,
    layout: Option<&gpu::PipelineLayout>,
    kind: Pass,
) -> gpu::RenderPipeline {
    let shadow = kind == Pass::Shadow;
    let buffers = [Some(gpu::VertexBufferLayout {
        array_stride: 8,
        step_mode: gpu::VertexStepMode::Vertex,
        attributes: &const { gpu::vertex_attr_array![0=>Uint32x2] },
    })];
    let targets = [Some(gpu::ColorTargetState {
        format: HDR,
        write_mask: gpu::ColorWrites::ALL,
        blend: (kind == Pass::Alpha).then_some(gpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),
    })];
    device.create_render_pipeline(&gpu::RenderPipelineDescriptor {
        label: Some("World • geometry and landscape"),
        layout,
        vertex: gpu::VertexState {
            module: shader,
            entry_point: Some(if shadow { "shadow" } else { "vertex" }),
            buffers: if kind == Pass::Land { &[] } else { &buffers },
            compilation_options: Default::default(),
        },
        fragment: (!shadow).then_some(gpu::FragmentState {
            module: shader,
            entry_point: Some("fragment"),
            targets: &targets,
            compilation_options: Default::default(),
        }),
        primitive: Default::default(),
        depth_stencil: Some(gpu::DepthStencilState {
            format: DEPTH,
            depth_write_enabled: Some(kind != Pass::Alpha),
            depth_compare: Some(gpu::CompareFunction::LessEqual),
            stencil: Default::default(),
            bias: if shadow {
                gpu::DepthBiasState {
                    constant: 3,
                    slope_scale: 1.75,
                    clamp: 0.,
                }
            } else {
                Default::default()
            },
        }),
        multisample: gpu::MultisampleState {
            count: if shadow { 1 } else { AA },
            ..Default::default()
        },
        multiview_mask: None,
        cache: None,
    })
}

fn bind<'a, const N: usize>(
    device: &gpu::Device,
    layout: &gpu::BindGroupLayout,
    resources: [gpu::BindingResource<'a>; N],
) -> gpu::BindGroup {
    let entries = resources
        .into_iter()
        .enumerate()
        .map(|(i, resource)| gpu::BindGroupEntry {
            binding: i as u32,
            resource,
        })
        .collect::<Vec<_>>();
    device.create_bind_group(&gpu::BindGroupDescriptor {
        label: None,
        layout,
        entries: &entries,
    })
}

// Generate just the levels on which tiles still have exact boundaries.
// Atlas RGB is linear and premultiplied before filtering. All source PNGs
// stay unassociated for handoff. Material maps keep four independent channels.
fn mipmap(
    device: &gpu::Device,
    queue: &gpu::Queue,
    map: &RgbaImage,
    atlas: Option<[u32; 2]>,
) -> gpu::TextureView {
    let mut pixels = map.as_raw().clone();
    if atlas.is_some() {
        for pixel in pixels.as_chunks_mut::<4>().0 {
            let alpha = pixel[3] as u16;
            for c in &mut pixel[..3] {
                *c = ((*c as u16 * alpha + 127) / 255) as u8;
            }
        }
    }
    let (width, height) = map.dimensions();
    let [cols, rows] = atlas.unwrap_or([1, 1]);
    let mut x = width as usize;
    let mut y = height as usize;
    let mut offset = 0;
    let mut levels = 1;
    let limit = if atlas.is_some() { 8 } else { 1 };
    while x.is_multiple_of(2 * cols as usize)
        && y.is_multiple_of(2 * rows as usize)
        && x / cols as usize > limit
        && y / rows as usize > limit
    {
        let start = pixels.len();
        pixels.resize(start + x * y, 0);
        for j in 0..y / 2 {
            for i in 0..x / 2 {
                let index = offset + 8 * (j * x + i);
                let out = start + 4 * (j * (x / 2) + i);
                for k in 0..4 {
                    let a = index + k;
                    let b = a + x * 4;
                    pixels[out + k] = ((pixels[a] as u16
                        + pixels[a + 4] as u16
                        + pixels[b] as u16
                        + pixels[b + 4] as u16
                        + 2)
                        / 4) as u8;
                }
            }
        }
        x /= 2;
        y /= 2;
        levels += 1;
        offset = start;
    }
    device
        .create_texture_with_data(
            queue,
            &gpu::TextureDescriptor {
                label: Some("World • filtered atlas"),
                size: gpu::Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
                mip_level_count: levels,
                sample_count: 1,
                dimension: gpu::TextureDimension::D2,
                format: gpu::TextureFormat::Rgba8Unorm,
                usage: gpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            &pixels,
        )
        .create_view(&Default::default())
}

struct Landscape {
    sky: gpu::RenderPipeline,
    group: gpu::BindGroup,
    shadow: gpu::TextureView,
}

impl Landscape {
    fn new(device: &gpu::Device, queue: &gpu::Queue, uniform: &gpu::Buffer) -> Self {
        use gpu::BindingResource::{Sampler as S, TextureView as T};
        static MAPS: OnceLock<[RgbaImage; 3]> = OnceLock::new();
        let maps = MAPS.get_or_init(|| {
            const MAPS: [&[u8]; 3] = [
                include_bytes!("../../../../general/stage/terrain.png"),
                include_bytes!("../../../../general/stage/range.png"),
                include_bytes!("../../../../general/stage/cirrus.png"),
            ];
            MAPS.map(|bytes| {
                image::load_from_memory(bytes)
                    .expect("Bundled stage texture")
                    .into_rgba8()
            })
        });
        let ground = mipmap(device, queue, &maps[0], None);
        let horizon = engine::upload(device, queue, &maps[1]);
        let clouds = mipmap(device, queue, &maps[2], None);
        let shadow = device
            .create_texture(&gpu::TextureDescriptor {
                label: Some("World • ground shadows"),
                size: gpu::Extent3d {
                    width: 2048,
                    height: 2048,
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: gpu::TextureDimension::D2,
                format: DEPTH,
                usage: gpu::TextureUsages::RENDER_ATTACHMENT | gpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            })
            .create_view(&Default::default());
        let sampler = device.create_sampler(&gpu::SamplerDescriptor {
            address_mode_u: gpu::AddressMode::Repeat,
            address_mode_v: gpu::AddressMode::Repeat,
            min_filter: gpu::FilterMode::Linear,
            mag_filter: gpu::FilterMode::Linear,
            mipmap_filter: gpu::MipmapFilterMode::Linear,
            anisotropy_clamp: 4,
            ..Default::default()
        });
        let compare = device.create_sampler(&gpu::SamplerDescriptor {
            compare: Some(gpu::CompareFunction::LessEqual),
            min_filter: gpu::FilterMode::Linear,
            mag_filter: gpu::FilterMode::Linear,
            ..Default::default()
        });
        let shader = device.create_shader_module(gpu::ShaderModuleDescriptor {
            label: Some("World • landscape"),
            source: gpu::ShaderSource::Wgsl([SHARED, LAND].join("\n").into()),
        });
        let sky = pipeline(device, &shader, None, Pass::Land);
        let group = bind(
            device,
            &sky.get_bind_group_layout(0),
            [
                uniform.as_entire_binding(),
                T(&ground),
                T(&horizon),
                T(&clouds),
                S(&sampler),
                T(&shadow),
                S(&compare),
            ],
        );
        Self { sky, group, shadow }
    }
}

pub struct Stage {
    pub effect: Effect,
    transparent: bool,
    output: Film,
    bloom: Bloom,
    landscape: Landscape,
    uniform: gpu::Buffer,
    banks: Vec<Batch>,
    draws: DrawList,
}

impl Stage {
    pub fn new(
        device: &gpu::Device,
        queue: &gpu::Queue,
        size: [u32; 2],
        effect: Effect,
        transparent: bool,
    ) -> Result<Self> {
        engine::validate_shader(&effect)?;
        engine::check_source(&[SHARED, LAND].join("\n"))?;
        let scope = device.push_error_scope(gpu::ErrorFilter::Validation);
        let bloom = if transparent {
            Bloom::cutout(device)
        } else {
            Bloom::new(device)
        };
        let output = Film::new(device, &bloom, size);
        let uniform = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("World • view and lighting"),
            size: size_of::<Environment>() as u64,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let landscape = Landscape::new(device, queue, &uniform);
        let banks = std::iter::once(&effect)
            .chain(effect.overlay.as_deref())
            .map(|e| Batch::new(device, queue, &uniform, e))
            .collect();
        if let Some(err) = pollster::block_on(scope.pop()) {
            anyhow::bail!("{err}");
        }
        Ok(Self {
            effect,
            transparent,
            output,
            bloom,
            landscape,
            uniform,
            banks,
            draws: DrawList::default(),
        })
    }
    pub fn image(&self) -> &gpu::Texture {
        self.output.image()
    }
    pub fn resize(&mut self, device: &gpu::Device, size: [u32; 2]) -> bool {
        if [self.image().width(), self.image().height()] == size {
            return false;
        }
        self.output = Film::new(device, &self.bloom, size);
        true
    }
    pub fn draw(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        encoder: &mut gpu::CommandEncoder,
        t: f32,
        camera: Camera,
        controls: &Controls,
    ) {
        let t = t.rem_euclid(4.);
        let aspect = self.image().width() as f32 / self.image().height() as f32;
        let lens = Lens::new(
            self.effect
                .clip
                .as_ref()
                .unwrap()
                .shot(controls.fixed_shot.unwrap_or(t)),
            aspect,
            camera,
        );
        let mut enabled = &controls.enabled[..];
        let mut light = Lighting::default();
        for (i, e) in std::iter::once(&self.effect)
            .chain(self.effect.overlay.as_deref())
            .enumerate()
        {
            let placement = if i == 0 {
                Default::default()
            } else {
                controls.placement
            };
            // Keep the master four-second loop. A delayed overlay stays silent
            // until its first key instead of wrapping the tail to the start.
            let local_time = t - placement.delay;
            let k = controls
                .intensity
                .unwrap_or_else(|| curve(&e.info.curve, local_time));
            self.banks[i].prepare(
                queue,
                e.clip.as_ref().unwrap(),
                i,
                &lens,
                local_time,
                k,
                placement,
                enabled,
                &mut self.draws,
                &mut light,
            );
            enabled = &enabled[e.info.layers.len()..];
        }
        self.draws.upload(device, queue);
        let mut sky = light.environment(&lens, t, controls.material);
        sky.flash.w = self.transparent as u8 as f32;
        queue.write_buffer(&self.uniform, 0, bytemuck::bytes_of(&sky));
        {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                label: Some("World • directional shadow"),
                depth_stencil_attachment: Some(gpu::RenderPassDepthStencilAttachment {
                    view: &self.landscape.shadow,
                    depth_ops: Some(gpu::Operations {
                        load: gpu::LoadOp::Clear(1.),
                        store: gpu::StoreOp::Store,
                    }),
                    stencil_ops: None,
                }),
                ..Default::default()
            });
            self.draws.draw(&mut pass, &self.banks, Pass::Shadow);
        }
        self.output.record(encoder, &self.bloom, |pass| {
            pass.set_pipeline(&self.landscape.sky);
            pass.set_bind_group(0, &self.landscape.group, &[]);
            pass.draw(0..3, 0..1);
            self.draws.draw(pass, &self.banks, Pass::Solid);
            self.draws.draw(pass, &self.banks, Pass::Alpha);
        });
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn landscape_is_valid_wgsl() {
        super::engine::check_source(&[super::SHARED, super::LAND].join("\n")).unwrap();
    }
}
