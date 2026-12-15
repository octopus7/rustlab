use crate::{
    actors::Pose,
    book::{Cast, Skill, hash, sample},
    camera::Camera,
    mesh::{Frame, Instance, Library, Shape, Solids, Surface as Paint, Vertex},
    stage,
};
use anyhow::Result;
use bytemuck::{Pod, Zeroable};
use eframe::wgpu::{self as gpu, util::DeviceExt};
use glam::{Mat4, Vec3, Vec4, vec3};
use std::ops::Range;
use std::sync::Arc;

pub const HDR: gpu::TextureFormat = gpu::TextureFormat::Rgba16Float;
const DISPLAY: gpu::TextureFormat = gpu::TextureFormat::Rgba8Unorm;
pub const DEPTH: gpu::TextureFormat = gpu::TextureFormat::Depth32Float;
pub const AA: u32 = 4;
const SHADOW: u32 = 2048;

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
struct Globals {
    view: Mat4,
    unproject: Mat4,
    daylight: Mat4,
    eye_time: Vec4,
    sun: Vec4,
    phase: Vec4,
    right: Vec4,
    up: Vec4,
    joints: [Vec4; 32],
    occluders: [Vec4; 30],
}

fn texture(
    device: &gpu::Device,
    name: &str,
    [width, height]: [u32; 2],
    format: gpu::TextureFormat,
    samples: u32,
) -> gpu::Texture {
    let mut usage = gpu::TextureUsages::RENDER_ATTACHMENT;
    if samples == 1 {
        usage |= gpu::TextureUsages::TEXTURE_BINDING;
    }
    if format == DISPLAY {
        usage |= gpu::TextureUsages::COPY_SRC;
    }
    device.create_texture(&gpu::TextureDescriptor {
        label: Some(name),
        size: gpu::Extent3d {
            width,
            height,
            depth_or_array_layers: 1,
        },
        mip_level_count: 1,
        sample_count: samples,
        dimension: gpu::TextureDimension::D2,
        format,
        usage,
        view_formats: &[],
    })
}

fn noise(device: &gpu::Device, queue: &gpu::Queue) -> gpu::TextureView {
    let bytes = (0..64 * 64 * 64)
        .map(|i| (255. * hash(i)) as u8)
        .collect::<Vec<_>>();
    device
        .create_texture_with_data(
            queue,
            &gpu::TextureDescriptor {
                label: Some("Grain"),
                size: gpu::Extent3d {
                    width: 64,
                    height: 64,
                    depth_or_array_layers: 64,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: gpu::TextureDimension::D3,
                format: gpu::TextureFormat::R8Unorm,
                usage: gpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            &bytes,
        )
        .create_view(&Default::default())
}

#[derive(Clone, Copy, PartialEq)]
enum Pass {
    Shadow,
    MaskedShadow,
    Sky,
    Model,
    Magic,
    Mirror,
    Glint,
    Extract,
    Reduce,
    Spread,
    Grade,
    Cutout,
    Emblem,
}

fn pipeline(device: &gpu::Device, shader: &gpu::ShaderModule, pass: Pass) -> gpu::RenderPipeline {
    use Pass::*;
    let solid=[
        gpu::VertexBufferLayout{
            array_stride:size_of::<Vertex>() as u64,step_mode:gpu::VertexStepMode::Vertex,
            attributes:&const {gpu::vertex_attr_array![0=>Float32x3,1=>Float32x3]},
        },
        gpu::VertexBufferLayout{
            array_stride:size_of::<Instance>() as u64,step_mode:gpu::VertexStepMode::Instance,
            attributes:&const {gpu::vertex_attr_array![2=>Float32x4,3=>Float32x4,4=>Float32x4,5=>Float32x4,6=>Float32x4]},
        },
    ].map(Some);
    let particles = [gpu::VertexBufferLayout {
        array_stride: size_of::<[f32; 4]>() as u64,
        step_mode: gpu::VertexStepMode::Vertex,
        attributes: &const { gpu::vertex_attr_array![0=>Float32x4] },
    }]
    .map(Some);
    let (vs, fs, layouts) = match pass {
        Shadow => ("shadow_vs", "", solid.as_slice()),
        MaskedShadow => ("mask_vs", "mask_fs", solid.as_slice()),
        Model => ("object_vs", "object_fs", solid.as_slice()),
        Mirror => ("mirror_vs", "mirror_fs", solid.as_slice()),
        Glint => ("glint_vs", "fx_fs", particles.as_slice()),
        Sky => ("sky_vs", "sky_fs", &[][..]),
        Magic => ("fx_vs", "fx_fs", particles.as_slice()),
        Extract => ("full", "extract", &[][..]),
        Reduce => ("full", "reduce", &[][..]),
        Spread => ("full", "spread", &[][..]),
        Grade => ("full", "grade", &[][..]),
        Cutout => ("full", "cutout", &[][..]),
        Emblem => ("emblem_vs", "emblem_fs", &[][..]),
    };
    let msaa = matches!(pass, Sky | Model | Magic);
    let opacity = if matches!(pass, Magic | Glint) {
        gpu::BlendFactor::OneMinusSrcAlpha
    } else {
        gpu::BlendFactor::One
    };
    let blend = matches!(pass, Spread | Magic | Glint).then_some(gpu::BlendState {
        color: gpu::BlendComponent {
            src_factor: gpu::BlendFactor::One,
            dst_factor: opacity,
            operation: gpu::BlendOperation::Add,
        },
        alpha: gpu::BlendComponent::REPLACE,
    });
    let targets = [Some(gpu::ColorTargetState {
        format: if matches!(pass, Grade | Cutout | Emblem) {
            DISPLAY
        } else {
            HDR
        },
        blend,
        write_mask: gpu::ColorWrites::ALL,
    })];
    device.create_render_pipeline(&gpu::RenderPipelineDescriptor {
        label: Some(if pass == Shadow { vs } else { fs }),
        layout: None,
        vertex: gpu::VertexState {
            module: shader,
            entry_point: Some(vs),
            compilation_options: Default::default(),
            buffers: layouts,
        },
        fragment: (pass != Shadow).then_some(gpu::FragmentState {
            module: shader,
            entry_point: Some(fs),
            compilation_options: Default::default(),
            targets: if pass == MaskedShadow { &[] } else { &targets },
        }),
        primitive: gpu::PrimitiveState {
            cull_mode: match pass {
                Mirror => Some(gpu::Face::Front),
                Shadow | MaskedShadow | Model => Some(gpu::Face::Back),
                _ => None,
            },
            ..Default::default()
        },
        depth_stencil: (msaa || matches!(pass, Shadow | MaskedShadow | Mirror | Glint)).then_some(
            gpu::DepthStencilState {
                format: DEPTH,
                depth_write_enabled: Some(matches!(pass, Shadow | MaskedShadow | Model | Mirror)),
                depth_compare: Some(gpu::CompareFunction::LessEqual),
                stencil: Default::default(),
                bias: if matches!(pass, Shadow | MaskedShadow) {
                    gpu::DepthBiasState {
                        constant: 2,
                        slope_scale: 1.5,
                        clamp: 0.,
                    }
                } else {
                    Default::default()
                },
            },
        ),
        multisample: gpu::MultisampleState {
            count: if msaa { AA } else { 1 },
            ..Default::default()
        },
        multiview_mask: None,
        cache: None,
    })
}

fn bind<'a>(
    device: &gpu::Device,
    pipeline: &gpu::RenderPipeline,
    bindings: impl IntoIterator<Item = gpu::BindingResource<'a>>,
) -> gpu::BindGroup {
    let entries = bindings
        .into_iter()
        .enumerate()
        .map(|(i, resource)| gpu::BindGroupEntry {
            binding: i as u32,
            resource,
        })
        .collect::<Vec<_>>();
    device.create_bind_group(&gpu::BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    })
}

struct Program {
    pipeline: gpu::RenderPipeline,
    group: gpu::BindGroup,
}
impl Program {
    fn set(&self, pass: &mut gpu::RenderPass<'_>) {
        pass.set_pipeline(&self.pipeline);
        pass.set_bind_group(0, &self.group, &[]);
    }
}
pub struct Bloom {
    extract: gpu::RenderPipeline,
    reduce: gpu::RenderPipeline,
    spread: gpu::RenderPipeline,
    grade: gpu::RenderPipeline,
    sampler: gpu::Sampler,
}

impl Bloom {
    pub fn new(device: &gpu::Device) -> Self {
        Self::with_finish(device, Pass::Grade)
    }
    /// Keep the coverage of a scene rendered onto transparent black.
    pub fn cutout(device: &gpu::Device) -> Self {
        Self::with_finish(device, Pass::Cutout)
    }
    fn with_finish(device: &gpu::Device, grade: Pass) -> Self {
        let finish = device.create_shader_module(gpu::include_wgsl!("finish.wgsl"));
        Self {
            extract: pipeline(device, &finish, Pass::Extract),
            reduce: pipeline(device, &finish, Pass::Reduce),
            spread: pipeline(device, &finish, Pass::Spread),
            grade: pipeline(device, &finish, grade),
            sampler: linear_sampler(device, false, false),
        }
    }
}

struct Mirror {
    mirrored: gpu::TextureView,
    mirror_depth: gpu::TextureView,
    reflection: gpu::BindGroup,
}

/// Multisampled linear scene, bloom pyramid and display-ready output.
pub struct Film {
    scene: gpu::TextureView,
    depth: gpu::TextureView,
    hdr: gpu::TextureView,
    layers: Vec<gpu::TextureView>,
    down: Vec<gpu::BindGroup>,
    up: Vec<gpu::BindGroup>,
    finish: gpu::BindGroup,
    output: gpu::TextureView,
    image: gpu::Texture,
}

impl Mirror {
    fn new(device: &gpu::Device, b: &Bloom, model: &gpu::RenderPipeline, size: [u32; 2]) -> Self {
        use gpu::BindingResource::{Sampler, TextureView as View};
        let reflected = size.map(|v| (v / 2).max(1));
        let mirrored = texture(device, "Glaze", reflected, HDR, 1).create_view(&Default::default());
        let mirror_depth =
            texture(device, "Glaze depth", reflected, DEPTH, 1).create_view(&Default::default());
        let reflection = device.create_bind_group(&gpu::BindGroupDescriptor {
            label: None,
            layout: &model.get_bind_group_layout(1),
            entries: &[
                gpu::BindGroupEntry {
                    binding: 0,
                    resource: View(&mirrored),
                },
                gpu::BindGroupEntry {
                    binding: 1,
                    resource: Sampler(&b.sampler),
                },
            ],
        });
        Self {
            mirrored,
            mirror_depth,
            reflection,
        }
    }
}

impl Film {
    pub fn new(device: &gpu::Device, b: &Bloom, size: [u32; 2]) -> Self {
        use gpu::BindingResource::{Sampler, TextureView as View};
        let scene = texture(device, "Scene", size, HDR, AA).create_view(&Default::default());
        let depth = texture(device, "Depth", size, DEPTH, AA).create_view(&Default::default());
        let hdr = texture(device, "Resolve", size, HDR, 1).create_view(&Default::default());
        let image = texture(device, "Print", size, DISPLAY, 1);
        let output = image.create_view(&Default::default());
        let mut layers: Vec<gpu::TextureView> = Vec::new();
        let mut down = Vec::new();
        let mut up = Vec::new();
        for level in 1..=6 {
            let smaller = size.map(|v| (v >> level).max(1u32));
            let view = texture(device, "Bloom", smaller, HDR, 1).create_view(&Default::default());
            let src = layers.last().unwrap_or(&hdr);
            let kernel = if level == 1 { &b.extract } else { &b.reduce };
            down.push(bind(device, kernel, [View(src), Sampler(&b.sampler)]));
            if level > 1 {
                up.push(bind(device, &b.spread, [View(&view), Sampler(&b.sampler)]));
            }
            layers.push(view);
        }
        let finish = bind(
            device,
            &b.grade,
            [View(&hdr), Sampler(&b.sampler), View(&layers[0])],
        );
        Self {
            scene,
            depth,
            hdr,
            layers,
            down,
            up,
            finish,
            output,
            image,
        }
    }
    pub fn image(&self) -> &gpu::Texture {
        &self.image
    }

    pub fn record(
        &self,
        encoder: &mut gpu::CommandEncoder,
        b: &Bloom,
        draw: impl FnOnce(&mut gpu::RenderPass<'_>),
    ) {
        {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                label: Some("HDR scene"),
                color_attachments: &[Some(gpu::RenderPassColorAttachment {
                    view: &self.scene,
                    resolve_target: Some(&self.hdr),
                    depth_slice: None,
                    ops: gpu::Operations {
                        load: gpu::LoadOp::Clear(gpu::Color::BLACK),
                        store: gpu::StoreOp::Discard,
                    },
                })],
                depth_stencil_attachment: Some(gpu::RenderPassDepthStencilAttachment {
                    view: &self.depth,
                    stencil_ops: None,
                    depth_ops: Some(gpu::Operations {
                        load: gpu::LoadOp::Clear(1.),
                        store: gpu::StoreOp::Discard,
                    }),
                }),
                ..Default::default()
            });
            draw(&mut pass);
        }
        let mut fullscreen = |dst: &gpu::TextureView,
                              pipe: &gpu::RenderPipeline,
                              group: &gpu::BindGroup,
                              additive: bool| {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                color_attachments: &[Some(gpu::RenderPassColorAttachment {
                    view: dst,
                    resolve_target: None,
                    depth_slice: None,
                    ops: gpu::Operations {
                        load: if additive {
                            gpu::LoadOp::Load
                        } else {
                            gpu::LoadOp::Clear(gpu::Color::BLACK)
                        },
                        store: gpu::StoreOp::Store,
                    },
                })],
                ..Default::default()
            });
            pass.set_pipeline(pipe);
            pass.set_bind_group(0, group, &[]);
            pass.draw(0..3, 0..1);
        };
        for (i, group) in self.down.iter().enumerate() {
            fullscreen(
                &self.layers[i],
                if i == 0 { &b.extract } else { &b.reduce },
                group,
                false,
            );
        }
        for (i, group) in self.up.iter().enumerate().rev() {
            fullscreen(&self.layers[i], &b.spread, group, true);
        }
        fullscreen(&self.output, &b.grade, &self.finish, false);
    }
}

fn linear_sampler(device: &gpu::Device, repeat: bool, shadow: bool) -> gpu::Sampler {
    let mode = if repeat {
        gpu::AddressMode::Repeat
    } else {
        gpu::AddressMode::ClampToEdge
    };
    device.create_sampler(&gpu::SamplerDescriptor {
        address_mode_u: mode,
        address_mode_v: mode,
        address_mode_w: mode,
        mag_filter: gpu::FilterMode::Linear,
        min_filter: gpu::FilterMode::Linear,
        compare: shadow.then_some(gpu::CompareFunction::LessEqual),
        ..Default::default()
    })
}

/// Inputs for a stage performance. A texture-backed material can supply a
/// masked shadow pass and its own controls without using the skill catalog.
pub trait Performance {
    fn motion(&self) -> &Cast;
    fn target_time(&self, t: f32) -> f32 {
        t
    }
    fn duration(&self) -> f32;
    fn track(&self) -> &[[f32; 6]];
    fn shader(&self) -> String;
    fn surfaces(&self) -> &[[u32; 4]] {
        &[]
    }
    fn effects(&self) -> &[[u32; 4]] {
        &[]
    }
    fn material(&self) -> Option<(&gpu::TextureView, &gpu::Buffer)> {
        None
    }
}

impl Performance for Skill {
    fn motion(&self) -> &Cast {
        &self.motion
    }
    fn duration(&self) -> f32 {
        self.page.duration
    }
    fn track(&self) -> &[[f32; 6]] {
        &self.page.camera
    }
    fn shader(&self) -> String {
        self.shader()
    }
    fn surfaces(&self) -> &[[u32; 4]] {
        &self.page.surfaces
    }
    fn effects(&self) -> &[[u32; 4]] {
        &self.page.effects
    }
}

pub struct Renderer<S = Skill> {
    pub icon: gpu::Texture,
    uniform: gpu::Buffer,
    depth: gpu::TextureView,
    shadow: Program,
    sky: Program,
    objects: Program,
    magic: Program,
    mirror: Program,
    glint: Program,
    bloom: Bloom,
    surface: Film,
    glaze: Mirror,

    vertices: gpu::Buffer,
    indices: gpu::Buffer,
    ranges: Vec<Range<u32>>,
    instances: gpu::Buffer,
    particles: gpu::Buffer,
    solids: Solids,
    fx_count: u32,
    pub skill: Arc<S>,
    packed: Vec<Instance>,
}

fn dynamic_buffer(device: &gpu::Device, size: u64) -> gpu::Buffer {
    device.create_buffer(&gpu::BufferDescriptor {
        label: None,
        size,
        mapped_at_creation: false,
        usage: gpu::BufferUsages::VERTEX | gpu::BufferUsages::COPY_DST,
    })
}

fn upload(device: &gpu::Device, queue: &gpu::Queue, dst: &mut gpu::Buffer, data: &[u8]) {
    if data.len() as u64 > dst.size() {
        *dst = dynamic_buffer(device, data.len().next_power_of_two() as u64);
    }
    if !data.is_empty() {
        queue.write_buffer(dst, 0, data);
    }
}

impl<S: Performance> Renderer<S> {
    pub fn new(
        device: &gpu::Device,
        queue: &gpu::Queue,
        size: [u32; 2],
        skill: Arc<S>,
    ) -> Result<Self> {
        use gpu::BindingResource::{Sampler, TextureView as View};
        let scope = device.push_error_scope(gpu::ErrorFilter::Validation);
        let scene = device.create_shader_module(gpu::ShaderModuleDescriptor {
            label: Some("Skill and stage"),
            source: gpu::ShaderSource::Wgsl(skill.shader().into()),
        });
        if let Some(err) = pollster::block_on(scope.pop()) {
            anyhow::bail!("{err}")
        }
        let scope = device.push_error_scope(gpu::ErrorFilter::Validation);
        let uniform = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("Performance"),
            size: size_of::<Globals>() as u64,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let depth = texture(device, "Sunlight", [SHADOW, SHADOW], DEPTH, 1)
            .create_view(&Default::default());
        let grain = noise(device, queue);
        let cmp = linear_sampler(device, false, true);
        let repeat = linear_sampler(device, true, false);
        let material = skill.material();
        let make = |kind: Pass| {
            let pipeline = pipeline(device, &scene, kind);
            let group = match kind {
                Pass::Model | Pass::MaskedShadow | Pass::Mirror => {
                    let mut entries = vec![gpu::BindGroupEntry {
                        binding: 0,
                        resource: uniform.as_entire_binding(),
                    }];
                    if kind == Pass::Model {
                        for (index, resource) in
                            [View(&depth), Sampler(&cmp), View(&grain), Sampler(&repeat)]
                                .into_iter()
                                .enumerate()
                        {
                            entries.push(gpu::BindGroupEntry {
                                binding: 1 + index as u32,
                                resource,
                            });
                        }
                    }
                    if let Some((map, control)) = material {
                        for (index, resource) in
                            [View(map), Sampler(&repeat), control.as_entire_binding()]
                                .into_iter()
                                .enumerate()
                        {
                            entries.push(gpu::BindGroupEntry {
                                binding: 5 + index as u32,
                                resource,
                            });
                        }
                    }
                    device.create_bind_group(&gpu::BindGroupDescriptor {
                        label: None,
                        layout: &pipeline.get_bind_group_layout(0),
                        entries: &entries,
                    })
                }
                Pass::Sky => {
                    let entries = [
                        gpu::BindGroupEntry {
                            binding: 0,
                            resource: uniform.as_entire_binding(),
                        },
                        gpu::BindGroupEntry {
                            binding: 3,
                            resource: View(&grain),
                        },
                        gpu::BindGroupEntry {
                            binding: 4,
                            resource: Sampler(&repeat),
                        },
                    ];
                    device.create_bind_group(&gpu::BindGroupDescriptor {
                        label: None,
                        layout: &pipeline.get_bind_group_layout(0),
                        entries: &entries,
                    })
                }
                _ => bind(device, &pipeline, [uniform.as_entire_binding()]),
            };
            Program { pipeline, group }
        };
        let emblem = pipeline(device, &scene, Pass::Emblem);
        let shadow = make(if material.is_some() {
            Pass::MaskedShadow
        } else {
            Pass::Shadow
        });
        let sky = make(Pass::Sky);
        let objects = make(Pass::Model);
        let magic = make(Pass::Magic);
        let mirror = make(Pass::Mirror);
        let glint = make(Pass::Glint);
        let bloom = Bloom::new(device);
        let surface = Film::new(device, &bloom, size);
        let glaze = Mirror::new(device, &bloom, &objects.pipeline, size);
        if let Some(err) = pollster::block_on(scope.pop()) {
            anyhow::bail!("{err}")
        }
        let icon = texture(device, "Skill emblem", [384, 384], DISPLAY, 1);
        let mut encoder = device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                color_attachments: &[Some(gpu::RenderPassColorAttachment {
                    view: &icon.create_view(&Default::default()),
                    depth_slice: None,
                    resolve_target: None,
                    ops: gpu::Operations {
                        load: gpu::LoadOp::Clear(gpu::Color::TRANSPARENT),
                        store: gpu::StoreOp::Store,
                    },
                })],
                ..Default::default()
            });
            pass.set_pipeline(&emblem);
            pass.draw(0..3, 0..1);
        }
        queue.submit([encoder.finish()]);
        let mut library = Library::new();
        library.grids(skill.surfaces());
        let vertices = device.create_buffer_init(&gpu::util::BufferInitDescriptor {
            label: Some("Turned solids"),
            contents: bytemuck::cast_slice(&library.vertices),
            usage: gpu::BufferUsages::VERTEX,
        });
        let indices = device.create_buffer_init(&gpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&library.indices),
            usage: gpu::BufferUsages::INDEX,
        });
        let instances = dynamic_buffer(device, 128 * 1024);
        let mut sprites = Vec::new();
        for &[kind, copies, cols, rows] in skill.effects() {
            for copy in 0..copies {
                for y in 0..rows {
                    for x in 0..cols {
                        for (a, b) in [(0, 0), (1, 0), (0, 1), (0, 1), (1, 0), (1, 1)] {
                            sprites.push([
                                (x + a) as f32 / cols as f32,
                                (y + b) as f32 / rows as f32,
                                copy as f32,
                                kind as f32,
                            ]);
                        }
                    }
                }
            }
        }
        let fx_count = sprites.len() as u32;
        if sprites.is_empty() {
            sprites.push([0.; 4]);
        }
        let particles = device.create_buffer_init(&gpu::util::BufferInitDescriptor {
            label: Some("Skill strips"),
            contents: bytemuck::cast_slice(&sprites),
            usage: gpu::BufferUsages::VERTEX,
        });
        Ok(Self {
            icon,
            uniform,
            depth,
            shadow,
            sky,
            objects,
            magic,
            mirror,
            glint,
            bloom,
            surface,
            glaze,
            vertices,
            indices,
            ranges: library.ranges,
            instances,
            particles,
            solids: Solids::default(),
            fx_count,
            skill,
            packed: Vec::new(),
        })
    }

    pub fn image(&self) -> &gpu::Texture {
        &self.surface.image
    }
    pub fn resize(&mut self, device: &gpu::Device, size: [u32; 2]) -> bool {
        if self.size() == size {
            return false;
        }
        self.surface = Film::new(device, &self.bloom, size);
        self.glaze = Mirror::new(device, &self.bloom, &self.objects.pipeline, size);
        true
    }
    fn size(&self) -> [u32; 2] {
        [self.image().width(), self.image().height()]
    }

    fn prepare(&mut self, device: &gpu::Device, queue: &gpu::Queue, t: f32, camera: Camera) {
        let duration = self.skill.duration();
        let t = t.rem_euclid(duration);
        let [width, height] = self.size();
        let caster = Pose::new(t, true, &self.skill.motion().caster, duration);
        let enemy = Pose::new(
            self.skill.target_time(t),
            false,
            &self.skill.motion().target,
            duration,
        );
        let view = camera.view(
            width as f32 / height as f32,
            sample(self.skill.track(), if camera.fixed_camera { 0. } else { t }),
        );
        self.solids.reset();
        stage::draw(&mut self.solids, t / duration);
        caster.draw(&mut self.solids);
        enemy.draw(&mut self.solids);
        self.solids.add(
            Shape::Spell,
            Frame::default(),
            Vec3::ONE,
            Paint(Vec3::ZERO, 10.),
        );
        self.packed.clear();
        for batch in &self.solids.batches {
            self.packed.extend_from_slice(batch)
        }
        upload(
            device,
            queue,
            &mut self.instances,
            bytemuck::cast_slice(&self.packed),
        );
        let sun = vec3(-0.641, 0.904, 0.351).normalize();
        let center = vec3(0., 0.65, 0.);
        let daylight =
            glam::camera::rh::proj::directx::orthographic(-3.65, 3.65, -3.65, 3.65, 0.01, 14.)
                * glam::camera::rh::view::look_at_mat4(center + 7. * sun, center, Vec3::Y);
        let mut occluders = [Vec4::ZERO; 30];
        let mut joints = [Vec4::ZERO; 32];
        for (i, p) in [&caster, &enemy].into_iter().enumerate() {
            let anchors = [
                p.root.p,
                p.hip.p,
                p.chest.p,
                p.head.p,
                p.feet[0].p,
                p.feet[1].p,
                p.knees[0],
                p.knees[1],
                p.hands[0].p,
                p.hands[1].p,
                p.center,
                p.hands[1].shift(0., 0.074, 0.).p,
                p.elbows[0],
                p.elbows[1],
                p.shoulders[0].p,
                p.shoulders[1].p,
            ];
            for (j, point) in anchors.into_iter().enumerate() {
                joints[i * 16 + j] = point.extend(1.)
            }
            let o = &mut occluders[i * 15..i * 15 + 15];
            o[0] = p.head.p.extend(0.101);
            o[1] = p.chest.shift(0., 0.186, 0.).p.extend(0.142);
            o[2] = p.hip.shift(0., 0.028, 0.).p.extend(0.115);
            for j in 0..2 {
                let k = 3 + j * 6;
                o[k] = p.shoulders[j].p.extend(0.09);
                o[k + 1] = p.elbows[j].extend(0.069);
                o[k + 2] = p.hands[j].shift(0., 0.05, 0.).p.extend(0.053);
                o[k + 3] = p.knees[j].extend(0.094);
                o[k + 4] = p.feet[j].shift(0.1, 0.038, 0.).p.extend(0.082);
                o[k + 5] = p.feet[j].shift(-0.012, 0.040, 0.).p.extend(0.078);
            }
        }
        let info = Globals {
            view: view.matrix,
            unproject: view.matrix.inverse(),
            daylight,
            eye_time: view.eye.extend(t),
            sun: sun.extend(0.),
            phase: vec3(t / duration, duration, 0.).extend(0.),
            right: view.right.extend(0.),
            up: view.up.extend(0.),
            joints,
            occluders,
        };
        queue.write_buffer(&self.uniform, 0, bytemuck::bytes_of(&info));
    }

    fn solids(&self, pass: &mut gpu::RenderPass<'_>) {
        pass.set_vertex_buffer(0, self.vertices.slice(..));
        pass.set_vertex_buffer(1, self.instances.slice(..));
        pass.set_index_buffer(self.indices.slice(..), gpu::IndexFormat::Uint32);
        let mut first = 0;
        for (range, batch) in self.ranges.iter().zip(&self.solids.batches) {
            let count = batch.len() as u32;
            if count > 0 {
                pass.draw_indexed(range.clone(), 0, first..first + count);
                first += count;
            }
        }
    }

    pub fn draw(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        encoder: &mut gpu::CommandEncoder,
        t: f32,
        camera: Camera,
    ) {
        self.draw_with(device, queue, encoder, t, camera, |_| {});
    }

    /// Additional geometry shares the figures' depth, multisampling and bloom.
    pub fn draw_with(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        encoder: &mut gpu::CommandEncoder,
        t: f32,
        camera: Camera,
        overlay: impl FnOnce(&mut gpu::RenderPass<'_>),
    ) {
        self.prepare(device, queue, t, camera);
        {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                label: Some("Shadow"),
                depth_stencil_attachment: Some(gpu::RenderPassDepthStencilAttachment {
                    view: &self.depth,
                    stencil_ops: None,
                    depth_ops: Some(gpu::Operations {
                        load: gpu::LoadOp::Clear(1.),
                        store: gpu::StoreOp::Store,
                    }),
                }),
                ..Default::default()
            });
            self.shadow.set(&mut pass);
            self.solids(&mut pass);
        }
        {
            let mut pass = encoder.begin_render_pass(&gpu::RenderPassDescriptor {
                label: Some("Polished floor"),
                color_attachments: &[Some(gpu::RenderPassColorAttachment {
                    view: &self.glaze.mirrored,
                    resolve_target: None,
                    depth_slice: None,
                    ops: gpu::Operations {
                        load: gpu::LoadOp::Clear(gpu::Color::BLACK),
                        store: gpu::StoreOp::Store,
                    },
                })],
                depth_stencil_attachment: Some(gpu::RenderPassDepthStencilAttachment {
                    view: &self.glaze.mirror_depth,
                    stencil_ops: None,
                    depth_ops: Some(gpu::Operations {
                        load: gpu::LoadOp::Clear(1.),
                        store: gpu::StoreOp::Discard,
                    }),
                }),
                ..Default::default()
            });
            self.mirror.set(&mut pass);
            self.solids(&mut pass);
            if self.fx_count > 0 {
                self.glint.set(&mut pass);
                pass.set_vertex_buffer(0, self.particles.slice(..));
                pass.draw(0..self.fx_count, 0..1);
            }
        }
        self.surface.record(encoder, &self.bloom, |pass| {
            self.sky.set(pass);
            pass.draw(0..3, 0..1);
            self.objects.set(pass);
            pass.set_bind_group(1, &self.glaze.reflection, &[]);
            self.solids(pass);
            if self.fx_count > 0 {
                self.magic.set(pass);
                pass.set_vertex_buffer(0, self.particles.slice(..));
                pass.draw(0..self.fx_count, 0..1);
            }
            overlay(pass);
        });
    }
}
