use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::{f32::consts::TAU, sync::LazyLock};

pub const CONTROLS: &[Control] = &[
    Control::new("wave_speed", "Wave speed (m/s)", 2., 10., 0.25),
    Control::new("cracks", "Cracks", 3., 24., 1.),
    Control::new("rock_height", "Rock height (m)", 0.2, 1.6, 0.1),
];

const BELT: Vec2 = Vec2::ZERO;
const LAVA: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const DUST: Vec2 = vec2(0.5, 0.5);
const GRAIN: [Vec2; 3] = [vec2(0.53, 0.56), vec2(0.99, 0.7), vec2(0.78, 0.98)];
const RADIUS: f32 = 2.4;
const GRAVITY: f32 = 9.81;

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let time = (time + 0.22).rem_euclid(fx.duration);
    let speed = fx.param("wave_speed");
    let slam = Slam {
        time,
        speed,
        radius: (time * speed).min(RADIUS),
        cracks: fx.param("cracks") as u32,
        height: fx.param("rock_height"),
        fire: fx.ribbon.into(),
        gold: fx.spark.into(),
    };
    slam.impact(mesh, view);
    slam.fracture(mesh);
    slam.wave(mesh);
    let mut particles = Vec::with_capacity(420);
    slam.eject(mesh, &mut particles);
    slam.plume(&mut particles);
    let axis = view.right.cross(view.up);
    particles.sort_by(|a, b| axis.dot(a.0).total_cmp(&axis.dot(b.0)));
    for (p, particle) in particles {
        particle.draw(mesh, view, p);
    }
}

fn random(i: u32) -> f32 {
    let n = i.wrapping_mul(0x9e37_79b9);
    let n = (n ^ n >> 16).wrapping_mul(0x85eb_ca6b);
    ((n ^ n >> 13) >> 8) as f32 / 16_777_216.
}

fn radial(angle: f32) -> Vec3 {
    let (s, c) = angle.sin_cos();
    vec3(c, 0., s)
}

fn smooth(from: f32, to: f32, value: f32) -> f32 {
    let u = ((value - from) / (to - from)).clamp(0., 1.);
    u * u * (3. - 2. * u)
}

struct Slam {
    time: f32,
    speed: f32,
    radius: f32,
    cracks: u32,
    height: f32,
    fire: Vec3,
    gold: Vec3,
}

impl Slam {
    fn impact(&self, mesh: &mut Mesh, view: &View) {
        let flash = smooth(0., 0.009, self.time) * smooth(0.06, 0.014, self.time);
        let fade = smooth(2.24, 1.16, self.time);
        let r = self.radius;
        let heat = fade * (-2.16 * self.time).exp() * smooth(0., 0.008, self.time);
        mesh.smoke(
            GLOW,
            Vec3::ZERO,
            Vec3::X * r * 1.8,
            Vec3::Z * r * 1.8,
            vec3(0.012, 0.007, 0.008),
            fade,
        );
        mesh.sprite(
            DUST,
            Vec3::ZERO,
            Vec3::X * r,
            Vec3::Z * r,
            self.fire * heat * 0.22,
        );
        mesh.sprite(
            GLOW,
            Vec3::ZERO,
            Vec3::X * 1.7,
            Vec3::Z * 1.7,
            self.fire * (heat + 4. * flash),
        );
        mesh.sprite(
            GLOW,
            Vec3::ZERO,
            view.right * 0.75,
            view.up * 1.33,
            (self.gold + Vec3::ONE) * flash * 2.7,
        );
        mesh.sprite(
            GLOW,
            Vec3::ZERO,
            view.right * 1.5,
            view.up * 0.19,
            self.gold * (heat * 0.8 + flash * 5.),
        );
    }

    fn wave(&self, mesh: &mut Mesh) {
        let elapsed = self.time - RADIUS / self.speed;
        let fade = smooth(0.23, 0., elapsed) * smooth(0., 0.12, self.radius);
        if fade == 0. {
            return;
        }
        // The texture runs around each ring. Its hot line sits at the exact
        // wave radius and the turbulent part trails on the inside.
        for (radius, width, light) in [
            (self.radius, 0.36, self.gold * 0.99 + self.fire * 0.3),
            (
                self.radius * 0.87,
                0.11,
                self.fire * 0.87 + self.gold * 0.21,
            ),
        ] {
            let span = (width + 0.43 * elapsed.max(0.)).min(radius);
            let mut prev = Vec3::X;
            for i in 0..192 {
                let u = (i % 48) as f32 / 48.;
                let angle = TAU * (i + 1) as f32 / 192.;
                let next = radial(angle);
                let glint =
                    0.88 + 0.22 * (angle * 13. + self.time * 15.).sin() + 0.29 * random(i + 32);
                let points = [
                    prev * (radius + span),
                    next * (radius + span),
                    prev * (radius - span),
                    next * (radius - span),
                ];
                mesh.quad(
                    points,
                    BELT,
                    [0.001 + 0.998 * u, 0.001 + 0.998 * (u + 1. / 48.)],
                    light * fade * glint,
                );
                prev = next;
            }
        }
    }

    fn fissure(&self, mesh: &mut Mesh, path: &[Vec3], width: f32, seed: u32) {
        let end = path.len() - 1;
        let side = |i: usize| {
            let edge = path[(i + 1).min(end)] - path[i.saturating_sub(1)];
            let taper = (1. - i as f32 / end as f32).sqrt();
            edge.cross(Vec3::Y).normalize_or_zero()
                * width
                * taper
                * (0.73 + 0.55 * random(seed + i as u32))
        };
        let mut left = side(0);
        for (i, pair) in path.windows(2).enumerate() {
            let [a, b] = [pair[0], pair[1]];
            let age = self.time - a.length() / self.speed;
            if age <= 0. || a.length() >= RADIUS {
                break;
            }
            let right = side(i + 1);
            let opening = smooth(0., 0.04, age);
            let heat = (-0.9 * age).exp() * smooth(2.24, 1.32, self.time);
            let pulse =
                0.83 + random(seed + 80 + i as u32) * 0.36 + 0.11 * (age * 13. + i as f32).sin();
            let u = (i % 5) as f32 * 0.199;
            let glow = self.fire * 0.32;
            let core = self.fire.lerp(self.gold, heat) * pulse;
            // Angular crust along the shoulders gives the cooling magma
            // a dark lip, broken into loose plates where the rock splits.
            if end > 5 {
                let relief = smooth(0.14, 0.54, a.length());
                for sign in [-1., 1.] {
                    let k = seed + 2 * i as u32 + u32::from(sign > 0.);
                    let span = 0.52 + 0.79 * random(k + 32);
                    let corners = [
                        a + left * sign * 0.16,
                        b + right * sign * 0.17,
                        a + left * sign * span,
                        b + right * sign * (0.52 + 0.79 * random(k + 34)),
                    ]
                    .map(|p| p.clamp_length_max(self.radius));
                    let [p, q, r, s] = corners;
                    let fade = smooth(2.24, 1.37, self.time) * opening * relief * 0.85;
                    let soil = vec3(0.019, 0.014, 0.017)
                        + vec3(0.06, 0.023, 0.006) * random(k + 77) * heat;
                    mesh.solid_triangle([p, q, r], soil, fade);
                    mesh.solid_triangle([q, r, s], soil * 0.49, fade * 0.73);
                    mesh.triangle([p, q, r], GRAIN, soil * fade * 1.7);
                    let lip = p.lerp(q, random(k + 91)).lerp(r, 0.16);
                    mesh.solid_triangle([p, q, lip], self.fire * heat * 0.51, fade);
                }
            }
            for (size, color) in [(2.95, glow), (0.31 + 0.69 * opening, core)] {
                // Clip both edges, including those of angled side cracks.
                let corners = [
                    a + left * size,
                    b + right * size,
                    a - left * size,
                    b - right * size,
                ]
                .map(|p| p.clamp_length_max(self.radius));
                mesh.quad(corners, LAVA, [u + 0.002, u + 0.201], color * heat);
            }
            left = right;
        }
    }

    fn fracture(&self, mesh: &mut Mesh) {
        if self.time >= 2.24 {
            return;
        }
        let step = TAU / self.cracks as f32;
        let spacing = (10. / self.cracks as f32).min(1.).sqrt();
        for i in 0..self.cracks {
            let id = 1000 + i * 430;
            let theta = (i as f32 + 0.06 + 0.46 * random(id)) * step;
            let reach = 1.75 + 0.65 * random(id + 1);
            let mut path = [Vec3::ZERO; 19];
            for (j, p) in path.iter_mut().enumerate() {
                let k = id + 2 * j as u32;
                let r = ((j as f32 + 0.45 * random(k + 2)) / 18.).min(1.) * reach;
                let amplitude = (0.206 / r).min(0.32 * step);
                let turn = (random(k + 3) - 0.5) * amplitude * 1.45;
                *p = radial(theta + turn + (r * 3. + theta).sin() * amplitude * 0.33) * r;
            }
            let width = (0.127 + 0.071 * random(id + 48)) * spacing;
            self.fissure(mesh, &path, width, id + 50);
            for j in 0..4 {
                let k = id + 185 + 35 * j;
                let root = path[(2 + 4 * j + (random(k) * 3.) as u32) as usize];
                if root.length() > self.radius {
                    break;
                }
                let mut branch = [root; 6];
                let side = if random(k + 1) < 0.5 { 1. } else { -1. };
                let len = 0.24 + 0.44 * random(k + 2);
                for n in 1..branch.len() {
                    let angle = theta + (0.33 + 1.03 * random(k + n as u32 + 2)) * side;
                    branch[n] = branch[n - 1] + radial(angle) * len / 5.;
                }
                self.fissure(mesh, &branch, width * 0.4, k + 10);
            }
        }
    }
}

const POINTS: usize = 14;

struct Basalt {
    vertices: [Vec3; POINTS],
    faces: Vec<[usize; 3]>,
}

// Small convex hulls of chipped blocks. Build once so a seek or a change
// of speed never changes which edges catch the light.
static STONES: LazyLock<Vec<Basalt>> = LazyLock::new(|| {
    (0..16)
        .map(|id| {
            let vertices = std::array::from_fn(|i| {
                let k = 57 * id + 3 * i as u32;
                let noise = vec3(random(k + 1), random(k + 2), random(k + 3)) - 0.5;
                let shape = if i < 8 {
                    let sign = |n: usize| if i & n == 0 { -1. } else { 1. };
                    vec3(sign(1), sign(2), sign(4)) * 0.67 + noise * 0.55
                } else {
                    let axis = [Vec3::X, Vec3::Y, Vec3::Z][(i - 8) / 2];
                    axis * if i % 2 == 0 { 0.94 } else { -0.94 } + noise * 0.52
                };
                shape
                    * vec3(
                        0.93 + 0.39 * random(id + 201),
                        0.63 + 0.33 * random(id + 276),
                        0.56 + 0.44 * random(id + 77),
                    )
            });
            let mut faces = Vec::new();
            for i in 0..POINTS {
                for j in i + 1..POINTS {
                    for k in j + 1..POINTS {
                        let [a, b, c] = [i, j, k].map(|n| vertices[n]);
                        let cross = (b - a).cross(c - a);
                        let outward = cross.dot(a) > 0.;
                        let normal = if outward { cross } else { -cross };
                        if vertices.iter().all(|v| normal.dot(*v - a) < 0.00001) {
                            faces.push(if outward { [i, j, k] } else { [i, k, j] });
                        }
                    }
                }
            }
            Basalt { vertices, faces }
        })
        .collect()
});

struct Rock {
    shape: &'static Basalt,
    vertices: [Vec3; POINTS],
    heat: f32,
    opacity: f32,
}

impl Rock {
    fn draw(&self, mesh: &mut Mesh, center: Vec3, view: &View) {
        let light = (Vec3::NEG_Y * 0.43 - center).normalize();
        let sky = vec3(-0.52, 0.74, 0.42);
        for (i, &indices) in self.shape.faces.iter().enumerate() {
            let points = indices.map(|n| self.vertices[n] + center);
            let [a, b, c] = points;
            let normal = (b - a).cross(c - a).normalize_or_zero();
            let eye = (view.eye - a).normalize_or_zero();
            if eye.dot(normal) <= 0. {
                continue;
            }
            let rim = (1. - eye.dot(normal)).powi(3);
            let top = sky.dot(normal).max(0.);
            let bottom = light.dot(normal).max(0.);
            let rough = random(i as u32 + 54);
            let basalt = vec3(0.011, 0.009, 0.012) + vec3(0.072, 0.079, 0.099) * top.powi(2);
            let amber = vec3(1.05, 0.195, 0.013) * self.heat * (bottom.powi(3) + 0.64 * rim);
            let color = (basalt + amber) * (0.68 + 0.57 * rough);
            mesh.solid_triangle(points, color, self.opacity);
            mesh.triangle(points, GRAIN, color * (0.51 + 1.15 * rough) * self.opacity);
            if rough > 0.47 {
                let hot = vec3(2.6, 0.63, 0.039) * (bottom + 0.41 * rim + 0.018) * self.heat;
                let seam = [vec2(0.54, 0.213), vec2(0.86, 0.218), vec2(0.72, 0.495)];
                mesh.triangle(points, seam, hot * self.opacity);
            }
        }
    }
}

enum Particle {
    Rock(Rock),
    Dust {
        width: f32,
        height: f32,
        roll: f32,
        color: Vec3,
        opacity: f32,
    },
    Ember {
        velocity: Vec3,
        width: f32,
        light: Vec3,
    },
}

impl Particle {
    fn draw(&self, mesh: &mut Mesh, view: &View, p: Vec3) {
        match *self {
            Self::Rock(ref rock) => rock.draw(mesh, p, view),
            Self::Dust {
                width,
                height,
                roll,
                color,
                opacity,
            } => {
                let (s, c) = roll.sin_cos();
                let x = view.right * width;
                let y = view.up * height;
                mesh.smoke(DUST, p, x * c + y * s, y * c - x * s, color, opacity);
            }
            Self::Ember {
                velocity,
                width,
                light,
            } => {
                let eye = (view.eye - p).normalize_or_zero();
                let side = velocity.cross(eye).normalize_or(view.right);
                let tail = eye.cross(side) * (width + velocity.cross(eye).length() * 0.027);
                mesh.sprite(GLOW, p - tail * 0.22, tail, side * width, light);
                mesh.sprite(
                    GLOW,
                    p,
                    view.right * width * 3.6,
                    view.up * width * 3.6,
                    light * 0.13,
                );
            }
        }
    }
}

impl Slam {
    fn plume(&self, particles: &mut Vec<(Vec3, Particle)>) {
        // Dust pushed by the leading edge, followed by individual plumes
        // that roll upwards in its wake.
        for i in 0..148 {
            let k = 4000 + 11 * i;
            let dir = radial(2.39996 * i as f32 + random(k) * 0.1);
            let front = i < 68;
            let r = if front {
                self.radius
            } else {
                RADIUS * random(k + 1)
            };
            let age = if front {
                (self.time - RADIUS / self.speed).max(0.)
            } else {
                self.time - r / self.speed
            };
            let life = 0.32 + 0.43 * random(k + 2);
            if age < 0. || age >= life {
                continue;
            }
            let t = age / life;
            let x = if front {
                0.85 + 0.22 * random(k + 3)
            } else {
                1.
            };
            let width = (0.16 + 0.27 * random(k + 4)) * (1. + t) * smooth(0., 0.5, self.radius);
            let height = width * (0.38 + 0.57 * random(k + 5)) * (if front { 0.67 } else { 1. });
            let y = height * (0.69 + 0.22 * random(k + 6)) + 0.13 * t;
            let p = dir * (r * x + 0.28 * t) + Vec3::Y * y;
            let roll = random(k + 7) * TAU + (random(k + 8) - 0.5) * (t * 3. + self.time);
            let heat = (-6.2 * t).exp();
            let tint = vec3(0.095, 0.069, 0.049) + vec3(0.31, 0.13, 0.023) * heat;
            let gain = (1. - t).powi(2)
                * (if front {
                    0.49
                } else {
                    0.69 * smooth(0., 0.045, age)
                });
            particles.push((
                p,
                Particle::Dust {
                    width,
                    height,
                    roll,
                    color: tint * (0.47 + 0.76 * random(k + 9)),
                    opacity: gain,
                },
            ));
        }
        for i in 0..164 {
            let k = 1300 + i * 17;
            let r = RADIUS * random(k).powi(2);
            let age = self.time - r / self.speed;
            let life = 0.27 + 0.59 * random(k + 1);
            if age <= 0. || age >= life {
                continue;
            }
            let dir = radial(i as f32 * 2.4);
            let lateral = dir * (0.19 + (RADIUS - r) * random(k + 2) * 1.72);
            let speed = 0.75 + random(k + 3) * 4.42;
            let p = dir * r + lateral * age + Vec3::Y * age * (speed - 0.5 * GRAVITY * age);
            if p.y <= 0. {
                continue;
            }
            let velocity = lateral + Vec3::Y * (speed - GRAVITY * age);
            let width = 0.008 + 0.016 * random(k + 4);
            let light = self.gold.lerp(self.fire, age / life) * smooth(life, 0., age) * 1.64;
            particles.push((
                p,
                Particle::Ember {
                    velocity,
                    width,
                    light,
                },
            ));
        }
    }

    fn eject(&self, mesh: &mut Mesh, particles: &mut Vec<(Vec3, Particle)>) {
        for i in 0..92 {
            let id = i * 37 + 103;
            let dir = radial(i as f32 * 2.39996 + 0.29 * random(id));
            let r = if i < 6 {
                0.11 + 0.107 * i as f32
            } else {
                0.1 + 2.3 * random(id + 1).powi(2)
            };
            let age = self.time - r / self.speed;
            if age <= 0. {
                continue;
            }
            let energy = if i == 0 {
                1.
            } else {
                0.29 + 0.65 * random(id + 2)
            };
            let launch = (2. * GRAVITY * self.height * energy).sqrt();
            let flight = 2. * launch / GRAVITY;
            let air = age.min(flight);
            let landed = age - flight;
            let dust_life = (0.48 - 0.115 * r).min(2.49 - r / self.speed - flight);
            if landed >= dust_life {
                continue;
            }
            let distance = (RADIUS - r) * (0.55 + 0.41 * random(id + 3)) * air;
            let ground = dir * (r + distance);
            let size = match i {
                0..=8 => 0.092 + 0.082 * random(id + 4),
                9..=38 => 0.031 + 0.058 * random(id + 4),
                _ => 0.01 + 0.019 * random(id + 4),
            };
            if landed > 0. {
                let t = landed / dust_life;
                let span = size * (1.1 + 4.8 * t.sqrt());
                let center = ground + Vec3::Y * span * 0.35;
                particles.push((
                    center,
                    Particle::Dust {
                        width: span,
                        height: span * 0.44,
                        roll: random(id + 5) * TAU + t,
                        color: vec3(0.27, 0.16, 0.087) * (1. - t * 0.64),
                        opacity: 0.93 * (1. - t).powi(2),
                    },
                ));
            }
            let fade = smooth(dust_life * 0.94, 0., landed);
            if fade == 0. {
                continue;
            }
            let shape = &STONES[(i % 16) as usize];
            let axis = (dir.cross(Vec3::Y) + Vec3::Y * (random(id + 6) - 0.5)).normalize();
            let spin = Quat::from_axis_angle(
                axis,
                random(id + 7) * TAU + air * (3. + 8. * random(id + 8)),
            ) * Quat::from_rotation_y(random(id + 9) * TAU);
            let rise = smooth(0., 0.041, age);
            let vertices = shape.vertices.map(|v| (spin * v) * size * rise);
            // The trajectory describes bottom clearance. Recompute the
            // supporting vertex after each tumble, and freeze on contact.
            let low = vertices.iter().map(|v| v.y).fold(f32::INFINITY, f32::min);
            let altitude = (air * (launch - 0.5 * GRAVITY * air)).max(0.);
            let center = ground.with_y(altitude - low);
            let extent = size * (2.8 + altitude);
            mesh.smoke(
                GLOW,
                ground,
                Vec3::X * extent,
                Vec3::Z * extent,
                Vec3::ZERO,
                fade * rise * 0.94 / (1. + 5. * altitude),
            );
            let heat = (-2.1 * air).exp() + 0.29 * energy;
            if i < 36 && age < 0.4 && landed < 0. {
                let velocity = dir * distance / age + Vec3::Y * (launch - GRAVITY * age);
                let tail = ground.with_y(altitude) - velocity * age.min(0.015);
                let light = self.fire.lerp(self.gold, 0.45) * heat * smooth(0.4, 0.03, age) * rise;
                particles.push((
                    tail,
                    Particle::Ember {
                        velocity: velocity * 1.8,
                        width: 0.035 + size * 0.14,
                        light,
                    },
                ));
            }
            particles.push((
                center,
                Particle::Rock(Rock {
                    shape,
                    vertices,
                    heat,
                    opacity: fade,
                }),
            ));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rotating_rocks_clear_the_floor_and_land_before_reset() {
        let mut mesh = Mesh::default();
        let mut particles = Vec::new();
        for (speed, height) in [(2., 1.6), (5., 0.9), (10., 0.2)] {
            let mut peak = 0_f32;
            for tick in 0..500 {
                let time = tick as f32 / 200.;
                let slam = Slam {
                    speed,
                    time,
                    height,
                    radius: (time * speed).min(RADIUS),
                    cracks: 10,
                    fire: Vec3::ONE,
                    gold: Vec3::ONE,
                };
                particles.clear();
                mesh.vertices.clear();
                slam.eject(&mut mesh, &mut particles);
                if time < 0.1 / speed || time >= 2.495 {
                    assert!(particles.is_empty());
                }
                for (p, particle) in &particles {
                    if let Particle::Rock(rock) = particle {
                        let bottom = rock
                            .vertices
                            .iter()
                            .map(|v| v.y + p.y)
                            .fold(f32::INFINITY, f32::min);
                        assert!(bottom >= 0.);
                        assert!(time < 2.34 || bottom < 0.00001);
                        peak = peak.max(bottom);
                    }
                }
            }
            assert!((peak - height).abs() < 0.0001);
        }
    }
}
