use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("crystals", "Crystals", 3., 11., 1.),
    Control::new("spacing", "Spacing (m)", 0.24, 0.65, 0.01),
    Control::new("spawn_delay", "Spawn delay (s)", 0., 0.12, 0.01),
];

const FROST: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const EDGE: Vec2 = vec2(0.5, 0.5);
const FROST_TIME: f32 = 0.04;
const FULL_HEIGHT: f32 = FROST_TIME + 0.14;
const FRACTURE: f32 = 1.75;
const END: f32 = 2.5;

fn sample(id: u32) -> f32 {
    let x = id.wrapping_mul(0x9e37_79b9);
    let x = (x ^ (x >> 16)).wrapping_mul(0x85eb_ca6b);
    ((x ^ (x >> 13)) >> 8) as f32 / 16_777_216.
}

fn smooth(start: f32, end: f32, age: f32) -> f32 {
    let u = ((age - start) / (end - start)).clamp(0., 1.);
    u * u * (3. - 2. * u)
}

struct Crystal {
    seed: u32,
    base: Vec3,
    axis: Vec3,
    radius: f32,
    age: f32,
    split: f32,
}

impl Crystal {
    fn new(i: u32, count: u32, spacing: f32, delay: f32, time: f32) -> Self {
        let seed = (i + 1) * 4096;
        let offset = i as f32 - 0.5 * (count - 1) as f32;
        let base = vec3(0.88, 0., -0.475).normalize() * (offset * spacing);
        let age = time - i as f32 * delay;
        let growth = smooth(FROST_TIME, FULL_HEIGHT, age);
        // Keep the tallest spires off the ends of the row. Each one fans
        // independently across and along the line of frozen ground.
        let height = [
            1.42, 2.03, 1.36, 2.4, 1.62, 2.08, 1.47, 2.21, 1.28, 1.92, 1.4,
        ][i as usize];
        let lean = offset * 0.46 / (count - 1) as f32;
        let tilt = (sample(seed) - 0.5) * 0.27;
        let axis = vec3(lean + tilt, height, (sample(seed + 1) - 0.5) * 0.68) * growth;
        let radius = (0.135 + 0.047 * height).min(spacing * 0.48) * growth.sqrt();
        Self {
            seed,
            base,
            axis,
            radius,
            age,
            split: time - FRACTURE - 0.18 - sample(seed + 2) * 0.11,
        }
    }

    // Shared corners keep the jagged fracture continuous around all six
    // faces. A sloping shoulder makes the pointed crown asymmetrical.
    fn edge(&self, i: u32) -> [Vec3; 3] {
        let angle = TAU * (i as f32 / 6. + sample(self.seed + 3));
        let ray = vec3(angle.cos(), 0., angle.sin()) * self.radius;
        let shoulder = 0.55 + 0.11 * (angle + sample(self.seed + 4) * TAU).sin();
        let base = self.base + ray;
        let top = base + (self.axis - ray * 0.28) * shoulder;
        let split = 0.26 + 0.47 * sample(self.seed + 11 + i);
        [base, base.lerp(top, split), top]
    }
}

struct Ice<'a> {
    view: &'a View,
    blue: Vec3,
    white: Vec3,
    time: f32,
}

struct Facet {
    points: [Vec3; 3],
    uv: [Vec2; 3],
    seed: u32,
    crown: bool,
}

impl Facet {
    fn center(&self) -> Vec3 {
        (self.points[0] + self.points[1] + self.points[2]) / 3.
    }

    fn normal(&self) -> Vec3 {
        let [a, b, c] = self.points;
        (b - a).cross(c - a).normalize_or_zero()
    }

    // The detached pieces start on the actual cut surfaces. Eject them
    // along the surface normals, tumbling about their individual centers.
    fn detach(&mut self, elapsed: f32) {
        let center = self.center();
        let n = self.normal();
        let velocity =
            n * (0.75 + 1.26 * sample(self.seed)) + Vec3::Y * (0.23 + 1.12 * sample(self.seed + 1));
        let axis = n.cross(Vec3::Y).normalize_or(Vec3::Z);
        let spin = Quat::from_axis_angle(axis, elapsed * (23. * sample(self.seed + 2) - 11.));
        let scale = (1. - smooth(0., 0.4, elapsed)).powi(3);
        let travel = elapsed * (velocity - Vec3::Y * (4.905 * elapsed));
        self.points = self
            .points
            .map(|p| center + travel + spin * (p - center) * scale);
        let bottom = self.points.iter().map(|p| p.y).fold(0., f32::min);
        for p in &mut self.points {
            p.y -= bottom;
        }
    }
}

impl Ice<'_> {
    fn glow(&self, mesh: &mut Mesh, pos: Vec3, r: f32, light: Vec3) {
        mesh.sprite(GLOW, pos, self.view.right * r, self.view.up * r, light);
    }

    fn line(&self, mesh: &mut Mesh, a: Vec3, b: Vec3, width: f32, light: Vec3) {
        let side = (b - a).cross(self.view.eye - a).normalize_or(self.view.up);
        mesh.sprite(EDGE, (a + b) * 0.5, (b - a) * 0.5, side * width, light);
    }

    fn fissure(&self, mesh: &mut Mesh, a: Vec3, b: Vec3, power: f32) {
        let side = (b - a).cross(self.view.eye - a).normalize_or(self.view.up);
        let offset = side * (0.006 * power);
        let tint = self.white * power;
        mesh.solid_triangle([a - offset, a + offset, b + offset], tint, 0.88);
        mesh.solid_triangle([a - offset, b - offset, b + offset], tint, 0.88);
        self.line(mesh, a, b, 0.067, tint);
    }

    fn glint(&self, mesh: &mut Mesh, p: Vec3, r: f32, power: f32) {
        let x = self.view.right;
        let y = self.view.up;
        let light = self.white * power;
        self.glow(mesh, p, r * 0.84, light * 1.3);
        mesh.sprite(EDGE, p, x * r, y * (r * 0.14), light);
        mesh.sprite(EDGE, p, y * (r * 0.73), x * (r * 0.15), light);
    }

    fn frost(&self, mesh: &mut Mesh, c: &Crystal) {
        let onset = smooth(0., FROST_TIME, c.age);
        let size = 0.34 * onset + (0.31 + 0.2 * sample(c.seed + 6)) * smooth(0.01, 0.34, c.age);
        let flash = 1. - smooth(FROST_TIME, 0.36, c.age);
        let light = self.blue * onset * (1. - smooth(2., END, self.time));
        let spin = Quat::from_rotation_y(sample(c.seed + 5) * TAU);
        let x = spin * Vec3::X * size;
        let z = spin * Vec3::Z * size;
        mesh.sprite(GLOW, c.base, x * 1.7, z * 1.7, light * (0.39 + flash));
        mesh.sprite(FROST, c.base, x, z, light * (0.41 + flash * 0.54));
        self.glow(mesh, c.base, size, light * (0.26 + flash * 0.64));
        // A soft, elongated transmission glow, behind the solid facets.
        mesh.sprite(
            GLOW,
            c.base + c.axis * 0.43,
            self.view.right * size,
            c.axis * 0.9,
            light * (0.21 + flash * 0.26) * (1. - smooth(0., 0.23, c.split)),
        );
    }

    fn chip(&self, mesh: &mut Mesh, center: Vec3, pose: Quat, size: f32, fade: f32) {
        let corners = [
            vec3(0., 1., -0.23),
            vec3(0., -0.81, -0.18),
            vec3(-0.43, 0.12, 0.14),
            vec3(0.36, 0.11, 0.27),
        ]
        .map(|p| center + pose * p * size);
        for indices in [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]] {
            let [a, b, d] = indices.map(|i| corners[i]);
            let n = (b - a).cross(d - a).normalize_or_zero();
            if n.dot(self.view.eye - a) > 0. {
                let light = n.dot(vec3(-0.65, 0.72, 0.24)).max(0.);
                let color = self.blue * (0.15 + 0.57 * light) + self.white * light.powi(4);
                mesh.solid_triangle([a, b, d], color, fade);
            }
        }
        self.glow(mesh, center, size * 2.4, self.blue * (0.25 * fade));
    }

    fn spray(&self, mesh: &mut Mesh, c: &Crystal, front: bool) {
        let burst = if c.split > 0. {
            c.split
        } else {
            c.age - FULL_HEIGHT
        };
        let gain = smooth(FROST_TIME, FULL_HEIGHT, c.age) * (1. - smooth(2.04, END, self.time));
        for i in 0..24 {
            let id = c.seed + 512 + 16 * i;
            let angle = TAU * sample(id);
            let radial = vec3(angle.cos(), 0., angle.sin());
            if (radial.dot(self.view.eye - c.base) > 0.) != front {
                continue;
            }
            // Cold air lifts fine frost even while the large spires hold.
            let h = (sample(id + 1) + c.age * (0.37 + 0.22 * sample(id + 2))).fract();
            let p = c.base
                + radial * (0.18 + 0.62 * sample(id + 3) + h * 0.19)
                + Vec3::Y * (h * h * (1. + 1.49 * sample(id + 4)));
            let blink = (c.age * 9. + angle).sin().max(0.).powi(6);
            let fade = gain * (1. - smooth(0.63, 1., h)) * smooth(0., 0.13, h);
            let light = self.blue * 0.56 + self.white * blink * 0.85;
            self.glow(mesh, p, 0.029 + 0.028 * sample(id + 5), light * fade);

            if i >= 12 || !(0.0..0.63).contains(&burst) {
                continue;
            }
            let speed = 0.76 + 1.38 * sample(id + 6);
            let velocity = radial * speed + Vec3::Y * (1.24 + 2.43 * sample(id + 7));
            let start = c.base + c.axis * (0.14 + 0.64 * sample(id + 8)) + radial * c.radius;
            let pos = start + burst * (velocity - Vec3::Y * burst * 4.905);
            let life = 0.37 + 0.26 * sample(id + 9);
            let fade = gain * (1. - smooth(0.08, life, burst)) * smooth(0., 0.11, pos.y);
            if fade > 0. {
                let spin = burst * (4. + 11. * sample(id + 10));
                let pose =
                    Quat::from_rotation_y(angle - spin) * Quat::from_rotation_z(angle + spin);
                let radius = (0.034 + 0.058 * sample(id + 11)) * fade.sqrt();
                self.chip(mesh, pos, pose, radius, fade);
                if i % 4 == 0 {
                    self.glint(mesh, pos, 0.094, fade * (0.21 + blink));
                }
            }
        }
    }

    fn facet(&self, mesh: &mut Mesh, c: &Crystal, face: &Facet) {
        let n = face.normal();
        let v = (self.view.eye - face.center()).normalize_or(self.view.up);
        let facing = n.dot(v);
        if facing <= 0. {
            return;
        }
        let key = vec3(-0.81, 0.46, 0.36);
        let diffuse = n.dot(key).max(0.);
        let rim = (1. - facing.abs()).powi(3);
        let shine = n.dot((v + key).normalize_or(Vec3::Y)).max(0.).powi(20);
        let crown = if face.crown { 1. } else { 0. };
        let fade = 1. - smooth(0.12, 0.45, c.split);
        let frost = smooth(-0.09, 0.03, c.split) * (1. - smooth(0.03, 0.22, c.split));
        let glass = vec3(0.004, 0.009, 0.069)
            + self.blue * (0.008 + 0.51 * diffuse.powi(2) + 0.055 * rim + 0.027 * crown)
            + self.white * (shine * 0.28 + frost * 0.067);
        mesh.solid_triangle(face.points, glass, (0.89 + 0.08 * rim) * fade);

        // The streaks cling to the facets. A second set of coordinates
        // samples the halo across the interior to simulate transmitted light.
        mesh.triangle(
            face.points,
            face.uv.map(|p| p * 0.493 + Vec2::splat(0.003)),
            (self.white * 0.105 + self.blue * 0.27) * (0.35 + diffuse) * fade,
        );
        let core = face
            .uv
            .map(|p| vec2(0.25 + 0.12 * (p.x - 0.5), 0.75 + 0.25 * (p.y - 0.43)));
        mesh.triangle(
            face.points,
            core,
            self.blue * (0.12 + diffuse * 0.51 + rim * 0.43) * fade,
        );

        // A white reflection travels obliquely toward the point, once as
        // the ice forms and a second time more slowly while it is at rest.
        let sweep = if c.age < 0.6 {
            (c.age - 0.09) * 3.5
        } else {
            (c.age - 0.85) * 1.7
        };
        if (-0.2..1.25).contains(&sweep) {
            let uv = face.uv.map(|p| {
                vec2(
                    0.25 + 0.048 * (p.x - 0.5),
                    0.75 + (p.y - 1. + sweep + 0.09 * (p.x - 0.5)).clamp(-1., 1.) * 0.247,
                )
            });
            let flash = if c.age < 0.6 { 1. } else { 0.39 };
            mesh.triangle(
                face.points,
                uv,
                self.white * (0.042 + diffuse * 0.34) * flash * fade,
            );
        }
    }

    fn crystal(&self, mesh: &mut Mesh, c: &Crystal) {
        let tip = c.base + c.axis;
        let mut faces = Vec::with_capacity(30);
        for i in 0..6 {
            let [a, b, d] = c.edge(i);
            let [e, f, g] = c.edge((i + 1) % 6);
            let points = [a, b, d, e, f, g, tip];
            let triangles = [[0, 1, 3], [3, 1, 4], [1, 2, 4], [4, 2, 5], [2, 6, 5]];
            for (j, indices) in triangles.into_iter().enumerate() {
                let seed = c.seed + 50 * i + 7 * j as u32;
                let mut face = Facet {
                    points: indices.map(|k| points[k]),
                    uv: indices.map(|k| {
                        let u = match k {
                            0..=2 => 0.,
                            3..=5 => 1.,
                            _ => 0.5,
                        };
                        vec2(u, 1. - points[k].y / c.axis.y)
                    }),
                    seed,
                    crown: j == 4,
                };
                if c.split > 0. {
                    face.detach(c.split);
                }
                faces.push(face);
            }
        }
        if c.split > 0. {
            let depth = |p: &Facet| p.center().distance_squared(self.view.eye);
            faces.sort_by(|a, b| depth(b).total_cmp(&depth(a)));
        }
        for f in &faces {
            self.facet(mesh, c, f);
        }
        if c.split > 0. {
            return;
        }

        let flash = (1. - ((c.age - FULL_HEIGHT) * 8.).abs()).max(0.);
        let crack = smooth(FRACTURE, FRACTURE + 0.16, self.time);
        for i in 0..6 {
            let [a, b, d] = c.edge(i);
            let [e, f, g] = c.edge((i + 1) % 6);
            let side = (d - a).cross(e - a).dot(self.view.eye - a) > 0.;
            let cap = (tip - d).cross(g - d).dot(self.view.eye - d) > 0.;
            let shimmer = (c.age * 8. + sample(c.seed + i) * TAU)
                .sin()
                .max(0.)
                .powi(5);
            let light = self.white * (0.18 + 0.35 * flash + shimmer * 0.51);
            if side {
                self.line(mesh, a, d, 0.051, light * 0.53);
                if crack > 0. {
                    self.fissure(mesh, b, b.lerp(f, crack), crack * 1.6);
                    self.fissure(mesh, f, f.lerp(d, crack * crack), crack * 0.92);
                    self.fissure(mesh, b, b.lerp(e, crack * 0.81), crack * 0.59);
                }
            }
            if cap {
                self.line(mesh, d, tip, 0.059, light * 1.3);
                self.line(mesh, d, g, 0.045, light);
                if shimmer > 0.54 {
                    self.glint(mesh, d, 0.14, (shimmer - 0.54) * 1.7);
                }
            }
        }
        let gleam = (c.age * 6. + sample(c.seed + 7) * TAU)
            .sin()
            .max(0.)
            .powi(6);
        self.glow(mesh, tip, 0.11, self.blue * 0.32);
        self.glint(mesh, tip, 0.16 + 0.07 * flash, gleam * 0.73 + flash * 1.3);
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    // Open on the rolling front, with the last spire just leaving the ground.
    let time = (time + 0.42).rem_euclid(fx.duration);
    if time >= END {
        return;
    }
    let ice = Ice {
        view,
        blue: fx.ribbon.into(),
        white: fx.spark.into(),
        time,
    };
    let count = fx.param("crystals") as u32;
    let spacing = fx.param("spacing");
    let delay = fx.param("spawn_delay");
    let mut crystals = (0..count)
        .map(|i| Crystal::new(i, count, spacing, delay, time))
        .filter(|c| c.age > 0.)
        .collect::<Vec<_>>();
    let toward_eye = view.right.cross(view.up);
    crystals.sort_by(|a, b| a.base.dot(toward_eye).total_cmp(&b.base.dot(toward_eye)));
    for c in &crystals {
        ice.frost(mesh, c);
    }
    for c in &crystals {
        if c.age > FROST_TIME {
            ice.spray(mesh, c, false);
            if c.split < 0.4 {
                ice.crystal(mesh, c);
            }
            ice.spray(mesh, c, true);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn last_spire_reaches_full_height_at_1380_ms_with_maximum_delay() {
        let last = |t| Crystal::new(10, 11, 0.65, 0.12, t);
        let first = Crystal::new(0, 11, 0.65, 0.12, 1.38);
        assert!((last(1.38).base.distance(first.base) - 6.5).abs() < 1e-5);
        assert_eq!(last(1.239).axis, Vec3::ZERO);
        let half = last(1.31).axis;
        assert!(half.y > 0.);
        assert!((2. * half - last(1.38).axis).length() < 1e-5);
        assert_eq!(last(1.38).axis, last(1.75).axis);
    }

    #[test]
    fn simultaneous_narrow_spires_have_separate_bases() {
        let mut prev = Crystal::new(0, 11, 0.24, 0., FULL_HEIGHT);
        for i in 1..11 {
            let c = Crystal::new(i, 11, 0.24, 0., FULL_HEIGHT);
            assert!(c.radius > 0.);
            assert!(c.radius + prev.radius < c.base.distance(prev.base));
            prev = c;
        }
    }
}
