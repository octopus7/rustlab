use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("speed", "Flight speed (m/s)", 2., 6., 0.1),
    Control::new("radius", "Core radius (m)", 0.22, 0.7, 0.01),
    Control::new("trail_length", "Trail length (m)", 0.5, 3.5, 0.05),
    Control::new("swirl", "Trail turns", 0., 3., 0.05),
    Control::new("sparks", "Embers", 0., 400., 1.),
    Control::new("blast_radius", "Blast radius (m)", 0.6, 1.7, 0.05),
];

const CORE: Vec2 = Vec2::ZERO;
const FLAME: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const WAVE: Vec2 = vec2(0.5, 0.5);
const DISTANCE: f32 = 3.5;

fn path(u: f32) -> Vec3 {
    vec3(
        -2.2 + DISTANCE * u,
        1.29 - 0.18 * u - 0.83 * u * u,
        0.86 * u - 0.43,
    )
}

// Stable variation for each spark, independent of emission count and seek order.
fn sample(index: u32) -> f32 {
    let bits = index
        .wrapping_mul(0x9e37_79b9)
        .rotate_left(11)
        .wrapping_mul(0x85eb_ca6b);
    (bits >> 8) as f32 / 16_777_216.
}

fn ember(mesh: &mut Mesh, view: &View, p: Vec3, velocity: Vec3, size: f32, light: Vec3) {
    let normal = (view.eye - p).normalize_or_zero();
    let width = normal.cross(velocity).normalize_or_zero() * size;
    let length = width.cross(normal) * (1. + velocity.length() * 1.76);
    mesh.sprite(GLOW, p, length, width, light);
}

// Twist textured mesh strips around the path of the projectile.
fn wake(mesh: &mut Mesh, fx: &Settings, u: f32, t: f32, radius: f32, gain: f32) {
    let extent = (fx.param("trail_length") / DISTANCE).min(u);
    let turns = fx.param("swirl") * TAU;
    let red = Vec3::from(fx.ribbon);
    let hot = Vec3::from(fx.spark);
    for i in 0..6 {
        let n = i as f32;
        // The centres spiral in depth. A constant span keeps every quad planar.
        let (sy, sz) = (n * 2.4 + t * 1.15).sin_cos();
        let span = if i == 0 {
            Vec3::Y * 1.55
        } else {
            vec3(0., sy, sz) * 0.85
        } * radius;
        let edge = |f: f32| {
            let lag = 1. - f;
            let twist = n * 2.4 + turns * lag - t * 5.;
            let (s, c) = twist.sin_cos();
            let ripple = (n * 5. + lag * 15. - t * 12.).sin();
            let off = if i == 0 {
                Vec3::Y * ripple * 0.15
            } else {
                vec3(0., c, s) * (0.62 + ripple * 0.27)
            };
            let center = path(u - extent * lag * (1. - 0.057 * n)) + off * radius;
            [center + span, center - span]
        };
        let mut a = edge(0.);
        const SEGMENTS: u32 = 56;
        for j in 1..=SEGMENTS {
            let f = j as f32 / SEGMENTS as f32;
            let b = edge(f);
            let light = red * 1.05 + hot * (f * f * if i == 0 { 0.62 } else { 0.085 });
            mesh.quad(
                [a[0], b[0], a[1], b[1]],
                FLAME,
                [f - 1. / SEGMENTS as f32, f],
                light * gain,
            );
            a = b;
        }
    }
}

fn blast(mesh: &mut Mesh, fx: &Settings, view: &View, age: f32) {
    let center = path(1.);
    let hot = Vec3::from(fx.spark);
    let red = Vec3::from(fx.ribbon);
    let radius = fx.param("blast_radius");
    let fade = (1. - age).powi(2);
    let spread = 1. - (1. - age).powi(4);
    let ring = radius * spread * 1.15;
    let foot = center.with_y(0.);
    mesh.sprite(WAVE, foot, Vec3::X * ring, Vec3::Z * ring, hot * fade * 2.);
    mesh.sprite(
        GLOW,
        foot,
        Vec3::X * radius * 3.,
        Vec3::Z * radius * 3.,
        red * fade * 0.4,
    );
    let glare = radius * (0.5 + spread);
    mesh.sprite(
        GLOW,
        center,
        view.right * glare,
        view.up * glare,
        hot * fade * 2.,
    );
    for i in 0..17 {
        let n = i as f32;
        let a = n * 2.4;
        let lift = sample(i + 59);
        let dir = vec3(a.cos(), 0., a.sin()) * (1. - lift * 0.87) + Vec3::Y * lift * 1.3;
        let out = dir * radius * spread * (0.68 + 0.38 * sample(i + 30));
        let pos = center + out * 0.66;
        let flank = (view.eye - pos).cross(dir).normalize_or_zero();
        let flame = (red + hot * 0.14) * fade;
        let width = radius * (0.09 + 0.28 * sample(i + 74));
        mesh.sprite(FLAME, pos, -out * 0.8, flank * width, flame * 1.6);
        let size = radius * (0.06 + spread * 0.37) * (1. - age) * (0.46 + lift);
        mesh.sprite(CORE, pos, view.right * size, view.up * size, flame);
    }
    for i in 0..fx.param("sparks") as u32 {
        let n = i as f32;
        let a = n * 2.4;
        let speed = radius * (0.85 + 0.9 * sample(i + 91));
        let launch = vec3(a.cos(), 1.87 * sample(i + 4), a.sin()) * speed;
        let gravity = Vec3::Y * 2.7;
        let p = center + launch * age - gravity * age * age;
        if p.y > 0. {
            ember(
                mesh,
                view,
                p,
                launch - gravity * 2. * age,
                0.008 + 0.017 * sample(i + 24),
                hot * fade * 3.,
            );
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    // Open in mid-flight. Let the next charge overlap the cooling impact.
    let travel = (DISTANCE / fx.param("speed")).min(fx.duration * 0.74);
    let elapsed = (time + travel * 0.82).rem_euclid(fx.duration);
    let after = (elapsed - travel) / (fx.duration - travel);
    if after >= 0. {
        blast(mesh, fx, view, after);
    }
    let (t, gain) = if after < 0.22 {
        (elapsed, 1. - after.max(0.) / 0.22)
    } else if after >= 0.42 {
        (elapsed - fx.duration, (after - 0.42) / 0.58)
    } else {
        return;
    };
    let u = (t / travel).clamp(0., 1.);
    let center = path(u);
    let r = fx.param("radius") * gain.sqrt() * (1. + 0.055 * (t * 18.).sin());
    let red = Vec3::from(fx.ribbon);
    let hot = Vec3::from(fx.spark);
    if u > 0. {
        wake(mesh, fx, u, t, r, gain * (u * 10.).min(1.));
    }
    let floor = center.with_y(0.);
    mesh.sprite(
        GLOW,
        floor,
        Vec3::X * r * 5.,
        Vec3::Z * r * 4.,
        red * gain * 0.2,
    );
    mesh.sprite(
        GLOW,
        center,
        view.right * r * 4.,
        view.up * r * 4.,
        red * gain * 0.65,
    );
    for (turn, scale, light) in [
        (-3.6, 1.68, red),
        (2.7, 1.21, hot * 0.66),
        (-5.4, 0.76, hot * vec3(1.5, 2.1, 6.)),
    ] {
        let (s, c) = (turn * t).sin_cos();
        let x = view.right * c + view.up * s;
        let y = view.up * c - view.right * s;
        mesh.sprite(CORE, center, x * r * scale, y * r * scale, light * gain);
    }
    for i in 0..fx.param("sparks") as u32 {
        let n = i as f32;
        let age = (t * 1.32 + sample(i + 110)).rem_euclid(1.);
        let tail = (t - age * 0.75).max(0.) / travel;
        let a = n * 2.4;
        let v = vec3(-0.55 + sample(i + 22), a.sin(), a.cos());
        let p = path(tail.min(1.)) + v * r * (0.54 + age * 1.5) + Vec3::Y * (age * 0.06);
        let color = hot.lerp(red, age) * (1. - age) * 3.2 * gain;
        let velocity = v * 0.54 - vec3(1., -0.25, 0.22) * (u * 7.).min(1.);
        ember(
            mesh,
            view,
            p,
            velocity,
            0.007 + 0.019 * sample(i + 42),
            color,
        );
    }
}
