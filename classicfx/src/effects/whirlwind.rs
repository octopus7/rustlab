use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, Trail, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("spin", "Spin (deg/s)", 72., 720., 72.),
    Control::new("top_ratio", "Top / base", 0.5, 3.5, 0.1),
    Control::new("spirals", "Spirals", 1., 8., 1.),
];

const WIND: Vec2 = Vec2::ZERO;
const RIM: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const DUST: Vec2 = vec2(0.5, 0.5);

fn radial(a: f32) -> Vec3 {
    vec3(a.sin(), 0., a.cos())
}

fn smooth(t: f32) -> f32 {
    let x = t.clamp(0., 1.);
    x * x * (3. - 2. * x)
}

struct Vortex {
    spin: f32,
    cycle: f32,
    ratio: f32,
    count: u32,
    wind: Vec3,
    spark: Vec3,
}

impl Vortex {
    fn radius(&self, u: f32) -> f32 {
        0.42 * (1. + (self.ratio - 1.) * u * (0.58 + 0.42 * u))
    }

    fn axis(&self, u: f32) -> Vec3 {
        Vec3::Y * (2.8 * u) + radial(6. * u - TAU * self.cycle) * (0.26 * u * (1. - u))
    }

    fn ribbon(&self, mesh: &mut Mesh, view: &View, index: u32) {
        let n = index as f32;
        let count = self.count as f32;
        let seed = n * 2.4;
        let phase = TAU * self.cycle;
        let start = self.spin + TAU * n / count;
        let twist = TAU * (2.62 + 0.10 * seed.sin());
        let density = (3. / count.max(3.)).sqrt();
        let width = density * (1. + 0.13 * seed.cos());
        let trail = Trail {
            scroll: self.cycle * (2. + n % 2.) + n * 0.618034,
            head: 4.1,
            tail: -11.,
            feather: 0.15,
        };
        let camera = (view.eye - self.axis(0.5)).normalize();
        // Looking down the axis stacks many turns on the same pixels.
        let exposure = density * (1. - 0.51 * smooth((camera.y - 0.4) / 0.55));
        const STEPS: usize = 640;
        let path: [Vec3; STEPS + 1] = std::array::from_fn(|i| {
            let u = i as f32 / STEPS as f32;
            let wave = 10. * u - 2. * phase + seed;
            let pulse = 4. * u * (1. - u);
            let a = start - twist * (u + 0.027 * (TAU * u).sin()) + pulse * 0.14 * wave.sin();
            self.axis(u) + radial(a) * self.radius(u) * (1. + pulse * 0.104 * wave.cos())
        });
        let section = |i: usize| {
            let u = i as f32 / STEPS as f32;
            let p = path[i];
            let r = (p - self.axis(u)).normalize();
            let wave = 10. * u - 2. * phase + seed;
            let taper = smooth(u * 11.) * smooth((1. - u) * 7.);
            let span = (0.17 + u * 0.16).min(self.radius(u) * 0.83)
                * width
                * taper.sqrt()
                * (1. + 0.22 * (wave + phase).sin());
            // Project the section across the wind. The apparent width narrows
            // when the stream points at the viewer and stays open from above.
            let tangent = (path[(i + 1).min(STEPS)] - path[i.saturating_sub(1)]).normalize();
            let edge = tangent.cross((view.eye - p).normalize()) * span;
            let front = smooth(0.5 + 0.5 * (r.dot(camera) + camera.y * (1.5 * u - 0.6)));
            let gust = 0.68 + 0.32 * (wave * 2. + phase).cos();
            let light = taper * gust * (0.13 + 0.87 * front) * exposure;
            let uv = u * (3.2 + 0.8 * u);
            let tint = self.wind * vec3(1., 0.34 + 0.66 * front, 1. - 0.25 * seed.sin());
            let rim = tint + Vec3::splat(0.95 * front);
            (
                [p + edge, p - edge, p + 0.3 * edge, p - 0.16 * edge],
                uv,
                tint * light,
                rim * (1.97 * light),
            )
        };
        let (mut prev, mut last, _, _) = section(0);
        for k in 1..=STEPS {
            let (next, u, body, rim) = section(k);
            let quad = |i: usize| [prev[i], next[i], prev[i + 1], next[i + 1]];
            mesh.uv_trail(quad(0), WIND, [last, u], body, trail);
            // The crest gets its own narrow UV band, avoiding faceted lines
            // where the strip width changes quickly at a bend.
            mesh.uv_trail(quad(2), RIM, [last, u], rim, trail);
            prev = next;
            last = u;
        }
    }

    fn dust(&self, mesh: &mut Mesh, view: &View) {
        let x = Vec3::X * 2.;
        let z = Vec3::Z * 2.;
        mesh.sprite(GLOW, Vec3::ZERO, x, z, self.wind * 0.31);
        for i in 0..64 {
            let n = i as f32 + 1.;
            let age = (2. * self.cycle + n * 0.618034).fract();
            let base = i < 28;
            let u = if base { 0.02 + age * 0.085 } else { age };
            let a = self.spin + n * 4.391 + age * 3.;
            let distance = if base {
                1.85 - age
            } else {
                0.65 + (n * 0.386).fract() * 0.4
            };
            let center = self.axis(u) + radial(a) * self.radius(u) * distance;
            let fade = (4. * age * (1. - age)).powi(2);
            let size = 0.28 + 0.24 * (n * 0.788).fract() + u * 0.34;
            let light = if base {
                self.wind * 0.09 + self.spark * 0.015
            } else {
                self.wind * 0.052
            };
            mesh.sprite(
                DUST,
                center,
                view.right * size,
                view.up * size * 0.64,
                light * fade,
            );
        }
    }

    fn debris(&self, mesh: &mut Mesh, view: &View, front: bool) {
        for i in 1..=172 {
            let n = i as f32;
            let age = (self.cycle * (2. + n % 3.) + n * 0.618034).fract();
            let a = self.spin + 2.942 * n + age * (2. + 4. * (n * 0.517).fract());
            let r = radial(a);
            let u = 0.02 + age * 0.98;
            let orbit = |h: f32| {
                let radius = self.radius(h);
                let gap = 0.13 + 0.39 * (n * 0.754878).fract();
                radius + gap * (1. - smooth((radius - 1.) / 0.52))
            };
            let radius = orbit(u);
            let p = self.axis(u) + r * radius;
            let toward = (view.eye - p).normalize();
            if (r.dot(toward) + toward.y * (2. * age - 1.) > 0.) != front {
                continue;
            }
            let fade = smooth(8. * age) * smooth(6. * (1. - age));
            let tumble = age * 16. + 1.743 * n;
            let glint = 0.24 + 0.76 * tumble.sin().powi(4);
            let light = if i % 4 == 0 { self.spark } else { self.wind };
            let size = (n * 0.414214).fract().powi(2);
            let tangent = (Vec3::Y.cross(r) + Vec3::Y * 0.31).normalize();
            if i % 5 == 0 {
                let rotation = Quat::from_rotation_y(a)
                    * Quat::from_rotation_z(tumble)
                    * Quat::from_rotation_x(tumble * 0.68);
                let scale = 0.025 + 0.057 * size;
                let x = rotation * Vec3::X * scale;
                let y = rotation * Vec3::Y * scale * 0.54;
                let z = rotation * Vec3::Z * scale * 0.32;
                let sides = [y + 0.36 * x, z, -y + 0.2 * x, -z - 0.28 * x];
                for tip in [x + 0.26 * y, -x - 0.4 * y] {
                    for j in 0..4 {
                        let b = sides[j];
                        let c = sides[(j + 1) % 4];
                        let mut normal = (b - tip).cross(c - tip).normalize();
                        if normal.dot(tip) < 0. {
                            normal = -normal;
                        }
                        if normal.dot(toward) > 0. {
                            let color = self.wind * (0.07 + 0.6 * normal.dot(-r).max(0.))
                                + self.spark * (0.06 + 0.24 * normal.y.max(0.));
                            mesh.solid_triangle([p + tip, p + b, p + c], color, fade);
                        }
                    }
                }
            } else {
                let side = tangent.cross(toward).normalize_or_zero();
                let color = light * (fade * glint * (1.3 + size * 2.8));
                mesh.sprite(
                    GLOW,
                    p,
                    tangent * (0.028 + 0.096 * size),
                    side * (0.014 + size * 0.017),
                    color,
                );
                // A few faster motes leave a tapering wake on the outer orbit.
                if i % 6 == 0 {
                    let mut prev = p;
                    let mut edge = side * 0.021;
                    for k in 1..=16 {
                        let t = k as f32 / 16.;
                        let h = u - 0.062 * t;
                        if h < 0. {
                            break;
                        }
                        let next = self.axis(h) + radial(a - (0.52 + size) * t) * orbit(h);
                        let wing = (prev - next).cross(view.eye - next).normalize_or_zero()
                            * (0.021 + 0.018 * t);
                        mesh.quad(
                            [prev + edge, next + wing, prev - edge, next - wing],
                            GLOW,
                            [0.49, 0.51],
                            color * (0.31 * (1. - t).powi(2)),
                        );
                        prev = next;
                        edge = wing;
                    }
                }
            }
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let vortex = Vortex {
        spin: (time * fx.param("spin") + fx.spin_offset).to_radians(),
        cycle: time / fx.duration,
        ratio: fx.param("top_ratio"),
        count: fx.param("spirals") as u32,
        wind: Vec3::from(fx.ribbon),
        spark: Vec3::from(fx.spark),
    };
    vortex.dust(mesh, view);
    vortex.debris(mesh, view, false);
    for i in 0..vortex.count {
        vortex.ribbon(mesh, view, i);
    }
    vortex.debris(mesh, view, true);
}
