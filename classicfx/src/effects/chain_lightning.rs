use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("jumps", "Jumps", 1., 6., 1.),
    Control::new("branches", "Branches per arc", 0., 7., 1.),
    Control::new("jitter", "Path jitter (m)", 0., 0.44, 0.01),
    Control::new("refresh_hz", "Refresh (Hz)", 1., 30., 1.),
    Control::new("arc_width", "Arc width", 0.35, 2.5, 0.05),
    Control::new("branch_length", "Branch length (m)", 0.1, 1.2, 0.01),
    Control::new("jump_delay", "Jump delay (s)", 0.04, 0.28, 0.01),
    Control::new("sparks", "Sparks per hit", 0., 40., 1.),
];

const RUNE: Vec2 = Vec2::ZERO;
const BOLT: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const FLARE: Vec2 = vec2(0.5, 0.5);

fn random(id: u32) -> f32 {
    let x = id.wrapping_mul(0x9e37_79b9);
    let x = (x ^ (x >> 16)).wrapping_mul(0x85eb_ca6b);
    ((x ^ (x >> 13)) >> 8) as f32 / 16_777_216.
}

struct Storm<'a> {
    view: &'a View,
    fx: &'a Settings,
    tick: u32,
    next: u32,
    blend: f32,
    period: f32,
    delay: f32,
    color: Vec3,
    spark: Vec3,
}

impl Storm<'_> {
    // Keep a stable channel underneath the high-frequency displacement.
    fn noise(&self, id: u32) -> f32 {
        let a = random(id ^ self.tick);
        let b = random(id ^ self.next);
        1.2 * random(id) + 0.8 * (a + (b - a) * self.blend) - 1.
    }

    // Recursive midpoint displacement in the plane normal to the discharge.
    fn path<const N: usize>(&self, a: Vec3, b: Vec3, seed: u32, mut radius: f32) -> [Vec3; N] {
        debug_assert!((N - 1).is_power_of_two());
        let axis = (b - a).normalize_or(Vec3::X);
        let side = Vec3::Z.cross(axis).normalize_or(Vec3::Y);
        let depth = axis.cross(side);
        let mut points = [a; N];
        points[N - 1] = b;
        let mut step = (N - 1) / 2;
        while step > 0 {
            for i in (step..N).step_by(2 * step) {
                let id = seed + 2 * i as u32;
                points[i] = (points[i - step] + points[i + step]) * 0.5
                    + (side * self.noise(id) + depth * self.noise(id + 1)) * radius;
            }
            step /= 2;
            radius *= 0.58;
        }
        points
    }

    fn power(&self, age: f32) -> f32 {
        let t = age.rem_euclid(self.period) / self.period;
        let onset = (t * self.period / 0.05).min(1.);
        0.055 + onset * ((-4. * t * t).exp() + 0.8 * (-18. * t).exp())
    }

    fn stroke(
        &self,
        mesh: &mut Mesh,
        points: &[Vec3],
        age: f32,
        width: f32,
        color: Vec3,
        fork: bool,
    ) {
        let segments = points.len() - 1;
        // A shared pair of edges per joint avoids cracks and bright seams.
        let offset = |i: usize| {
            let tangent = points[(i + 3).min(segments)] - points[i.saturating_sub(3)];
            tangent
                .cross(self.view.eye - points[i])
                .normalize_or(self.view.up)
                * width
        };
        let mut left = offset(0);
        for (i, pair) in points.windows(2).enumerate() {
            let u = i as f32 / segments as f32;
            let v = (i + 1) as f32 / segments as f32;
            let taper = if fork { 1. - u } else { 1. };
            let right = offset(i + 1) * (0.54 + 0.46 * taper);
            let power = self.power(age - self.delay * u);
            mesh.quad(
                [
                    pair[0] + left,
                    pair[1] + right,
                    pair[0] - left,
                    pair[1] - right,
                ],
                BOLT,
                [0.01 + 0.98 * u, 0.01 + 0.98 * v],
                color * power * taper,
            );
            left = right;
        }
    }

    fn discharge(&self, mesh: &mut Mesh, a: Vec3, b: Vec3, age: f32, seed: u32) {
        let width = self.fx.param("arc_width");
        let jitter = self.fx.param("jitter");
        let arc = self.path::<33>(a, b, seed, jitter * 1.4);
        self.stroke(mesh, &arc, age, 0.021 * width, self.spark * 2.5, false);
        for (i, p) in arc.iter().enumerate() {
            let glow = self.power(age - self.delay * i as f32 / 32.);
            mesh.sprite(
                GLOW,
                *p,
                self.view.right * width * 0.19,
                self.view.up * width * 0.19,
                self.color * glow * 0.23,
            );
        }
        let echo = self.path::<33>(a, b, seed + 800, jitter);
        self.stroke(mesh, &echo, age, 0.012 * width, self.color * 0.46, false);

        // Forks grow from actual channel vertices, so roots never detach.
        let count = self.fx.param("branches") as u32;
        let axis = (b - a).normalize_or(Vec3::X);
        let side = Vec3::Z.cross(axis).normalize_or(Vec3::Y);
        for branch in 0..count {
            let id = seed + 100 * (branch + 1);
            let u = (branch as f32 + 0.3 + 0.4 * random(id)) / count as f32;
            let root = arc[(u * 32.).round() as usize];
            let sign = if branch % 2 == 0 { 1. } else { -1. };
            let dir = (side * sign + axis * (0.24 + random(id + 1)) + Vec3::Z * self.noise(id + 2))
                .normalize_or(side);
            let length = self.fx.param("branch_length") * (0.53 + random(id + 3) * 0.6);
            let tip = root + dir * length;
            let fork = self.path::<17>(root, tip, id, jitter * length);
            let age = age - self.delay * u;
            self.stroke(mesh, &fork, age, 0.018 * width, self.color * 1.6, true);
            let end = fork[7] + (dir * 0.4 - axis * 0.25) * length;
            let twig = self.path::<9>(fork[7], end, id + 50, jitter * length * 0.34);
            self.stroke(mesh, &twig, age, 0.013 * width, self.spark * 0.38, true);
        }
    }

    fn stone(&self, mesh: &mut Mesh, p: Vec3, spin: f32, age: f32, seed: u32) {
        let right = self.view.right;
        let up = self.view.up;
        let floor = vec3(p.x, 0.115 * p.x * p.x, p.z);
        let rotation = Quat::from_rotation_y(spin);
        let power = self.power(age);
        let glow = self.color * (0.16 + power * 0.31);
        mesh.sprite(
            RUNE,
            floor,
            rotation * Vec3::X * 0.44,
            rotation * Vec3::Z * 0.44,
            glow,
        );
        mesh.sprite(GLOW, floor, Vec3::X * 0.9, Vec3::Z * 0.9, glow * 0.56);
        mesh.sprite(
            GLOW,
            floor.lerp(p, 0.5),
            right * 0.18,
            (p - floor) * 0.61,
            glow * 0.18,
        );

        // Two pyramids share a rotating hexagonal waist. Sample the halo
        // gradient across each face to concentrate the light in its facets.
        let facet =
            |n: usize| p + Quat::from_rotation_y(spin + TAU * n as f32 / 6.) * Vec3::X * 0.15;
        let uv = [vec2(0.25, 0.75), vec2(0.31, 0.75), vec2(0.26, 0.75)];
        for i in 0..6 {
            let a = facet(i);
            let b = facet(i + 1);
            mesh.triangle([a, b, p + Vec3::Y * 0.25], uv, self.color * 0.35);
            mesh.triangle([b, a, p - Vec3::Y * 0.37], uv, self.spark * 0.22);
        }
        mesh.sprite(GLOW, p, right * 0.76, up * 0.76, glow * 0.85);
        mesh.sprite(FLARE, p, right * 0.52, up * 0.49, self.spark * power * 2.);

        for i in 0..self.fx.param("sparks") as u32 {
            let id = seed + 3 * i;
            let t = (age.rem_euclid(self.period) / self.period + random(id) * 0.15).min(1.);
            let angle = TAU * random(id + 1);
            let speed = 0.5 + 0.65 * random(id + 2);
            let velocity = vec3(angle.cos(), angle.sin() + 0.37, random(id) - 0.5) * speed;
            let pos = p + velocity * t - Vec3::Y * (t * t * 1.12);
            let color = self.spark * (1. - t).powi(2) * 3.;
            let motion = velocity - Vec3::Y * (2.24 * t);
            let across = motion.cross(self.view.eye - pos).normalize_or(right);
            mesh.sprite(GLOW, pos, across * 0.024, motion * (0.12 - 0.10 * t), color);
            if i % 4 == 0 {
                mesh.sprite(FLARE, pos, right * 0.071, up * 0.086, color);
            }
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let cycle = time / fx.duration;
    let ticks = (fx.duration * fx.param("refresh_hz")).round().max(1.);
    let tick = (cycle * ticks).floor();
    let fraction = cycle * ticks - tick;
    let storm = Storm {
        view,
        fx,
        tick: (tick as u32).wrapping_mul(0x17ac_1e93),
        next: (((tick + 1.) % ticks) as u32).wrapping_mul(0x17ac_1e93),
        blend: fraction * fraction * (3. - 2. * fraction),
        period: fx.duration * 0.5,
        delay: fx.param("jump_delay"),
        color: fx.ribbon.into(),
        spark: fx.spark.into(),
    };
    let jumps = fx.param("jumps") as u32;
    let mut previous = Vec3::ZERO;
    for i in 0..=jumps {
        let t = i as f32 / jumps as f32;
        let spin = cycle * TAU + i as f32 * 1.62;
        let sign = if i % 2 == 0 { 1. } else { -1. };
        let p = vec3(
            (t - 0.5) * 4.38,
            1.22 + sign * 0.37 + 0.09 * spin.sin() + 0.25 * (t * TAU * 1.2).sin(),
            0.79 * (t * TAU + 0.3).sin() - sign * 0.15,
        );
        let age = time + (jumps - i) as f32 * storm.delay + 0.08;
        let seed = 2048 * (i + 1);
        if i > 0 {
            storm.discharge(mesh, previous, p, age + storm.delay, seed);
        }
        storm.stone(mesh, p, spin, age, seed + 1024);
        previous = p;
    }
}
