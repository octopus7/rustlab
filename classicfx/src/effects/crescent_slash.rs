use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::PI;

pub const CONTROLS: &[Control] = &[
    Control::new("arc", "Sweep (deg)", 45., 210., 1.),
    Control::new("radius", "Radius (m)", 0.95, 2.4, 0.05),
    Control::new("tilt", "Tilt (deg)", -65., 65., 1.),
    Control::new("width", "Blade width (m)", 0.15, 1.05, 0.01),
    Control::new("echoes", "Afterimages", 0., 5., 1.),
    Control::new("sparks", "Sparks", 0., 320., 1.),
    Control::new("speed", "Spark speed (m/s)", 0.5, 5., 0.1),
];

const BRUSH: Vec2 = Vec2::ZERO;
const EDGE: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const GLINT: Vec2 = vec2(0.5, 0.5);

fn ease(t: f32) -> f32 {
    let t = t.clamp(0., 1.);
    t * t * (3. - 2. * t)
}

fn tip(t: f32) -> f32 {
    1. - (1. - t / 0.43).max(0.).powf(1.6)
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let radius = fx.param("radius");
    let arc = fx.param("arc").to_radians();
    let width = fx.param("width");
    let ribbon = Vec3::from(fx.ribbon);
    let spark = Vec3::from(fx.spark);
    let period = fx.duration * 0.5;

    // Two alternating swings per loop. Delayed strips follow the same blade path.
    for (direction, offset) in [(1., 0.), (-1., 1.)] {
        let age = (time / period + 0.34 + offset).rem_euclid(2.);
        if age >= 1.34 {
            continue;
        }
        let tilt = direction * fx.param("tilt").to_radians();
        let plane = Quat::from_rotation_z(tilt) * Quat::from_rotation_x(0.43);
        let normal = plane * Vec3::Y;
        let pivot = Vec3::Y - plane * Vec3::Z * (radius * 0.55);
        let radial = |u: f32, t: f32| {
            let angle = direction * arc * (u - 0.5 + 0.13 * (t - 0.34));
            plane * vec3(angle.sin(), 0., angle.cos())
        };

        for i in 0..=fx.param("echoes") as u32 {
            let echo = i as f32;
            let t = age - echo * 0.054;
            if t <= 0. {
                continue;
            }
            let start = ease((t - 0.64) / 0.7);
            let end = tip(t);
            let light = ease(t / 0.10) * ease((1.34 - age) / 0.57);
            let span = ((end - start) * 2.).clamp(0., 1.);
            let section = |u: f32| {
                let r = radial(start + (end - start) * u, t);
                let taper = (u * PI).sin().max(0.).powf(0.77) * span;
                let rim = pivot + r * (radius - echo * 0.07) + normal * (0.124 * echo * taper);
                // Keep a few texels of coverage near the tip. The mask finishes the taper.
                let band = (r - normal * 0.12) * (width * taper.max(0.18));
                [rim + 0.2 * band, rim - 0.8 * band]
            };

            let mut a = section(0.);
            const SEGMENTS: u32 = 96;
            for k in 1..=SEGMENTS {
                let u = k as f32 / SEGMENTS as f32;
                let b = section(u);
                let corners = [a[0], b[0], a[1], b[1]];
                let uv = [(k - 1) as f32 / SEGMENTS as f32, u];
                let color =
                    ribbon * vec3(0.31 + 1.35 * u, 1., 1. - 0.43 * u) + spark * (u.powi(3) * 1.26);
                if i == 0 {
                    mesh.quad(corners, BRUSH, uv, color * light);
                    mesh.quad(corners, EDGE, uv, (color + Vec3::splat(1.15)) * light);
                    if k % 4 == 0 {
                        mesh.sprite(
                            GLOW,
                            b[0].lerp(b[1], 0.25),
                            view.right * 0.46,
                            view.up * 0.46,
                            color * (light * 0.16 * (u * PI).sin().max(0.)),
                        );
                    }
                } else {
                    mesh.quad(corners, EDGE, uv, color * (light * 0.45 / echo));
                }
                a = b;
            }
        }

        let head = pivot + radius * radial(tip(age), age);
        let flare = spark * (ease(age / 0.14) * ease((0.69 - age) / 0.38));
        mesh.sprite(GLOW, head, view.right * 0.59, view.up * 0.59, flare);
        mesh.sprite(GLINT, head, view.right * 0.48, view.up * 0.38, flare * 5.);

        // Each spark leaves the edge at its own birth time and then moves freely.
        let speed = fx.param("speed");
        for i in 0..fx.param("sparks") as u32 {
            let n = i as f32 + 1.;
            let birth = 0.43 * (n * 0.618034).fract();
            let life = (0.24 + (n * 0.414214).fract() * 0.52).min(period * 0.90);
            let t = (age - birth) * period;
            if !(0.0..life).contains(&t) {
                continue;
            }
            let r = radial(tip(birth), birth);
            let v = (normal.cross(r) * (0.32 * direction)
                + r * (n * 12.39).sin()
                + normal * (n * 5.24).cos())
                * speed
                * (0.15 + 0.72 * (n * 0.32472).fract());
            let p = pivot + r * radius + (v - Vec3::Y * (1.15 * t)) * t;
            let color = if i % 3 == 0 { ribbon } else { spark };
            let color = color * (3.2 * ease(1. - t / life));
            let axis = v - Vec3::Y * (2.3 * t);
            let side = axis.cross(view.eye - p).normalize_or_zero();
            let size = (n * 0.7548777).fract().powi(2);
            mesh.sprite(
                GLOW,
                p,
                axis * (0.022 + 0.061 * size),
                side * (0.019 + 0.012 * size),
                color,
            );
            if i % 9 == 0 {
                mesh.sprite(GLINT, p, view.right * 0.072, view.up * 0.117, color);
            }
        }
    }
}
