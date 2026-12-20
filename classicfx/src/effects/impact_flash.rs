use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("sparks", "Sparks", 0., 240., 4.),
    Control::new("spread_angle", "Spread (deg)", 15., 180., 5.),
    Control::new("launch_speed", "Launch speed (m/s)", 3., 16., 0.5),
];

const CROSS: Vec2 = Vec2::ZERO;
const STREAK: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const RING: Vec2 = vec2(0.5, 0.5);
const ORIGIN: Vec3 = vec3(0., 1.25, 0.);
const AXIS: Vec3 = vec3(0.8, 0.48, 0.36);
const GRAVITY: Vec3 = vec3(0., -9.81, 0.);

fn spark_seed(id: u32) -> u32 {
    78_737 + 11 * id
}

fn sample(seed: u32) -> f32 {
    let x = seed.wrapping_mul(0x9e37_79b9);
    let x = (x ^ (x >> 16)).wrapping_mul(0x85eb_ca6b);
    ((x ^ (x >> 13)) >> 8) as f32 / 16_777_216.
}

fn ease(start: f32, end: f32, t: f32) -> f32 {
    let u = ((t - start) / (end - start)).clamp(0., 1.);
    u * u * (3. - 2. * u)
}

// A shared frame in the collision plane keeps the shock wave perpendicular
// to the spray, independent of camera orbit.
fn radial(angle: f32) -> Vec3 {
    let (s, c) = angle.sin_cos();
    let right = Vec3::Y.cross(AXIS).normalize();
    right * c + AXIS.cross(right) * s
}

fn flash(mesh: &mut Mesh, view: &View, t: f32, gold: Vec3) {
    let power = ease(0., 0.018, t) * ease(0.09, 0.018, t);
    let (s, c) = (-0.17_f32).sin_cos();
    let x = view.right * c + view.up * s;
    let y = view.up * c - view.right * s;
    let extent = 0.35 + 0.76 * power.sqrt() + 2.5 * t;
    mesh.sprite(GLOW, ORIGIN, x * 1.55, y * 1.21, gold * power * 0.26);
    mesh.sprite(
        CROSS,
        ORIGIN,
        x * extent * 1.34,
        y * extent * 0.73,
        gold * power * 1.86,
    );
    mesh.sprite(
        CROSS,
        ORIGIN,
        x * extent,
        y * extent * 0.56,
        vec3(6., 7.5, 10.) * power,
    );
}

fn wave(mesh: &mut Mesh, view: &View, t: f32, gold: Vec3) {
    let radius = 0.07 + 0.76 * (1. - (1. - t / 0.16).powi(2));
    let light = gold * ease(0., 0.014, t) * ease(0.16, 0.04, t);
    let x = radial(4. * t);
    let y = AXIS.cross(x);
    // The leading edge of the etched mask lies at 76% of the tile radius.
    mesh.sprite(
        RING,
        ORIGIN,
        x * (radius / 0.76),
        y * (radius / 0.76),
        light,
    );

    // Wrap a camera-facing bead of light around the rim. Even at grazing
    // angles the wave retains a fine line when the flat mask foreshortens.
    let edge = |a: f32| {
        let r = radial(a);
        let p = ORIGIN + r * radius;
        let side = AXIS.cross(r).cross(view.eye - p).normalize_or(r) * 0.016;
        [p + side, p - side]
    };
    let mut prev = edge(0.);
    for i in 1..=80 {
        let a = TAU * i as f32 / 80.;
        let next = edge(a);
        let gleam = (a - 8. * t).sin().powi(16);
        mesh.quad(
            [prev[0], next[0], prev[1], next[1]],
            GLOW,
            [0.48, 0.52],
            light * (0.31 + 0.97 * gleam),
        );
        prev = next;
    }
}

// Sample solid angle uniformly. Both random coordinates depend only on the
// spark ID, so adding particles preserves every existing trajectory.
fn launch(seed: u32, cos_half_angle: f32, speed: f32) -> (Vec3, f32) {
    let cosine = 1. - (1. - cos_half_angle) * sample(seed);
    let sine = (1. - cosine * cosine).sqrt();
    let dir = AXIS * cosine + radial(TAU * sample(seed + 1)) * sine;
    let life = 0.12 + 0.26 * sample(seed + 2).powi(2);
    // Fast splinters burn away sooner than slow, lingering embers.
    let scale = (0.134 + 0.065 * sample(seed + 3)) / life;
    (dir * speed * scale, life)
}

// Project the velocity into the local view plane. At zero projected speed
// draw a small ember, retaining a nonzero width even for a head-on shot.
fn streak_axes(view: &View, p: Vec3, motion: Vec3, exposure: f32, size: f32) -> (Vec3, Vec3) {
    let eye = (view.eye - p).normalize_or(Vec3::Z);
    let across = eye.cross(motion);
    let span = (across.length() * exposure).max(size * 1.3);
    let up = across.normalize_or(view.up);
    (up.cross(eye) * span, up * size)
}

fn sparks(mesh: &mut Mesh, fx: &Settings, view: &View, t: f32) {
    let count = fx.param("sparks");
    let half_angle = fx.param("spread_angle").to_radians() * 0.5;
    let speed = fx.param("launch_speed");
    let gold = Vec3::from(fx.spark);
    let orange = vec3(1.72, 0.165, 0.002);
    let (sin_half, cos_half) = half_angle.sin_cos();
    // More particles in a shorter, narrower fan produce more overlapping
    // trails. Reduce the additive gain above the default density.
    let coverage = (count / 96.) * (9. / speed) * (0.76 / sin_half);
    let gain = ease(0., 0.018, t) / coverage.max(1.).sqrt();
    for i in 0..count as u32 {
        let seed = spark_seed(i);
        let (velocity, life) = launch(seed, cos_half, speed);
        if t >= life {
            continue;
        }
        let age = t / life;
        let p = ORIGIN + velocity * t + GRAVITY * (0.5 * t * t);
        let motion = velocity + GRAVITY * t;
        let size = (0.013 + 0.018 * sample(seed + 4).powi(2)) * (1. - 0.37 * age);
        let exposure = t.min(0.009 + 0.056 * sample(seed + 5).powi(2)) * (0.62 - 0.31 * age);
        let (trail, width) = streak_axes(view, p, motion, exposure, size);
        let power = gain * ease(1., 0.54, age) * ease(0., 0.08, p.y);
        let cool = (age * 0.88 + 0.21 * sample(seed + 6)).min(1.);
        let head = gold.lerp(orange, cool) * power;
        let tail = gold.lerp(orange, (0.45 + cool).min(1.)) * power;
        mesh.sprite(STREAK, p - trail * 0.64, trail, width, tail);
        mesh.sprite(STREAK, p - trail * 0.22, trail * 0.35, width * 0.83, head);
        let haze = size * 3.5;
        mesh.sprite(GLOW, p, view.right * haze, view.up * haze, tail * 0.13);
        if sample(seed + 7) > 0.86 {
            mesh.sprite(CROSS, p, view.right * haze * 1.75, view.up * haze, head);
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    // Open 60 ms into the impact, with all three layers visible.
    let t = (time + 0.06).rem_euclid(fx.duration);
    let gold = Vec3::from(fx.ribbon);
    if t < 0.09 {
        flash(mesh, view, t, gold);
    }
    if t < 0.16 {
        wave(mesh, view, t, gold);
    }
    if t < 0.38 {
        sparks(mesh, fx, view, t);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spread_is_the_full_cone_angle() {
        for spread in [15_f32, 100., 180.] {
            let limit = (0.5 * spread.to_radians()).cos();
            let mut outer = 1_f32;
            for i in 0..240 {
                let (velocity, life) = launch(spark_seed(i), limit, 9.);
                assert!((0.12..=0.38).contains(&life));
                outer = outer.min(velocity.normalize().dot(AXIS));
            }
            assert!((limit - 1e-6..limit + 0.02 * (1. - limit)).contains(&outer));
        }
    }

    #[test]
    fn head_on_trajectory_keeps_a_visible_ember() {
        let view = View {
            right: Vec3::X,
            up: Vec3::Y,
            eye: ORIGIN + Vec3::Z,
        };
        let (trail, width) = streak_axes(&view, ORIGIN, Vec3::Z * 9., 0.02, 0.01);
        assert!(trail.length() >= 0.01 && width.length() >= 0.01);
        assert!(trail.cross(width).dot(Vec3::Z) > 0.);
    }

    #[test]
    fn zero_sparks_keeps_the_flash_and_expanding_ring() -> anyhow::Result<()> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("effects/impact-flash");
        let mut fx = crate::effect::Effect::load(&dir)?.settings;
        fx.set("sparks", 0.)?;
        let view = View {
            right: Vec3::X,
            up: Vec3::Y,
            eye: ORIGIN + Vec3::Z,
        };
        let mut mesh = Mesh::default();
        let mut vertices_at = |age: f32| {
            mesh.vertices.clear();
            draw(&mut mesh, &fx, &view, age - 0.06);
            mesh.vertices.len()
        };
        let flash_and_ring = vertices_at(0.06);
        let ring = vertices_at(0.11);
        assert!(flash_and_ring > ring && ring > 0);
        assert_eq!(vertices_at(0.17), 0);
        Ok(())
    }
}
