use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, Trail, View},
};
use glam::{Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::PI;

pub const CONTROLS: &[Control] = &[
    Control::new("arc", "Sweep (deg)", 45., 210., 1.),
    Control::new("radius", "Radius (m)", 0.95, 2.4, 0.05),
    Control::new("tilt", "Tilt (deg)", -65., 65., 1.),
    Control::new("width", "Blade width (m)", 0.15, 1.05, 0.01),
    Control::new("swing", "Cut time (s)", 0.03, 0.09, 0.01),
    Control::new("interval", "Hit interval (s)", 0.16, 0.32, 0.01),
    Control::new("fade", "Fade time (s)", 0.01, 0.07, 0.01),
    Control::new("scroll", "UV speed (/s)", 0., 12., 0.1),
    Control::new("tail", "Tail length (UV)", 0.25, 1.9, 0.05),
    Control::new("sparks", "Sparks", 0., 320., 1.),
    Control::new("speed", "Spark speed (m/s)", 0.5, 14., 0.1),
];

const BRUSH: Vec2 = Vec2::ZERO;
const EDGE: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const GLINT: Vec2 = vec2(0.5, 0.5);

struct Sector {
    plane: Quat,
    pivot: Vec3,
    sweep: f32,
    radius: f32,
    width: f32,
}

impl Sector {
    fn radial(&self, u: f32) -> Vec3 {
        let angle = self.sweep * (u - 0.5);
        self.plane * vec3(angle.sin(), 0., angle.cos())
    }

    // The fan stays fixed during a cut. Both masks share the same arc and UVs.
    fn strip(&self, mesh: &mut Mesh, trail: Trail, body: Vec3, edge: Vec3) {
        let section = |u: f32| {
            let r = self.radial(u);
            let rim = self.pivot + r * self.radius;
            let taper = (u * PI).sin().max(0.).powf(0.77);
            let band = (r - self.plane * Vec3::Y * 0.12) * (self.width * taper);
            [rim + 0.187 * band, rim - 0.813 * band]
        };
        // More sections at the tapered tips avoid sawtooth distortion in the fine lines.
        const SEGMENTS: u32 = 160;
        let mut previous = 0.;
        let mut a = section(previous);
        for k in 1..=SEGMENTS {
            let u = 0.5 - 0.5 * (PI * k as f32 / SEGMENTS as f32).cos();
            let b = section(u);
            let corners = [a[0], b[0], a[1], b[1]];
            let uv = [previous, u];
            mesh.uv_trail(corners, BRUSH, uv, body, trail);
            mesh.uv_trail(corners, EDGE, uv, edge, trail);
            previous = u;
            a = b;
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let radius = fx.param("radius");
    let swing = fx.param("swing");
    let fade = fx.param("fade");
    let ribbon = Vec3::from(fx.ribbon);
    let spark = Vec3::from(fx.spark);

    // Start on the first contact so that frame zero is a useful thumbnail.
    for (direction, delay) in [(1., 0.), (-1., fx.param("interval"))] {
        let age = (time + swing - delay).rem_euclid(fx.duration);
        if age >= swing + 0.10 {
            continue;
        }
        let tilt = direction * fx.param("tilt").to_radians();
        let plane = Quat::from_rotation_z(tilt) * Quat::from_rotation_x(0.43);
        let sector = Sector {
            plane,
            pivot: Vec3::Y - plane * Vec3::Z * (radius * 0.55),
            sweep: direction * fx.param("arc").to_radians(),
            radius,
            width: fx.param("width"),
        };
        let ink = if direction > 0. {
            ribbon
        } else {
            ribbon * 0.53 + spark * 0.96
        };
        if age < swing + fade {
            let head = (age / swing).min(1.);
            let after = ((age - swing) / fade).max(0.);
            let trail = Trail {
                scroll: age * fx.param("scroll"),
                head,
                tail: head - fx.param("tail") * (1. - 0.68 * after),
                feather: 0.085,
            };
            let impact = (1. - (age - swing).abs() / 0.024).max(0.);
            let light = (age / 0.009).min(1.) * (1. - after).powi(2);
            let gain = light * (1. + 0.66 * impact);
            sector.strip(
                mesh,
                trail,
                ink * gain,
                (ink * 0.55 + Vec3::splat(1.45)) * gain,
            );
            let point = sector.pivot + sector.radial(head) * radius;
            let flare = spark * light * (0.25 + impact);
            mesh.sprite(GLOW, point, view.right * 0.55, view.up * 0.55, flare);
            mesh.sprite(GLINT, point, view.right * 0.46, view.up * 0.33, flare * 4.);
        }

        // A spark leaves its original point on the edge and follows a ballistic arc.
        let speed = fx.param("speed");
        let normal = plane * Vec3::Y;
        for i in 0..fx.param("sparks") as u32 {
            let n = i as f32 + 1.;
            let u = (n * 0.618034).fract();
            let life = 0.047 + 0.053 * (n * 0.414214).fract();
            let t = age - u * swing;
            if !(0.0..life).contains(&t) {
                continue;
            }
            let r = sector.radial(u);
            let velocity = (normal.cross(r) * (0.32 * direction)
                + r * (n * 12.39).sin()
                + normal * (n * 5.24).cos())
                * speed
                * (0.29 + 0.88 * (n * 0.32472).fract());
            let p = sector.pivot + r * radius + (velocity - Vec3::Y * (4.905 * t)) * t;
            let color = if i % 3 == 0 { ribbon } else { spark };
            let color = color * (4.4 * (1. - t / life).powi(2));
            let axis = velocity - Vec3::Y * (9.81 * t);
            let side = axis.cross(view.eye - p).normalize_or_zero();
            let size = (n * 0.7548777).fract().powi(2);
            mesh.sprite(
                GLOW,
                p,
                axis * (0.009 + 0.021 * size),
                side * (0.018 + 0.014 * size),
                color,
            );
            if i % 9 == 0 {
                mesh.sprite(GLINT, p, view.right * 0.072, view.up * 0.117, color);
            }
        }
    }
}
