use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("jumps", "Jumps", 1., 6., 1.),
    Control::new("strands", "Main bolts", 1., 5., 1.),
    Control::new("branches", "Branches per bolt", 0., 7., 1.),
    Control::new("branch_depth", "Branch depth", 1., 3., 1.),
    Control::new("branch_chance", "Branch chance", 0., 1., 0.05),
    Control::new("branch_length", "Branch length (m)", 0.1, 1.2, 0.01),
    Control::new("jitter", "Path jitter (m)", 0., 0.44, 0.01),
    Control::new("refresh_hz", "Refresh (Hz)", 1., 30., 1.),
    Control::new("arc_width", "Arc width", 0.35, 2.5, 0.05),
    Control::new("jump_delay", "Jump delay (s)", 0.04, 0.28, 0.01),
    Control::new("discharge_time", "Discharge (s)", 0.08, 1.5, 0.01),
    Control::new("afterglow", "Afterglow (s)", 0.01, 1.5, 0.01),
    Control::new("sparks", "Sparks per hit", 0., 40., 1.),
];

const RUNE: Vec2 = Vec2::ZERO;
const BOLT: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const FLARE: Vec2 = vec2(0.5, 0.5);
const STEPS: usize = 64;

fn random(id: u32) -> f32 {
    let x = id.wrapping_mul(0x9e37_79b9);
    let x = (x ^ (x >> 16)).wrapping_mul(0x85eb_ca6b);
    ((x ^ (x >> 13)) >> 8) as f32 / 16_777_216.
}

// Each bolt samples its own repeating noise sequence. Independent offsets
// let one bolt redraw while its neighbours still illuminate the old path.
struct Noise {
    tick: u32,
    next: u32,
    blend: f32,
}

impl Noise {
    fn new(cycle: f32, updates: f32, seed: u32) -> Self {
        let count = updates.round().max(1.);
        let tick = cycle * count + random(seed);
        let f = tick.fract();
        let key = |n: f32| ((n % count) as u32).wrapping_mul(0x17ac_1e93) ^ seed;
        Self {
            tick: key(tick.floor()),
            next: key(tick.floor() + 1.),
            blend: f * f * (3. - 2. * f),
        }
    }

    fn sample(&self, id: u32) -> f32 {
        let a = random(id ^ self.tick);
        let b = random(id ^ self.next);
        2. * (a + (b - a) * self.blend) - 1.
    }

    // Repeatedly split the gaps between existing knots. Keeping all path
    // coordinates in world space also keeps branch roots fixed under orbit.
    fn subdivide(&self, path: &mut [Vec3], mut step: usize, mut radius: f32, salt: u32) {
        let axis = (path[path.len() - 1] - path[0]).normalize_or(Vec3::X);
        let side = Vec3::Z.cross(axis).normalize_or(Vec3::Y);
        let depth = axis.cross(side);
        while step > 0 {
            for i in (step..path.len()).step_by(2 * step) {
                let id = salt + 3 * i as u32;
                let midpoint = 0.5 + self.sample(id) * 0.14;
                path[i] = path[i - step].lerp(path[i + step], midpoint)
                    + (side * self.sample(id + 1) + depth * self.sample(id + 2)) * radius;
            }
            step /= 2;
            radius *= 0.55;
        }
    }
}

struct Storm<'a> {
    view: &'a View,
    fx: &'a Settings,
    cycle: f32,
    period: f32,
    delay: f32,
    hold: f32,
    fade: f32,
    jitter: f32,
    chance: f32,
    color: Vec3,
    spark: Vec3,
}

#[derive(Clone, Copy)]
struct Stroke {
    age: f32,
    width: f32,
    color: Vec3,
}

impl Storm<'_> {
    fn power(&self, age: f32) -> f32 {
        let t = age.rem_euclid(self.period);
        let onset = (t / 0.045).min(1.);
        let tail = (1. - (t - self.hold).max(0.) / self.fade).max(0.);
        0.026 + onset * tail * tail * (0.88 + 0.64 * (-12. * t).exp())
    }

    fn stroke(&self, mesh: &mut Mesh, points: &[Vec3], line: Stroke, taper: bool) {
        let segments = points.len() - 1;
        // A shared pair of edges per joint avoids cracks and bright seams.
        let offset = |i: usize| {
            let tangent = points[(i + 2).min(segments)] - points[i.saturating_sub(2)];
            tangent
                .cross(self.view.eye - points[i])
                .normalize_or(self.view.up)
                * line.width
        };
        let mut left = offset(0);
        for (i, pair) in points.windows(2).enumerate() {
            let u = i as f32 / segments as f32;
            let v = (i + 1) as f32 / segments as f32;
            let intensity = if taper { 1. - u } else { 1. };
            let right = offset(i + 1) * (0.54 + 0.46 * intensity);
            let power = self.power(line.age - self.delay * u);
            mesh.quad(
                [
                    pair[0] + left,
                    pair[1] + right,
                    pair[0] - left,
                    pair[1] - right,
                ],
                BOLT,
                [0.01 + 0.98 * u, 0.01 + 0.98 * v],
                line.color * power * intensity,
            );
            left = right;
        }
    }

    // Two shoots at most per child and three generations bound the cost
    // even with every candidate branch enabled.
    fn forks(
        &self,
        mesh: &mut Mesh,
        parent: &[Vec3],
        line: Stroke,
        noise: &Noise,
        seed: u32,
        depth: u32,
    ) {
        let root_level = parent.len() == STEPS + 1;
        let count = if root_level {
            self.fx.param("branches") as u32
        } else {
            2
        };
        let gain = 3. / (count as f32 * self.chance).max(3.);
        let span = parent.len() - 1;
        let axis = (parent[span] - parent[0]).normalize_or(Vec3::X);
        let side = Vec3::Z.cross(axis).normalize_or(Vec3::Y);
        // Short hops scale the requested length down. Smaller forks inherit
        // the size of their parent instead of repeating the full reach.
        let distance = (parent[span] - parent[0]).length();
        let length = if root_level {
            self.fx.param("branch_length") * (distance / 1.65).min(1.)
        } else {
            distance * 0.44
        };
        for i in 0..count {
            let id = seed.wrapping_mul(47).wrapping_add(91 * i) & 0x0fff_ffff;
            if random(id) >= self.chance {
                continue;
            }
            let root = ((i as f32 + 0.23 + random(id + 1) * 0.53) * span as f32 / count as f32)
                .round()
                .clamp(1., span as f32 - 1.) as usize;
            let start = parent[root];
            let rejoin = root_level && root + span / 4 < span && random(id + 2) < 0.25;
            let sign = if random(id + 3) < 0.5 { -1. } else { 1. };
            let dir =
                (side * sign + axis * (0.18 + random(id + 4)) + Vec3::Z * noise.sample(id + 5))
                    .normalize_or(side);
            let mut fork = [start; 9];
            let reach = length * (0.43 + random(id + 6) * 0.68);
            fork[8] = if rejoin {
                parent[(root + span / 4 + (random(id + 7) * 12.) as usize).min(span)]
            } else {
                start + dir * reach
            };
            noise.subdivide(&mut fork, 4, self.jitter * reach, id);
            let child = Stroke {
                age: line.age - self.delay * root as f32 / span as f32,
                width: line.width * 0.76,
                color: line.color.lerp(self.color, 0.35) * (0.55 + random(id + 8) * 0.23) * gain,
            };
            self.stroke(mesh, &fork, child, !rejoin);
            if depth > 1 {
                self.forks(mesh, &fork, child, noise, id, depth - 1);
            }
        }
    }

    fn discharge(&self, mesh: &mut Mesh, a: Vec3, b: Vec3, age: f32, seed: u32) {
        let axis = (b - a).normalize_or(Vec3::X);
        let side = Vec3::Z.cross(axis).normalize_or(Vec3::Y);
        let depth = axis.cross(side);
        let spread = (b - a).length().clamp(0.9, 1.8) * (0.15 + 0.39 * self.jitter);
        let handedness = if random(seed) < 0.5 { 1. } else { -1. };
        let width = self.fx.param("arc_width");
        let updates = self.fx.duration * self.fx.param("refresh_hz");
        let strands = self.fx.param("strands");
        // Compensate only beyond the default coverage of four hops and
        // four strands, where additive overlaps would hide the blue forks.
        let load = self.fx.param("jumps") * strands * width;
        let gain = 16. / load.max(16.);
        for lane in 0..strands as u32 {
            let id = seed + 183 * lane;
            let rate = updates * (0.68 + random(id + 34) * 0.32);
            let noise = Noise::new(self.cycle, rate, id);
            let drift = Noise::new(self.cycle, rate * 0.19, id + 791);
            // Individual waypoints make crossing strokes, sweeping outer
            // leaders and a central return strike with three distinct bends.
            let (bends, hue, size) = match lane {
                0 => ([0.18, -0.36, 0.27], self.spark * 2.1 + Vec3::ONE, 0.024),
                1 => ([-0.66, -1.13, -0.29], self.color + self.spark * 0.62, 0.021),
                2 => ([0.34, 0.96, 0.83], self.color * 1.36, 0.018),
                3 => ([0.89, 0.13, -0.84], self.spark * 1.2, 0.016),
                _ => ([-0.83, 0.11, 0.59], self.color * 1.12, 0.016),
            };
            let mut path = [a; STEPS + 1];
            path[STEPS] = b;
            for (i, bend) in bends.into_iter().enumerate() {
                let key = 3 * i as u32;
                let u = (i + 1) as f32 * 0.25 + drift.sample(key) * 0.09;
                let lateral = handedness * bend + drift.sample(key + 1) * 0.39;
                path[STEPS / 4 * (i + 1)] =
                    a.lerp(b, u) + spread * (side * lateral + depth * drift.sample(key + 2));
            }
            noise.subdivide(&mut path, STEPS / 8, self.jitter * 0.60, 13);
            // Re-ignite only this channel at its own phase in the loop.
            let phase = self.cycle * (6. + (random(id + 29) * 6.).floor()) + random(id + 12);
            let restrike = (1. - (2. * phase.fract() - 1.).abs()).powi(4);
            let pulse = 0.72 + 0.33 * drift.sample(89) + 0.12 * noise.sample(231) + 0.95 * restrike;
            let line = Stroke {
                age: age - random(id + 53) * 0.1,
                width: width * size,
                color: hue * pulse * gain,
            };
            self.stroke(mesh, &path, line, false);
            for (i, p) in path.iter().enumerate().step_by(3) {
                let glow = self.power(line.age - self.delay * i as f32 / STEPS as f32);
                let radius = width.sqrt() * 0.23;
                mesh.sprite(
                    GLOW,
                    *p,
                    self.view.right * radius,
                    self.view.up * radius,
                    self.color * glow * pulse * gain * if lane == 0 { 0.22 } else { 0.12 },
                );
            }
            self.forks(
                mesh,
                &path,
                line,
                &noise,
                id + 810,
                self.fx.param("branch_depth") as u32,
            );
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
            let t = (age.rem_euclid(self.period) / self.period + random(id) * 0.12).min(1.);
            let angle = TAU * (i as f32 * 0.618034 + 0.13 * random(id + 1));
            let speed = 0.57 + 0.82 * random(id + 2);
            let velocity = vec3(angle.cos(), angle.sin() + 0.15, random(id) - 0.5) * speed;
            let pos = p + velocity * t - Vec3::Y * (t * t * 0.77);
            let color = self.spark * (1. - t).powi(3) * 4.;
            let motion = velocity - Vec3::Y * (1.54 * t);
            let across = motion.cross(self.view.eye - pos).normalize_or(right);
            mesh.sprite(GLOW, pos, across * 0.024, motion * (0.14 - 0.12 * t), color);
            if i % 4 == 0 {
                mesh.sprite(FLARE, pos, right * 0.071, up * 0.086, color);
            }
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let cycle = time / fx.duration;
    let storm = Storm {
        view,
        fx,
        cycle,
        period: fx.duration * 0.5,
        delay: fx.param("jump_delay"),
        hold: fx.param("discharge_time"),
        fade: fx.param("afterglow"),
        jitter: fx.param("jitter"),
        chance: fx.param("branch_chance"),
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
        let age = time + (jumps - i) as f32 * storm.delay + 0.18;
        let seed = 2048 * (i + 1);
        if i > 0 {
            storm.discharge(mesh, previous, p, age + storm.delay, seed);
        }
        storm.stone(mesh, p, spin, age, seed + 1024);
        previous = p;
    }
}
