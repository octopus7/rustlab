//! World-space strokes, soft cores and translucent cut glass. Depth testing
//! occurs in the same pass as the carved pieces, including the floor mirror.
use crate::camera::View;
use bytemuck::{Pod, Zeroable};
use glam::{Vec3, Vec4, vec3};
use std::f32::consts::{PI, TAU};

pub const TEAL: Vec3 = vec3(0.019, 1.11, 1.03);
pub const SKY: Vec3 = vec3(0.054, 0.52, 1.68);
pub const BLUE: Vec3 = vec3(0.083, 0.184, 1.33);
pub const CYAN: Vec3 = vec3(0.29, 1.37, 1.66);
pub const PEARL: Vec3 = vec3(1.83, 2.13, 1.86);
pub const HONEY: Vec3 = vec3(1.91, 1.066, 0.274);
pub const AMBER: Vec3 = vec3(1.68, 0.403, 0.061);
pub const RED: Vec3 = vec3(1.26, 0.091, 0.029);
pub const ROSE: Vec3 = vec3(1.26, 0.034, 0.105);

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
pub struct ParticleVertex {
    position: [f32; 3],
    color: [f32; 4],
    uv: [f32; 2],
    style: f32,
}

impl ParticleVertex {
    fn new(p: Vec3, c: Vec4, uv: [f32; 2], style: f32) -> Self {
        Self {
            position: p.to_array(),
            color: c.to_array(),
            uv,
            style,
        }
    }
}

#[derive(Default)]
pub struct Particles {
    pub vertices: Vec<ParticleVertex>,
}

#[derive(Clone, Copy)]
pub struct Plane {
    pub p: Vec3,
    pub u: Vec3,
    pub v: Vec3,
}

impl Plane {
    pub fn new(p: Vec3, u: Vec3, v: Vec3) -> Self {
        Self { p, u, v }
    }
    pub fn floor(p: Vec3) -> Self {
        Self::new(p, Vec3::X, Vec3::Z)
    }
    pub fn radial(self, a: f32) -> Vec3 {
        self.u * a.cos() + self.v * a.sin()
    }
    pub fn point(self, a: f32, r: f32) -> Vec3 {
        self.p + self.radial(a) * r
    }
    pub fn spin(self, a: f32) -> Self {
        Self::new(self.p, self.radial(a), self.radial(a + PI * 0.5))
    }
}

#[derive(Clone, Copy)]
pub struct Ink {
    pub p: Vec3,
    pub width: f32,
    pub color: Vec3,
}
impl Ink {
    pub fn new(p: Vec3, width: f32, color: Vec3) -> Self {
        Self { p, width, color }
    }
}

pub struct Brush<'a> {
    pub view: &'a View,
    particles: &'a mut Particles,
}

impl<'a> Brush<'a> {
    pub fn new(view: &'a View, particles: &'a mut Particles) -> Self {
        particles.vertices.clear();
        Self { view, particles }
    }
    pub fn face(&mut self, a: Vec3, b: Vec3, c: Vec3, color: Vec3, alpha: f32) {
        let paint = color.extend(alpha);
        self.particles
            .vertices
            .extend([a, b, c].map(|p| ParticleVertex::new(p, paint, [0., 0.], 4.)));
    }
    fn quad(&mut self, p: Vec3, right: Vec3, up: Vec3, color: Vec3, style: f32) {
        if right.length_squared() < 0.0000002 || color.max_element() < 0.0008 {
            return;
        }
        let v = |x: f32, y: f32| {
            ParticleVertex::new(p + right * x + up * y, color.extend(0.), [x, y], style)
        };
        let a = v(-1., -1.);
        let b = v(1., -1.);
        let c = v(1., 1.);
        let d = v(-1., 1.);
        self.particles.vertices.extend([a, b, c, a, c, d]);
    }
    pub fn halo(&mut self, p: Vec3, r: f32, c: Vec3) {
        self.quad(p, self.view.right * r, self.view.up * r, c, 0.);
    }
    pub fn glint(&mut self, p: Vec3, w: f32, h: f32, c: Vec3) {
        self.quad(p, self.view.right * w, self.view.up * h, c, 2.);
    }
    pub fn sprite(&mut self, p: Vec3, r: f32, c: Vec3) {
        self.halo(p, r, c);
        self.halo(p, r * 3.8, c * 0.095);
    }
    pub fn strand(&mut self, a: Vec3, b: Vec3, w: f32, c: Vec3) {
        if w <= 0.0003 || c.max_element() < 0.001 {
            return;
        }
        let side = (b - a).cross(self.view.eye - a).normalize_or_zero() * w;
        let mk = |p: Vec3, y: f32| ParticleVertex::new(p + side * y, c.extend(0.), [0., y], 3.);
        let a0 = mk(a, -1.);
        let a1 = mk(a, 1.);
        let b0 = mk(b, -1.);
        let b1 = mk(b, 1.);
        self.particles.vertices.extend([a0, a1, b0, b0, a1, b1]);
    }
    pub fn streak(&mut self, a: Vec3, b: Vec3, w: f32, c: Vec3) {
        let side = (b - a).cross(self.view.eye - a).normalize_or_zero() * w;
        let mk = |p: Vec3, y: f32, s: f32| {
            ParticleVertex::new(p + side * y, (c * s).extend(0.), [0., y], 1.)
        };
        let tail = mk(a, 0., 0.);
        self.particles
            .vertices
            .extend([tail, mk(b, 1., 1.), mk(b, -1., 1.)]);
    }
    // A centered tangent keeps adjoining segments joined even on sharp turns.
    pub fn curve(&mut self, steps: u32, stroke: impl Fn(f32) -> Ink) {
        let mut previous = stroke(0.);
        let mut current = previous;
        let mut side = Vec3::ZERO;
        let mut edge: Option<[ParticleVertex; 2]> = None;
        for i in 0..=steps {
            let next = if i == steps {
                current
            } else {
                stroke((i + 1) as f32 / steps as f32)
            };
            let mut cross = (next.p - previous.p)
                .cross(self.view.eye - current.p)
                .try_normalize()
                .unwrap_or(side);
            if cross.dot(side) < 0. {
                cross = -cross;
            }
            side = cross;
            let vertex = |v: f32| {
                ParticleVertex::new(
                    current.p + side * current.width * v,
                    current.color.extend(0.),
                    [i as f32 / steps as f32, v],
                    1.,
                )
            };
            let a = vertex(-1.);
            let b = vertex(1.);
            if let Some([c, d]) = edge {
                self.particles.vertices.extend([c, d, a, a, d, b]);
            }
            edge = Some([a, b]);
            previous = current;
            current = next;
        }
    }
    pub fn circle(&mut self, plane: Plane, r: f32, w: f32, c: Vec3) {
        if r < 0.001 || c.max_element() < 0.001 {
            return;
        }
        self.curve(96, |u| Ink::new(plane.point(TAU * u, r), w, c))
    }
    pub fn crescent(&mut self, plane: Plane, r: f32, start: f32, arc: f32, w: f32, c: Vec3) {
        self.curve((arc.abs() * 15.) as u32 + 6, |u| {
            let f = (u * PI).sin().max(0.);
            Ink::new(
                plane.point(start + arc * u, r),
                w * (0.17 + 0.83 * f),
                c * (0.15 + 0.85 * f),
            )
        })
    }
    pub fn diamond(&mut self, center: Vec3, tall: Vec3, wide: Vec3, w: f32, c: Vec3) {
        for side in [-1., 1.] {
            self.strand(center + tall, center + wide * side, w, c);
            self.strand(center - tall, center + wide * side, w, c);
        }
    }
}
