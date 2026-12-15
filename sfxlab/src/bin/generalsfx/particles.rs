use crate::{
    anchors::Rig,
    data::{Blend, Effect, Emitter, Kind, curve},
    engine::{self, Controls},
};
use anyhow::Result;
use bytemuck::{Pod, Zeroable};
use eframe::wgpu as gpu;
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use skillbook::{
    book::hash,
    camera::View,
    render::{AA, DEPTH, HDR},
};
use std::f32::consts::{PI, TAU};

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Vertex {
    p: [f32; 3],
    n: [f32; 3],
    uv: [f32; 2],
    color: [f32; 4],
    add: f32,
}

#[derive(Clone, Copy)]
struct Paint {
    rgb: [f32; 3],
    opacity: f32,
    add: bool,
}
impl Paint {
    fn vertex(self, p: Vec3, n: Vec3, uv: Vec2) -> Vertex {
        let [r, g, b] = self.rgb;
        Vertex {
            p: p.to_array(),
            n: n.to_array(),
            uv: uv.to_array(),
            color: [r, g, b, self.opacity],
            add: if self.add { 1. } else { 0. },
        }
    }
    fn tri(self, out: &mut Vec<Vertex>, a: Vec3, b: Vec3, c: Vec3) {
        let n = (b - a).cross(c - a).normalize_or(Vec3::Y);
        out.extend([a, b, c].map(|p| self.vertex(p, n, Vec2::ZERO)));
    }
}

pub struct Particles {
    mesh: gpu::RenderPipeline,
    alpha: gpu::RenderPipeline,
    view: gpu::Buffer,
    texture: gpu::BindGroup,
    buffer: gpu::Buffer,
    vertices: Vec<Vertex>,
    solid: u32,
    quads: Vec<(f32, [Vertex; 4])>,
}

fn buffer(device: &gpu::Device, size: u64) -> gpu::Buffer {
    device.create_buffer(&gpu::BufferDescriptor {
        label: Some("Effect geometry"),
        usage: gpu::BufferUsages::COPY_DST | gpu::BufferUsages::VERTEX,
        mapped_at_creation: false,
        size,
    })
}
impl Particles {
    pub fn new(device: &gpu::Device, queue: &gpu::Queue, effect: &Effect) -> Result<Self> {
        let errors = device.push_error_scope(gpu::ErrorFilter::Validation);
        let shader = device.create_shader_module(gpu::include_wgsl!("particles.wgsl"));
        let view = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("Particle camera"),
            size: 80,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let atlas = engine::upload(device, queue, &effect.sprite);
        let sampler = device.create_sampler(&gpu::SamplerDescriptor {
            mag_filter: gpu::FilterMode::Linear,
            min_filter: gpu::FilterMode::Linear,
            ..Default::default()
        });
        let layout = device.create_bind_group_layout(&gpu::BindGroupLayoutDescriptor {
            label: Some("Atlas and view"),
            entries: &[
                gpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: gpu::ShaderStages::VERTEX,
                    ty: gpu::BindingType::Buffer {
                        ty: gpu::BufferBindingType::Uniform,
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    count: None,
                },
                gpu::BindGroupLayoutEntry {
                    binding: 1,
                    visibility: gpu::ShaderStages::FRAGMENT,
                    ty: gpu::BindingType::Texture {
                        sample_type: gpu::TextureSampleType::Float { filterable: true },
                        view_dimension: gpu::TextureViewDimension::D2,
                        multisampled: false,
                    },
                    count: None,
                },
                gpu::BindGroupLayoutEntry {
                    binding: 2,
                    visibility: gpu::ShaderStages::FRAGMENT,
                    ty: gpu::BindingType::Sampler(gpu::SamplerBindingType::Filtering),
                    count: None,
                },
            ],
        });
        let texture = device.create_bind_group(&gpu::BindGroupDescriptor {
            label: None,
            layout: &layout,
            entries: &[
                gpu::BindGroupEntry {
                    binding: 0,
                    resource: view.as_entire_binding(),
                },
                gpu::BindGroupEntry {
                    binding: 1,
                    resource: gpu::BindingResource::TextureView(&atlas),
                },
                gpu::BindGroupEntry {
                    binding: 2,
                    resource: gpu::BindingResource::Sampler(&sampler),
                },
            ],
        });
        let pipeline_layout = device.create_pipeline_layout(&gpu::PipelineLayoutDescriptor {
            label: None,
            bind_group_layouts: &[Some(&layout)],
            immediate_size: 0,
        });
        let pipeline = |write| {
            device.create_render_pipeline(&gpu::RenderPipelineDescriptor{
            label:Some("General SFX · particles"), layout:Some(&pipeline_layout),
            vertex:gpu::VertexState{module:&shader,entry_point:Some("vs"),compilation_options:Default::default(),
                buffers:&[Some(gpu::VertexBufferLayout{array_stride:size_of::<Vertex>() as u64,step_mode:gpu::VertexStepMode::Vertex,
                    attributes:&gpu::vertex_attr_array![0=>Float32x3,1=>Float32x3,2=>Float32x2,3=>Float32x4,4=>Float32]})]},
            fragment:Some(gpu::FragmentState{module:&shader,entry_point:Some("fs"),compilation_options:Default::default(),
                targets:&[Some(gpu::ColorTargetState{format:HDR,blend:Some(gpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),write_mask:gpu::ColorWrites::ALL})]}),
            primitive:Default::default(),
            depth_stencil:Some(gpu::DepthStencilState{format:DEPTH,
                depth_write_enabled:Some(write),depth_compare:Some(gpu::CompareFunction::LessEqual),
                stencil:Default::default(),bias:Default::default()}),
            multisample:gpu::MultisampleState{count:AA,..Default::default()},
            multiview_mask:None,cache:None,
        })
        };
        let mesh = pipeline(true);
        let alpha = pipeline(false);
        if let Some(error) = pollster::block_on(errors.pop()) {
            anyhow::bail!("{error}");
        }
        Ok(Self {
            mesh,
            alpha,
            view,
            texture,
            buffer: buffer(device, 65536),
            vertices: Vec::new(),
            quads: Vec::new(),
            solid: 0,
        })
    }
    pub fn draw(&self, pass: &mut gpu::RenderPass<'_>) {
        let n = self.vertices.len() as u32;
        if n == 0 {
            return;
        }
        pass.set_vertex_buffer(0, self.buffer.slice(..));
        pass.set_bind_group(0, &self.texture, &[]);
        if self.solid > 0 {
            pass.set_pipeline(&self.mesh);
            pass.draw(0..self.solid, 0..1);
        }
        if n > self.solid {
            pass.set_pipeline(&self.alpha);
            pass.draw(self.solid..n, 0..1);
        }
    }
    #[allow(clippy::too_many_arguments)]
    pub fn update(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        effect: &Effect,
        rig: &Rig,
        view: &View,
        t: f32,
        k: f32,
        controls: &Controls,
        first_layer: usize,
    ) {
        self.vertices.clear();
        self.quads.clear();
        self.solid = 0;
        if k <= 0. {
            return;
        }
        let vp = view.matrix.to_cols_array();
        let mut data = [0.; 20];
        data[..16].copy_from_slice(&vp);
        data[16..19].copy_from_slice(&view.eye.to_array());
        queue.write_buffer(&self.view, 0, bytemuck::cast_slice(&data));
        let mut frame = Frame {
            effect,
            rig,
            view,
            t,
            k,
            mesh: &mut self.vertices,
            quads: &mut self.quads,
        };
        for (i, e) in effect.info.emitter.iter().enumerate() {
            if !controls.enabled[i + first_layer] || t < e.start {
                continue;
            }
            let salt = controls
                .seed
                .wrapping_add((i as u32).wrapping_mul(0x85ebca6b));
            for j in 0..e.count {
                frame.emit(e, salt.wrapping_add(j.wrapping_mul(0x9e3779b9)));
            }
        }
        self.solid = self.vertices.len() as u32;
        self.quads.sort_unstable_by(|a, b| b.0.total_cmp(&a.0));
        for &(_, [a, b, c, d]) in &self.quads {
            self.vertices.extend([a, b, c, c, b, d]);
        }
        let bytes = bytemuck::cast_slice(&self.vertices);
        if self.buffer.size() < bytes.len() as u64 {
            self.buffer = buffer(device, bytes.len().next_power_of_two() as u64);
        }
        if !bytes.is_empty() {
            queue.write_buffer(&self.buffer, 0, bytes);
        }
    }
}

struct Frame<'a> {
    effect: &'a Effect,
    rig: &'a Rig,
    view: &'a View,
    t: f32,
    k: f32,
    mesh: &'a mut Vec<Vertex>,
    quads: &'a mut Vec<(f32, [Vertex; 4])>,
}
fn choose(range: [f32; 2], x: f32) -> f32 {
    range[0] + (range[1] - range[0]) * x
}
fn jitter(seed: u32) -> Vec3 {
    vec3(
        hash(seed),
        hash(seed.wrapping_add(1)),
        hash(seed.wrapping_add(2)),
    ) * 2.
        - Vec3::ONE
}
fn saturate(x: f32) -> f32 {
    x.clamp(0., 1.)
}
impl Frame<'_> {
    fn uv(&self, frame: u32, u: f32, v: f32) -> Vec2 {
        let [cols, rows] = self.effect.info.atlas;
        let tile = vec2((frame % cols) as f32, (frame / cols) as f32);
        let dims = vec2(cols as f32, rows as f32);
        let pad = 0.5 * dims
            / vec2(
                self.effect.sprite.width() as f32,
                self.effect.sprite.height() as f32,
            );
        (tile + vec2(u, v).clamp(pad, Vec2::ONE - pad)) / dims
    }
    fn emit(&mut self, e: &Emitter, slot: u32) {
        let random = |i: u32| hash(slot.wrapping_add(i));
        let mut paint = Paint {
            rgb: e.color,
            opacity: self.k * e.opacity,
            add: e.blend == Blend::Add,
        };
        let mut size = choose(e.size, random(1));
        let base = Vec3::from(e.offset);
        if matches!(e.kind, Kind::Grow | Kind::Vine | Kind::Arc) {
            if self.t >= e.end {
                return;
            }
            let ramp = saturate((self.t - e.start) * 5.) * saturate((e.end - self.t) * 5.);
            let pose = self.effect.info.pose_time(self.t);
            let (p, n) = self.rig.at(&e.anchor, slot, pose);
            let p = p + base;
            if e.kind == Kind::Grow {
                let dir =
                    (n + Vec3::Y * 0.39 + 0.87 * jitter(slot.wrapping_add(7))).normalize_or(n);
                let q =
                    Quat::from_rotation_arc(Vec3::Y, dir) * Quat::from_rotation_y(random(4) * TAU);
                size *= ramp * saturate((self.k - random(6) * 0.35) * 1.5);
                if size < 0.001 {
                    return;
                }
                let spread = Vec3::from(e.spread) * jitter(slot.wrapping_add(15));
                // Seat the base of the cluster within the surface at every growth phase.
                let arm = e.anchor.starts_with("arm")
                    || e.anchor.starts_with("leg")
                    || matches!(e.anchor.as_str(), "metal" | "body");
                let inset = if arm {
                    e.radius.min(0.25 * size) * 0.1
                } else {
                    e.radius
                };
                self.obj(p + spread + dir * (inset - 0.12 * size), q, size, paint);
            } else {
                let end = self.rig.at(&e.to, slot, pose).0 + base;
                self.strand(e, slot, paint, [p, end], size, ramp);
            }
            return;
        }
        // Stable slot times make a seek and sequential playback produce identical geometry.
        let life = choose(e.life, random(2));
        let birth = if e.burst {
            choose([e.start, e.end], random(3))
        } else {
            let first = e.start + random(3) * life;
            if self.t < first {
                return;
            }
            first + ((self.t - first) / life).floor() * life
        };
        let age = self.t - birth;
        if birth >= e.end || !(0.0..life).contains(&age) {
            return;
        }
        let u = age / life;
        let seed = slot.wrapping_add(((birth * 10000.) as u32).wrapping_mul(7127));
        let pose = self
            .effect
            .info
            .pose_time(if e.follow { self.t } else { birth });
        let (p, _) = self.rig.at(&e.anchor, seed, pose);
        let pos = p + base + Vec3::from(e.spread) * jitter(seed);
        let velocity =
            Vec3::from(e.velocity) + Vec3::from(e.scatter) * jitter(seed.wrapping_add(3));
        let mut flight = age;
        if e.floor && e.gravity < 0. {
            let vy = velocity.y;
            let impact = (-vy - (vy * vy - 2. * e.gravity * pos.y.max(0.)).sqrt()) / e.gravity;
            flight = flight.min(impact);
        }
        let mut center = pos + velocity * flight + Vec3::Y * (0.5 * e.gravity * flight * flight);
        size *= curve(&e.scale, u);
        paint.opacity *= curve(&e.fade, u);
        if paint.opacity < 0.001 || size <= 0. {
            return;
        }
        if e.floor {
            center.y = center.y.max(0.002 + size * 0.09);
        }
        if center.y < -size {
            return;
        }
        let spin = e.spin * (random(7) * 2. - 1.) * flight;
        if e.kind == Kind::Mesh {
            let axis = jitter(seed.wrapping_add(14)).normalize_or(Vec3::Y);
            let rotation = Quat::from_axis_angle(axis, spin + TAU * random(8));
            self.obj(
                center - rotation * Vec3::Y * (size * 0.4),
                rotation,
                size,
                paint,
            );
            return;
        }
        let (s, c) = spin.sin_cos();
        let x = (self.view.right * c + self.view.up * s) * (size * e.aspect * 0.5);
        let y = (self.view.up * c - self.view.right * s) * (size * 0.5);
        let frame = e.first + ((u * e.frames as f32) as u32).min(e.frames - 1);
        let v = |a: f32, b: f32| {
            paint.vertex(
                center + x * (2. * a - 1.) + y * (1. - 2. * b),
                Vec3::ZERO,
                self.uv(frame, a, b),
            )
        };
        self.quads.push((
            center.distance_squared(self.view.eye),
            [v(0., 0.), v(1., 0.), v(0., 1.), v(1., 1.)],
        ));
    }
    fn obj(&mut self, p: Vec3, q: Quat, size: f32, paint: Paint) {
        for &face in &self.effect.mesh {
            let [a, b, c] = face.map(|v| p + q * (size * v));
            paint.tri(self.mesh, a, b, c);
        }
    }

    fn strand(
        &mut self,
        e: &Emitter,
        seed: u32,
        paint: Paint,
        [start, end]: [Vec3; 2],
        size: f32,
        ramp: f32,
    ) {
        let axis = (end - start).normalize_or(Vec3::Y);
        let (x, y) = axis.any_orthonormal_pair();
        let phase = hash(seed) * TAU;
        if e.kind == Kind::Arc {
            // Re-sample flickering forks at a lower rate than the animated end points.
            let salt = seed.wrapping_add((self.t * 18.).floor() as u32);
            let mut prev = None;
            for j in 0..=14_u32 {
                let u = j as f32 / 14.;
                let kick = jitter(salt.wrapping_add(j * 47));
                let wobble = x * (kick.x * 0.41 + phase.cos() * 0.57)
                    + y * (kick.y * 0.45 + phase.sin() * 0.57);
                let pos = start.lerp(end, u) + wobble * (e.radius * (u * PI).sin());
                let edge = (self.view.eye - pos).cross(axis).normalize_or(x) * size * 0.5 * ramp;
                let a = paint.vertex(pos - edge, Vec3::ZERO, self.uv(e.first, u, 0.));
                let b = paint.vertex(pos + edge, Vec3::ZERO, self.uv(e.first, u, 1.));
                if let Some((c, d)) = prev {
                    self.quads
                        .push((pos.distance_squared(self.view.eye), [c, d, a, b]));
                }
                prev = Some((a, b));
            }
        } else {
            // A tapered tube winds around the animated segment. Its tip advances with growth.
            const SIDES: usize = 8;
            let reach = self.k * ramp;
            let point = |u: f32| {
                let angle = phase + u * TAU * e.turns;
                let offset = x * angle.cos() + y * angle.sin();
                start.lerp(end, u) + offset * e.radius * (0.88 + 0.12 * (u * 12. + phase).cos())
            };
            let mut prev = [Vec3::ZERO; SIDES];
            let steps = (e.turns.abs() * 32.).clamp(24., 128.) as usize;
            for j in 0..=steps {
                let u = reach * j as f32 / steps as f32;
                let p = point(u);
                let tangent = (point(u + 0.001) - point(u - 0.001)).normalize_or(axis);
                let outward = (p - start.lerp(end, u)).normalize_or(x);
                let v = tangent.cross(outward).normalize_or(y);
                let w = v.cross(tangent);
                let r = 0.5 * size * (1. - (j as f32 / steps as f32).powi(6)) * reach.sqrt();
                let ring = std::array::from_fn::<_, SIDES, _>(|i| {
                    let a = TAU * i as f32 / SIDES as f32;
                    p + r * (w * a.cos() + v * a.sin())
                });
                if j > 0 {
                    for i in 0..SIDES {
                        let b = (i + 1) % SIDES;
                        paint.tri(self.mesh, prev[i], prev[b], ring[i]);
                        paint.tri(self.mesh, ring[i], prev[b], ring[b]);
                    }
                }
                prev = ring;
            }
        }
    }
}
