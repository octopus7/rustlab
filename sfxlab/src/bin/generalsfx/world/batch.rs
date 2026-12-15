//! GPU geometry does not change on seek. Only upload transforms and an ordered
//! list of (instance, vertex) pairs. Both clips share one visibility ordering.
use super::{Lens, Lighting, Pass, pipeline, source};
use crate::{
    clip::{Clip, Kind},
    data::Effect,
    engine::upload,
    placement::Placement,
};
use bytemuck::{Pod, Zeroable};
use eframe::wgpu::{self as gpu, util::DeviceExt};
use glam::{Mat4, Quat, Vec2, Vec3, Vec4, vec2, vec3, vec4};
use std::ops::Range;

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
struct Source {
    position: Vec4,
    normal: Vec4,
    tex: Vec4,
}
impl Source {
    fn new(p: Vec3, n: Vec3, uv: Vec2) -> Self {
        Self {
            position: p.extend(1.),
            normal: n.extend(0.),
            tex: uv.extend(0.).extend(0.),
        }
    }
}

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
struct Instance {
    transform: Mat4,
    color: Vec4,
    fx: Vec4,
    args: Vec4,
    options: Vec4,
}

pub struct Batch {
    solid: gpu::RenderPipeline,
    smoke: gpu::RenderPipeline,
    shadow: gpu::RenderPipeline,
    binding: gpu::BindGroup,
    parameters: gpu::Buffer,
    component_space: gpu::Buffer,
    objects: Vec<Instance>,
    offsets: Vec<u32>,
    atlas: Vec2,
}

struct Draw {
    depth: f32,
    bank: usize,
    instance: u32,
    vertices: Range<u32>,
}
#[derive(Default)]
pub struct DrawList {
    opaque: Vec<Draw>,
    alpha: Vec<Draw>,
    stream: Vec<[u32; 2]>,
    solids: Vec<(usize, Range<u32>)>,
    particles: Vec<(usize, Range<u32>)>,
    buffer: Option<gpu::Buffer>,
}
impl DrawList {
    pub fn upload(&mut self, device: &gpu::Device, queue: &gpu::Queue) {
        self.alpha.sort_by(|a, b| b.depth.total_cmp(&a.depth));
        self.stream.clear();
        for (draws, batches) in [
            (&mut self.opaque, &mut self.solids),
            (&mut self.alpha, &mut self.particles),
        ] {
            batches.clear();
            for draw in draws.drain(..) {
                let from = self.stream.len() as u32;
                self.stream
                    .extend(draw.vertices.map(|i| [draw.instance, i]));
                let end = self.stream.len() as u32;
                if let Some((bank, range)) = batches.last_mut()
                    && *bank == draw.bank
                {
                    range.end = end;
                } else {
                    batches.push((draw.bank, from..end));
                }
            }
        }
        let bytes = bytemuck::cast_slice(&self.stream);
        if bytes.is_empty() {
            return;
        }
        if self
            .buffer
            .as_ref()
            .is_none_or(|b| b.size() < bytes.len() as u64)
        {
            self.buffer = Some(device.create_buffer(&gpu::BufferDescriptor {
                size: (bytes.len().next_power_of_two().max(16384)) as u64,
                usage: gpu::BufferUsages::VERTEX | gpu::BufferUsages::COPY_DST,
                mapped_at_creation: false,
                label: Some("World • draw order"),
            }));
        }
        queue.write_buffer(self.buffer.as_ref().unwrap(), 0, bytes);
    }
    pub fn draw(&self, pass: &mut gpu::RenderPass<'_>, banks: &[Batch], kind: Pass) {
        let Some(buf) = &self.buffer else {
            return;
        };
        pass.set_vertex_buffer(0, buf.slice(..));
        let list = if kind == Pass::Alpha {
            &self.particles
        } else {
            &self.solids
        };
        for (bank, range) in list {
            let b = &banks[*bank];
            pass.set_pipeline(match kind {
                Pass::Solid => &b.solid,
                Pass::Alpha => &b.smoke,
                Pass::Shadow => &b.shadow,
                Pass::Land => unreachable!(),
            });
            pass.set_bind_group(0, &b.binding, &[]);
            pass.draw(range.clone(), 0..1);
        }
    }
}

impl Batch {
    pub fn new(
        device: &gpu::Device,
        queue: &gpu::Queue,
        buffer: &gpu::Buffer,
        effect: &Effect,
    ) -> Self {
        let shader = device.create_shader_module(gpu::ShaderModuleDescriptor {
            label: Some(&effect.id),
            source: gpu::ShaderSource::Wgsl(source(effect).into()),
        });
        let clip = effect.clip.as_ref().unwrap();
        let mut data = Vec::new();
        for [x, y] in [[0., 0.], [1., 0.], [0., 1.], [0., 1.], [1., 0.], [1., 1.]] {
            data.push(Source::new(vec3(x - 0.5, 0.5 - y, 0.), Vec3::Z, vec2(x, y)));
        }
        let mut offsets = vec![];
        for model in &clip.models {
            offsets.push(data.len() as u32);
            for face in model {
                let [a, b, c] = face.points;
                let normal = (b - a).cross(c - a).normalize_or(Vec3::Y);
                for i in 0..3 {
                    data.push(Source::new(face.points[i], normal, face.uv[i]));
                }
            }
        }
        let originals = device.create_buffer_init(&gpu::util::BufferInitDescriptor {
            label: Some("World • geometry"),
            contents: bytemuck::cast_slice(&data),
            usage: gpu::BufferUsages::STORAGE,
        });
        let parameters = device.create_buffer(&gpu::BufferDescriptor {
            size: (clip.tracks.len() * size_of::<Instance>()) as u64,
            usage: gpu::BufferUsages::STORAGE | gpu::BufferUsages::COPY_DST,
            label: Some("World • instances"),
            mapped_at_creation: false,
        });
        let component_space = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("World • component space"),
            size: size_of::<Mat4>() as u64,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let sampler = device.create_sampler(&gpu::SamplerDescriptor {
            address_mode_u: gpu::AddressMode::Repeat,
            address_mode_v: gpu::AddressMode::Repeat,
            min_filter: gpu::FilterMode::Linear,
            mag_filter: gpu::FilterMode::Linear,
            mipmap_filter: gpu::MipmapFilterMode::Linear,
            ..Default::default()
        });
        let surface = upload(device, queue, &effect.surface);
        let sheet = super::mipmap(device, queue, &effect.sprite, Some(effect.info.atlas));
        let binding_layout = device.create_bind_group_layout(&gpu::BindGroupLayoutDescriptor {
            label: Some("World • materials"),
            entries: &std::array::from_fn::<_, 7, _>(|i| gpu::BindGroupLayoutEntry {
                binding: i as u32,
                visibility: gpu::ShaderStages::VERTEX_FRAGMENT,
                count: None,
                ty: match i {
                    0..=2 | 6 => gpu::BindingType::Buffer {
                        ty: if i == 0 || i == 6 {
                            gpu::BufferBindingType::Uniform
                        } else {
                            gpu::BufferBindingType::Storage { read_only: true }
                        },
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    3 | 4 => gpu::BindingType::Texture {
                        sample_type: gpu::TextureSampleType::Float { filterable: true },
                        view_dimension: gpu::TextureViewDimension::D2,
                        multisampled: false,
                    },
                    _ => gpu::BindingType::Sampler(gpu::SamplerBindingType::Filtering),
                },
            }),
        });
        let layout = device.create_pipeline_layout(&gpu::PipelineLayoutDescriptor {
            label: Some("World • common layout"),
            bind_group_layouts: &[Some(&binding_layout)],
            ..Default::default()
        });
        let binding = super::bind(
            device,
            &binding_layout,
            [
                buffer.as_entire_binding(),
                parameters.as_entire_binding(),
                originals.as_entire_binding(),
                gpu::BindingResource::TextureView(&surface),
                gpu::BindingResource::TextureView(&sheet),
                gpu::BindingResource::Sampler(&sampler),
                component_space.as_entire_binding(),
            ],
        );
        let make = |kind| pipeline(device, &shader, Some(&layout), kind);
        Self {
            solid: make(Pass::Solid),
            smoke: make(Pass::Alpha),
            shadow: make(Pass::Shadow),
            binding,
            parameters,
            component_space,
            objects: Vec::new(),
            offsets,
            atlas: Vec2::from(effect.info.atlas.map(|x| x as f32)),
        }
    }
    #[allow(clippy::too_many_arguments)]
    pub fn prepare(
        &mut self,
        queue: &gpu::Queue,
        clip: &Clip,
        bank: usize,
        lens: &Lens,
        t: f32,
        k: f32,
        placement: Placement,
        enabled: &[bool],
        list: &mut DrawList,
        light: &mut Lighting,
    ) {
        let view = &lens.view;
        let depth = |p: Vec3| (p - view.eye).dot(lens.forward);
        let stage = placement.matrix();
        let turn = placement.rotation();
        self.objects.clear();
        for track in &clip.tracks {
            if !enabled[track.layer] {
                continue;
            }
            let Some(key) = track.sample(t) else {
                continue;
            };
            let opacity = key.a * k;
            if opacity < 0.00005 {
                continue;
            }
            let p = stage.transform_point3(key.p);
            let s = key.s * placement.scale;
            let r = key.r;
            let rotation = turn
                * Quat::from_rotation_z(r.z)
                * Quat::from_rotation_y(r.y)
                * Quat::from_rotation_x(r.x);
            let mut options = vec4(0., 1., 0., t);
            let instance = self.objects.len() as u32;
            let transform = match track.kind {
                Kind::Light => {
                    light.points.push((p.extend(s.x), key.c * opacity));
                    continue;
                }
                Kind::Flash => {
                    light.flash += key.c * opacity;
                    continue;
                }
                Kind::Mesh => {
                    options.x = 1.;
                    let transform = Mat4::from_scale_rotation_translation(s, rotation, p);
                    let first = self.offsets[track.mesh];
                    let model = &clip.models[track.mesh];
                    if !track.transparent && !track.add && opacity >= 0.999 {
                        list.opaque.push(Draw {
                            bank,
                            instance,
                            depth: 0.,
                            vertices: first..first + model.len() as u32 * 3,
                        });
                    } else {
                        for (index, face) in model.iter().enumerate() {
                            let [a, b, c] = face.points;
                            let center = transform.transform_point3((a + b + c) / 3.);
                            let start = first + index as u32 * 3;
                            list.alpha.push(Draw {
                                bank,
                                instance,
                                depth: depth(center),
                                vertices: start..start + 3,
                            });
                        }
                    }
                    transform
                }
                Kind::Plane => Mat4::from_scale_rotation_translation(s, rotation, p),
                Kind::Sprite => {
                    let (sin, cos) = r.z.sin_cos();
                    let x = (view.right * cos + view.up * sin) * s.x;
                    let y = (view.up * cos - view.right * sin) * s.y;
                    options.z = (s.y.abs() * 0.09).min(0.6);
                    Mat4::from_cols(
                        x.extend(0.),
                        y.extend(0.),
                        (-lens.forward).extend(0.),
                        p.extend(1.),
                    )
                }
                Kind::Beam => {
                    let q = stage.transform_point3(key.q);
                    let axis = q - p;
                    let center = (p + q) * 0.5;
                    let side = (view.eye - center).cross(axis).normalize_or(view.up);
                    let width = s.x.max(0.00001);
                    options.y = s.y / width;
                    Mat4::from_cols(
                        axis.extend(0.),
                        (side * width).extend(0.),
                        (-lens.forward).extend(0.),
                        center.extend(1.),
                    )
                }
            };
            if track.kind != Kind::Mesh {
                list.alpha.push(Draw {
                    depth: depth(transform.w_axis.truncate()),
                    bank,
                    instance,
                    vertices: 0..6,
                });
            }
            self.objects.push(Instance {
                transform,
                color: key.c.extend(opacity),
                fx: key.fx,
                args: vec4(
                    key.frame,
                    track.add as u8 as f32,
                    self.atlas.x,
                    self.atlas.y,
                ),
                options,
            });
        }
        if !self.objects.is_empty() {
            queue.write_buffer(
                &self.component_space,
                0,
                bytemuck::bytes_of(&stage.inverse()),
            );
            queue.write_buffer(&self.parameters, 0, bytemuck::cast_slice(&self.objects));
        }
    }
}
