use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::{PI, TAU};

pub const CONTROLS: &[Control] = &[
    Control::new("leaves", "Leaves", 0., 96., 1.),
    Control::new("leaf_size", "Leaf size (m)", 0.15, 0.8, 0.05),
    Control::new("size_variation", "Size spread (%)", 0., 80., 5.),
    Control::new("gold_share", "Gold leaves (%)", 0., 100., 5.),
    Control::new("rise_speed", "Rise speed (m/s)", 0.4, 2., 0.4),
    Control::new("spin", "Spin (deg/s)", -180., 180., 5.),
    Control::new("wind", "Wind strength", 0., 2., 0.05),
    Control::new("flutter", "Flutter", 0., 2., 0.05),
    Control::new("pollen", "Pollen motes", 0., 500., 5.),
    Control::new("seal_radius", "Seal radius (m)", 0.7, 1.85, 0.05),
];

const TREE: Vec2 = Vec2::ZERO;
const BLADE: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const VEINS: Vec2 = vec2(0.5, 0.5);

// Stable per-leaf offsets keep the existing paths intact when adding leaves.
fn sample(id: u32, salt: u32) -> f32 {
    let mut x = id
        .wrapping_add(1)
        .wrapping_mul(0x9e37_79b9)
        .wrapping_add(salt);
    x = (x ^ (x >> 16)).wrapping_mul(0x7feb_352d);
    x = (x ^ (x >> 15)).wrapping_mul(0x846c_a68b);
    (x >> 8) as f32 / 16777216.
}

struct Leaf {
    center: Vec3,
    pose: Quat,
    size: f32,
    curl: f32,
    blade: Vec3,
    veins: Vec3,
}

impl Leaf {
    fn draw(&self, mesh: &mut Mesh) {
        // Fold the two halves along the glowing midrib. Curl trails the stem
        // toward the tip, so the silhouette changes even in an edge-on view.
        let section = |u: f32| {
            let lift = (0.115 + self.curl * 0.048) * (PI * u).sin();
            let spine = vec3(u - 0.5, 0., lift + self.curl * 0.13 * u * u);
            [-1., 0., 1.].map(|v: f32| {
                let fold = -0.076 * v.abs() + self.curl * 0.145 * v * (u - 0.25);
                self.center + self.pose * (spine + vec3(0., v * 0.305, fold)) * self.size
            })
        };
        let mut a = section(0.);
        const STEPS: u32 = 10;
        for j in 1..=STEPS {
            let u = j as f32 / STEPS as f32;
            let b = section(u);
            for side in 0..2 {
                let p = [a[side], b[side], a[side + 1], b[side + 1]];
                let v = side as f32 * 0.25;
                let x = (j - 1) as f32 / STEPS as f32 * 0.5;
                let tex = [
                    vec2(x, v),
                    vec2(u * 0.5, v),
                    vec2(x, v + 0.25),
                    vec2(u * 0.5, v + 0.25),
                ];
                for (tile, color) in [(BLADE, self.blade), (VEINS, self.veins)] {
                    for indices in [[0, 1, 2], [2, 1, 3]] {
                        mesh.triangle(indices.map(|i| p[i]), indices.map(|i| tile + tex[i]), color);
                    }
                }
            }
            a = b;
        }
    }
}

fn fade(age: f32) -> f32 {
    let t = (age.min(1. - age) * 5.).clamp(0., 1.);
    t * t * (3. - 2. * t)
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let jade = Vec3::from(fx.ribbon);
    let gold = Vec3::from(fx.spark);
    let cycle = TAU * time / fx.duration;
    let radius = fx.param("seal_radius");
    let breeze = fx.param("wind");
    let flutter = fx.param("flutter");
    let spread = fx.param("size_variation") * 0.01;
    let size = fx.param("leaf_size");
    let count = fx.param("leaves") as u32;
    // Compensate for overlapping additive surfaces in dense, large-leaf presets.
    let exposure = (7.5 / (count as f32 * size * size).max(7.5)).sqrt();
    let share = fx.param("gold_share") * 0.01;
    let spin = fx.param("spin").to_radians();
    let lifetime = 2.4 / fx.param("rise_speed");
    let right = view.right;
    let up = view.up;

    let x = Vec3::X * radius;
    let z = -Vec3::Z * radius;
    let pulse = 0.5 + 0.5 * (3. * cycle).cos();
    mesh.sprite(TREE, Vec3::ZERO, x, z, jade * (0.35 + 0.18 * pulse));
    mesh.sprite(
        GLOW,
        Vec3::ZERO,
        x * 2.6,
        z * 2.6,
        jade * 0.17 + gold * (0.06 * pulse),
    );
    for i in 0..8 {
        let a = i as f32 * TAU / 8.;
        let p = (x * a.cos() + z * a.sin()) * 0.89;
        mesh.sprite(GLOW, p, right * 0.17, up * 0.17, gold * (0.8 + pulse));
    }

    // The vortex opens as it rises. A travelling crosswind bends its axis and
    // gusts drift the tips independently of each leaf's spin.
    let flow = |age: f32, angle: f32, distance: f32| {
        let gust = cycle - 4. * age;
        let a = angle + age * 5.6 + breeze * 0.34 * (angle + gust).sin();
        let r = radius * distance * (0.46 + age * 0.58);
        vec3(
            r * a.cos() + breeze * age * (0.32 + 0.53 * gust.sin()),
            age * 2.4 + 0.07 + 0.07 * (gust + angle).sin(),
            r * a.sin() + breeze * age * 0.35 * gust.cos(),
        )
    };

    for i in 0..count {
        let age = (time / lifetime + i as f32 * 0.618034 + 0.18).fract();
        let angle = TAU * sample(i, 1);
        let distance = 0.28 + 0.65 * sample(i, 2);
        let center = flow(age, angle, distance);
        let wave = angle + age * (14. + 16. * sample(i, 3));
        let turn = spin * age * lifetime * (0.45 + sample(i, 4));
        let pose = Quat::from_rotation_y(angle + turn)
            * Quat::from_rotation_z(4. * sample(i, 5) - 2. + flutter * 0.42 * wave.sin())
            * Quat::from_rotation_x(angle - turn * 0.63 + flutter * 0.54 * wave.cos());
        let amber = sample(i, 6) < share;
        let tint = if amber {
            gold
        } else {
            jade + gold * (0.13 * sample(i, 11).powi(2))
        };
        let brightness = exposure * fade(age) * (0.85 + 0.15 * (cycle * 5. + angle).cos());
        let length = size * (1. + spread * (2. * sample(i, 7) - 1.));
        Leaf {
            center,
            pose,
            size: length,
            curl: flutter * (wave - 1.1).sin(),
            blade: tint * brightness,
            veins: gold * brightness * (if amber { 1.1 } else { 0.62 }),
        }
        .draw(mesh);
        mesh.sprite(
            GLOW,
            center,
            right * length,
            up * length,
            tint * (0.125 * brightness),
        );
        // Taper a faint line of light behind the leaves riding the strongest gusts.
        if amber || sample(i, 12) < 0.22 {
            let mut prev = center;
            for j in 1..=14 {
                let u = j as f32 / 14.;
                let t = age - u * 0.16;
                if t <= 0. {
                    break;
                }
                let p = flow(t, angle, distance);
                let edge = (p - prev).cross(view.eye - p).normalize_or_zero() * (0.035 + 0.025 * u);
                mesh.quad(
                    [prev - edge, p - edge, prev + edge, p + edge],
                    GLOW,
                    [0.49, 0.51],
                    tint * (0.16 * brightness * (1. - u).powi(2)),
                );
                prev = p;
            }
        }
    }

    for i in 0..fx.param("pollen") as u32 {
        let age = (time / lifetime + i as f32 * 0.754878).fract();
        let angle = sample(i, 8) * TAU;
        let p = flow(age, angle, 0.13 + 0.92 * sample(i, 9));
        let blink = (cycle * 3. + age * 9. + angle).cos().max(0.).powi(4);
        let light = gold * fade(age) * (0.34 + 3.6 * blink);
        let s = 0.023 + 0.048 * sample(i, 10);
        mesh.sprite(GLOW, p, right * s, up * s, light);
    }
}
