use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::{PI, TAU};

pub const CONTROLS: &[Control] = &[Control::new("particles", "Particles", 0., 4096., 1.)];

// Top-left UV of each mask in the 2x2 atlas.
const SEAL: Vec2 = Vec2::ZERO;
const TRAIL: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const STAR: Vec2 = vec2(0.5, 0.5);

// Each pair of edges follows the orbit in world space. The UV runs the full
// length of the strip so one painted stroke spans all of its triangles.
fn orbit(mesh: &mut Mesh, center: Vec3, tilt: Quat, phase: f32, radius: f32, color: Vec3) -> Vec3 {
    let point = |u: f32| {
        let a = phase - (1. - u) * 1.58 * PI;
        center + tilt * vec3(radius * a.cos(), 0., radius * a.sin())
    };
    let edge = tilt * Vec3::Y * 0.20;
    let mut a = point(0.);
    const STEPS: u32 = 96;
    for step in 1..=STEPS {
        let u = step as f32 / STEPS as f32;
        let b = point(u);
        mesh.quad(
            [a + edge, b + edge, a - edge, b - edge],
            TRAIL,
            [(step - 1) as f32 / STEPS as f32, u],
            color,
        );
        a = b;
    }
    a
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let right = view.right;
    let up = view.up;
    let cycle = time / fx.duration;
    let phase = cycle * TAU;
    let ribbon = Vec3::from(fx.ribbon);
    let spark = Vec3::from(fx.spark);
    let turn = Quat::from_rotation_y(phase);
    mesh.sprite(
        SEAL,
        Vec3::ZERO,
        turn * Vec3::X * 1.43,
        turn * Vec3::Z * 1.43,
        ribbon * 0.68,
    );
    mesh.sprite(
        GLOW,
        Vec3::ZERO,
        Vec3::X * 3.8,
        Vec3::Z * 3.8,
        ribbon * 0.16,
    );

    let center = Vec3::Y * (0.98 + 0.08 * (phase * 2.).sin());
    for (tilt, angle, radius, color) in [
        (0.58, phase * 2. + 0.3, 1.06, ribbon),
        (-0.72, phase * 2. + PI, 0.92, spark),
    ] {
        let tip = orbit(
            mesh,
            center,
            Quat::from_rotation_z(tilt),
            angle,
            radius,
            color,
        );
        mesh.sprite(GLOW, tip, right * 0.31, up * 0.31, color * 2.);
        mesh.sprite(STAR, tip, right * 0.14, up * 0.23, color * 5.);
    }
    let pulse = 1. + 0.15 * (phase * 3.).cos();
    mesh.sprite(GLOW, center, right * 1.04, up * 1.04, spark * 0.53 * pulse);
    mesh.sprite(STAR, center, right * 0.46, up * 0.67, spark * 4. * pulse);

    // Stable per-particle offsets. Fade through zero at the loop boundary.
    for i in 0..fx.param("particles") as u32 {
        let n = i as f32;
        let age = (cycle + n * 0.618034).fract();
        let radius = 0.19 + 1.14 * (n * 0.414214).fract();
        let angle = age * 2.5 + 1.895 * n;
        let p = vec3(radius * angle.cos(), age * 2.08, radius * angle.sin());
        let light = if i % 3 == 0 { ribbon } else { spark };
        let color = light * (age * PI).sin().powi(2) * (1.3 + 0.7 * (n + age * 19.).cos());
        let size = 0.014 + 0.044 * (n * 0.73205).fract();
        mesh.sprite(GLOW, p, right * size, up * size, color);
        if i % 8 == 0 {
            mesh.sprite(STAR, p, right * 0.073, up * 0.107, color);
        }
    }
}
