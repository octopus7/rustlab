use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Vec2, Vec3, vec2, vec3};
use std::f32::consts::{PI, TAU};

pub const CONTROLS: &[Control] = &[
    Control::new("rays", "Light rays", 0., 24., 1.),
    Control::new("particles", "Healing motes", 0., 400., 1.),
    Control::new("rise_speed", "Rise speed (m/s)", 0.4, 2.4, 0.4),
    Control::new("spin", "Spin (deg/s)", -60., 60., 15.),
    Control::new("pulse_rate", "Pulse rate (Hz)", 0.5, 3., 0.5),
    Control::new("flower_size", "Flower scale", 0.4, 1.5, 0.05),
    Control::new("seal_radius", "Seal radius (m)", 0.7, 1.65, 0.05),
    Control::new("ray_height", "Ray height (m)", 1., 3., 0.1),
];

const SEAL: Vec2 = Vec2::ZERO;
const PETAL: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
// A vertical shaft and a healing cross share the bottom-right tile.
const LIGHT: Vec2 = vec2(0.5, 0.5);

fn radial(angle: f32) -> Vec3 {
    vec3(angle.cos(), 0., angle.sin())
}

fn lotus(mesh: &mut Mesh, root: Vec3, scale: f32, angle: f32, phase: f32, leaf: Vec3, gold: Vec3) {
    // Each whorl opens slightly after the previous one. The outer petals spread
    // into a shallow cup while the inner petals curl up around the stamens.
    for (i, (length, height, width, tint)) in [
        (1.06, 0.29, 0.36, leaf * 0.71),
        (0.78, 0.60, 0.29, leaf * 0.89 + gold * 0.04),
        (0.48, 0.76, 0.18, gold * 0.54 + leaf * 0.14),
    ]
    .into_iter()
    .enumerate()
    {
        let open = (phase - i as f32 * 0.65).cos();
        let spread = length * (1. + 0.07 * open);
        let lift = height - 0.055 * open;
        for petal in 0..8 {
            let a = angle + (petal as f32 + i as f32 * 0.5) * TAU / 8.;
            let dir = radial(a);
            let side = dir.cross(Vec3::Y) * (width * scale);
            let edge = |u: f32| {
                let offset = spread * (u + 0.20 * (u * PI).sin());
                let rise = lift * u * u + 0.06 * (u * PI).sin();
                root + (dir * offset + Vec3::Y * rise) * scale
            };
            const STEPS: u32 = 16;
            let mut p = root;
            for j in 1..=STEPS {
                let u = j as f32 / STEPS as f32;
                let q = edge(u);
                mesh.quad(
                    [p - side, q - side, p + side, q + side],
                    PETAL,
                    [(j - 1) as f32 / STEPS as f32, u],
                    tint * (0.26 + 0.95 * u * u),
                );
                p = q;
            }
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let jade = Vec3::from(fx.ribbon);
    let gold = Vec3::from(fx.spark);
    let cycle = TAU * time / fx.duration;
    let phase = time * TAU * fx.param("pulse_rate");
    let pulse = 0.5 + 0.5 * phase.cos();
    let spin = time * fx.param("spin").to_radians();
    let radius = fx.param("seal_radius");
    let scale = fx.param("flower_size");
    let right = view.right;
    let up = view.up;

    let x = radial(spin) * radius;
    let z = x.cross(Vec3::Y);
    mesh.sprite(SEAL, Vec3::ZERO, x, z, jade * (0.42 + 0.21 * pulse));
    mesh.sprite(GLOW, Vec3::ZERO, x * 2.5, z * 2.5, jade * 0.32);
    for i in 0..8 {
        let p = radial(spin + i as f32 * TAU / 8.) * (radius * 0.895);
        mesh.sprite(GLOW, p, right * 0.17, up * 0.17, gold * (1. + pulse));
    }

    // Anchor shafts to the ground, turning only their width towards the camera.
    let rays = fx.param("rays") as u32;
    let ray_height = fx.param("ray_height");
    for i in 0..rays {
        let n = i as f32;
        let oscillation = (cycle * 2. + n * 2.4).sin();
        let p = radial(TAU * n / rays as f32 + oscillation * 0.055)
            * radius
            * (0.65 + 0.21 * (n * 3.81).sin());
        let y = Vec3::Y * ray_height * (0.82 + 0.18 * oscillation);
        let edge = right * (0.13 + 0.046 * (n * 1.3).sin());
        let color = if i % 4 == 1 { gold * 0.65 } else { jade };
        mesh.quad(
            [p + y - edge, p + y + edge, p - edge, p + edge],
            LIGHT,
            [0.004, 0.496],
            color * (0.26 + 0.11 * (phase - n).cos()),
        );
    }

    let root = Vec3::Y * (0.56 + 0.06 * (2. * cycle).sin());
    lotus(mesh, root, scale, -spin, phase, jade, gold);
    let heart = root + Vec3::Y * ((0.84 + 0.06 * pulse) * scale);
    let glow = gold * (0.68 + 0.59 * pulse);
    mesh.sprite(GLOW, heart, right * 0.64 * scale, up * 0.64 * scale, glow);
    mesh.sprite(
        GLOW,
        heart,
        right * 0.16 * scale,
        up * 0.16 * scale,
        glow * 4.,
    );
    mesh.sprite(
        GLOW,
        heart,
        right * 0.042 * scale,
        up * scale.min(1.),
        glow * 1.9,
    );
    mesh.sprite(
        GLOW,
        heart,
        right * 0.75 * scale,
        up * 0.038 * scale,
        glow * 1.9,
    );

    // Each particle ascends independently, fading at both ends of its path.
    let travel = time * fx.param("rise_speed") / 2.4;
    for i in 0..fx.param("particles") as u32 {
        let n = i as f32;
        let age = (n * 0.618034 + travel).fract();
        let dir = radial(n * 1.337977 + age * 0.72);
        let r = radius * (0.28 + 0.83 * (n * 0.414214).fract().sqrt());
        let p = dir * r + Vec3::Y * (0.05 + age * 2.4);
        let tint = if i % 3 == 1 { jade } else { gold };
        let light = tint * (age * PI).sin().powi(2) * (1.4 + 0.49 * (age * 20. + n).cos());
        let size = 0.026 + 0.053 * (n * 0.73205).fract();
        mesh.sprite(GLOW, p, right * size, up * size, light);
        if i % 10 == 0 {
            let radius = 0.031 + 0.76 * size;
            let x = right * radius;
            let y = up * radius;
            mesh.quad(
                [p - x + y, p + x + y, p - x - y, p + x - y],
                LIGHT,
                [0.504, 0.996],
                light,
            );
        } else if i % 4 == 1 {
            mesh.sprite(GLOW, p, right * size * 0.35, up * size * 3.4, light * 0.54);
        }
    }
}
