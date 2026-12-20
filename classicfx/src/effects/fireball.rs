use crate::{
    effect::{Control, Settings},
    mesh::{Fire, Mesh, View},
};
use glam::{Vec2, Vec3, vec2, vec3};
use std::f32::consts::{PI, TAU};

pub const CONTROLS: &[Control] = &[
    Control::new("speed", "Flight speed (m/s)", 2., 6., 0.1),
    Control::new("radius", "Core radius (m)", 0.22, 0.7, 0.01),
    Control::new("body_cards", "Flame cards", 48., 160., 8.),
    Control::new("trail_length", "Trail length (m)", 0.5, 3.5, 0.05),
    Control::new("swirl", "Trail turns", 0., 3., 0.05),
    Control::new("sparks", "Embers", 0., 400., 1.),
    Control::new("blast_radius", "Blast radius (m)", 0.6, 1.7, 0.05),
    Control::new("core_heat", "Core heat", 0.4, 1., 0.01),
    Control::new("cooling", "Cooling rate", 0.25, 1.75, 0.05),
    Control::new("heat_variation", "Heat variation", 0., 0.8, 0.01),
    Control::new("turbulence", "Turbulence", 0., 2., 0.05),
    Control::new("smoke_density", "Smoke density", 0., 1.5, 0.05),
    Control::new("smoke_life", "Smoke life (s)", 0.4, 1.5, 0.05),
];

const FLAME: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const WAVE: Vec2 = vec2(0.5, 0.5);
const DISTANCE: f32 = 3.5;
const PUFFS: u32 = 36;
const BLAST_LOBES: u32 = 17;

// Heat follows the motion. The texture mask cools the thinner parts of each flame.
struct Plume {
    peak: f32,
    cooling: f32,
    variation: f32,
    turbulence: f32,
    smoke: f32,
    smoke_life: f32,
    body_cards: u32,
}

impl Plume {
    fn new(fx: &Settings) -> Self {
        Self {
            peak: fx.param("core_heat"),
            cooling: fx.param("cooling"),
            variation: fx.param("heat_variation"),
            turbulence: fx.param("turbulence"),
            smoke: fx.param("smoke_density"),
            smoke_life: fx.param("smoke_life"),
            body_cards: fx.param("body_cards") as u32,
        }
    }

    fn at(&self, loss: f32, gain: f32) -> Fire {
        Fire {
            heat: (self.peak - loss * self.cooling).clamp(0., 1.),
            gain,
            variation: self.variation,
        }
    }
}

fn path(u: f32) -> Vec3 {
    vec3(
        -2.2 + DISTANCE * u,
        1.29 - 0.18 * u - 0.83 * u * u,
        0.86 * u - 0.43,
    )
}

fn heading(u: f32) -> Vec3 {
    vec3(DISTANCE, -0.18 - 1.66 * u, 0.86).normalize()
}

fn smooth(x: f32) -> f32 {
    let x = x.clamp(0., 1.);
    x * x * (3. - 2. * x)
}

// Stable variation for each spark, independent of emission count and seek order.
fn sample(index: u32) -> f32 {
    let bits = index
        .wrapping_mul(0x9e37_79b9)
        .rotate_left(11)
        .wrapping_mul(0x85eb_ca6b);
    (bits >> 8) as f32 / 16_777_216.
}

fn ember(mesh: &mut Mesh, view: &View, p: Vec3, velocity: Vec3, size: f32, fire: Fire) {
    let normal = (view.eye - p).normalize_or_zero();
    let width = normal.cross(velocity).normalize_or_zero() * size;
    let length = width.cross(normal) * (1. + velocity.length() * 1.76);
    // Tiny sparks use a softer falloff so the hot centre survives minification.
    mesh.fire_sprite(
        GLOW,
        p,
        length,
        width,
        Fire {
            variation: fire.variation * 0.22,
            ..fire
        },
    );
}

#[derive(Clone, Copy)]
enum Surface {
    Flame(Fire),
    Smoke(Vec3),
}

struct Card {
    center: Vec3,
    x: Vec3,
    y: Vec3,
    frame: f32,
    opacity: f32,
    surface: Surface,
}

// Keep centres in world space. Only the axes of each small patch face the camera.
fn axes(view: &View, angle: f32, size: f32) -> (Vec3, Vec3) {
    let (s, c) = angle.sin_cos();
    (
        (view.right * c + view.up * s) * size,
        (view.up * c - view.right * s) * size,
    )
}

fn composite(mesh: &mut Mesh, view: &View, cards: &mut [Card]) {
    // Back to front for premultiplied smoke and partial coverage of the flames.
    // Stable sorting preserves emission order at equal depth.
    let back = view.right.cross(view.up);
    cards.sort_by(|a, b| a.center.dot(back).total_cmp(&b.center.dot(back)));
    for card in cards {
        let Card {
            center,
            x,
            y,
            surface,
            frame,
            opacity,
        } = *card;
        match surface {
            Surface::Flame(fire) => mesh.fire_card(center, x, y, fire, frame, opacity),
            Surface::Smoke(color) => mesh.smoke_card(center, x, y, color, frame, opacity),
        }
    }
}

fn soot(age: f32) -> Vec3 {
    let hot = vec3(0.86, 0.19, 0.024);
    let ash = vec3(0.17, 0.046, 0.018);
    let grey = vec3(0.103, 0.082, 0.083);
    hot.lerp(ash, smooth(age / 0.26))
        .lerp(grey, smooth((age - 0.18) / 0.38))
        .lerp(Vec3::splat(0.01), smooth((age - 0.48) / 0.5))
}

// Reconstruct the birth point and inertia of each puff instead of following
// the projectile. Wrapped age includes smoke surviving a previous launch.
fn smoke(
    cards: &mut Vec<Card>,
    view: &View,
    plume: &Plume,
    fx: &Settings,
    elapsed: f32,
    travel: f32,
) {
    if plume.smoke == 0. {
        return;
    }
    let radius = fx.param("radius");
    for i in 0..PUFFS {
        let birth = (i as f32 + sample(i + 330)) / PUFFS as f32;
        let seconds = (elapsed - birth * travel).rem_euclid(fx.duration);
        let age = seconds / (plume.smoke_life * (0.88 + 0.24 * sample(i + 285)));
        if age >= 1. {
            continue;
        }
        let (s, c) = (i as f32 * 2.4 + 1.4 * seconds).sin_cos();
        let inertia = heading(birth) * (1. - (-5. * seconds).exp()) * (0.045 * DISTANCE / travel);
        let offset = vec3(-0.12 * age, s, c) * radius * (0.24 + 0.56 * age)
            + Vec3::Y * seconds * (0.35 + 0.55 * sample(i + 141));
        let center = path(birth) + inertia + offset;
        let size = radius * (0.21 + age * 1.23) * (0.88 + 0.53 * sample(i + 582));
        let (x, y) = axes(view, i as f32 * 2.71 + s * seconds, size);
        let brightness = 0.36 + 0.96 * sample(i + 20);
        let opacity = plume.smoke * 0.76 * smooth(age / 0.22) * smooth((1. - age) / 0.55);
        cards.push(Card {
            center,
            x,
            y,
            opacity,
            frame: 32. + 31. * age * (1.31 - 0.31 * age),
            surface: Surface::Smoke(soot(age) * brightness),
        });
    }
}

// Two slots out of six circulate in the hot interior, three roll along the
// surface, and one lifts away into the wake. Each slot has an independent life.
fn body(cards: &mut Vec<Card>, view: &View, plume: &Plume, t: f32, travel: f32, r: f32, gain: f32) {
    let u = (t / travel).clamp(0., 1.);
    let center = path(u);
    let flight = heading(u);
    let side = flight.cross(Vec3::Y).normalize();
    let up = side.cross(flight);
    let to_eye = (view.eye - center).normalize();
    let impact = (t - travel).max(0.);
    let energy = (96. / plume.body_cards as f32).sqrt();
    for i in 0..plume.body_cards {
        let n = i as f32;
        let inner = i % 6 < 2;
        let tongue = i % 6 == 5;
        let life = 0.28 + sample(i + 611) * 0.24;
        // Stop renewing spent slots on impact.
        let age = (t.min(travel) / life + sample(i + 1024)).rem_euclid(1.) + impact / life;
        if age >= 1. {
            continue;
        }
        let visible = smooth(age / 0.13) * smooth((1. - age) / 0.42);
        let swell = (age * PI).sin();
        let noise = plume.turbulence * (t * 9. + n * 3.1).sin();
        // A low-discrepancy sphere keeps the first N cards well spread as the
        // count changes. The axial component and azimuth both vary by slot.
        let z = 2. * (n * 0.7548777 + 0.23).fract() - 1.;
        let angle = n * 2.4 + t * 3.6 + 0.42 * age + noise * 0.12;
        let (s, c) = angle.sin_cos();
        let radial = (up * c + side * s) * (1. - z * z).sqrt() + flight * z;
        let depth = radial.dot(to_eye);
        let scatter = sample(i + 325);
        let distance = if inner {
            0.31 * scatter.cbrt() + 0.09 * age
        } else if tongue {
            0.77 + 0.38 * age
        } else {
            0.43 + 0.23 * scatter + 0.19 * age
        };
        let drift = if tongue { 0.94 * age * age } else { 0.06 * age };
        let offset = radial * distance * (1. + noise * 0.08 + impact * 4.5) - flight * drift;
        let size = r * energy.sqrt() * (0.23 + 0.16 * swell) * (0.77 + 0.4 * sample(i + 731));
        let spin = if tongue {
            let motion = radial - 1.35 * flight;
            (-motion.dot(view.right)).atan2(motion.dot(view.up))
        } else if inner {
            n * 2.74 + 1.88 * age + t * 1.25
        } else {
            // Sweep surface flames along the projected limb of the sphere.
            radial.dot(view.up).atan2(radial.dot(view.right)) + noise * 0.21
        };
        let (mut x, mut y) = axes(view, spin, size);
        if tongue {
            y *= 1.9;
        } else if !inner {
            x *= 1.06;
            y *= 1.5;
        }
        let loss = if inner {
            0.09 * age * age
        } else {
            0.13 + 0.51 * age + 0.18 * scatter
        };
        let (light, coverage) = if inner { (0.67, 0.44) } else { (0.8, 0.46) };
        // Surface tongues should read most strongly at the limb, leaving
        // space between them for glimpses of the hotter, deeper layers.
        let shading = if inner { 1. } else { 1. - 0.79 * depth.powi(4) };
        let emission = light * gain * visible * energy * (0.81 + depth * 0.19) * shading;
        let mut fire = plume.at(loss + (1. - gain) * 0.29, emission);
        if inner {
            fire.variation *= 0.13;
        }
        let start = if tongue { 16. } else { 0. };
        cards.push(Card {
            center: center + offset * r,
            x,
            y,
            frame: start + 15. * age * (1.31 - 0.31 * age),
            opacity: coverage * visible * gain * energy * shading,
            surface: Surface::Flame(fire),
        });
    }
}

// Twist textured mesh strips around the path of the projectile.
fn wake(mesh: &mut Mesh, fx: &Settings, plume: &Plume, u: f32, t: f32, radius: f32, gain: f32) {
    let extent = (fx.param("trail_length") / DISTANCE).min(u);
    let turns = fx.param("swirl") * TAU;
    for i in 0..7 {
        let n = i as f32;
        // The centres spiral in depth. A constant span keeps every quad planar.
        let (sy, sz) = (n * 2.4 + t * 1.15).sin_cos();
        let span = if i == 0 {
            Vec3::Y * 1.35
        } else {
            vec3(0., sy, sz) * (0.42 + 0.5 * sample(i + 83))
        } * radius;
        let edge = |f: f32| {
            let lag = 1. - f;
            let twist = n * 2.4 + turns * lag - t * 5.;
            let (s, c) = twist.sin_cos();
            let ripple = plume.turbulence * (n * 5. + lag * 15. - t * 12.).sin();
            let off = if i == 0 {
                Vec3::Y * ripple * 0.15
            } else {
                vec3(0., c, s) * (0.72 + ripple * 0.36)
            };
            let center = path(u - extent * lag * (1. - 0.057 * n)) + off * radius;
            [center + span, center - span]
        };
        let mut a = edge(0.);
        const SEGMENTS: u32 = 80;
        for j in 1..=SEGMENTS {
            let f = j as f32 / SEGMENTS as f32;
            let b = edge(f);
            let flicker = (f * 15. + n * 3. + t * 8.).sin();
            let loss = (1. - f) * 0.62 + sample(i) * 0.17 + plume.variation * flicker * 0.19;
            let light = if i == 0 { 1.5 } else { 1.18 };
            let head = 1. - 0.76 * smooth((f - 0.68) / 0.29);
            mesh.flame(
                [a[0], b[0], a[1], b[1]],
                FLAME,
                [f - 1. / SEGMENTS as f32, f],
                plume.at(loss, light * gain * head),
            );
            a = b;
        }
    }
}

fn blast(
    mesh: &mut Mesh,
    cards: &mut Vec<Card>,
    fx: &Settings,
    view: &View,
    plume: &Plume,
    age: f32,
) {
    let center = path(1.);
    let radius = fx.param("blast_radius");
    let fade = (1. - age).powi(2);
    let spread = 1. - (1. - age).powi(4);
    let ring = radius * spread * 1.15;
    let foot = center.with_y(0.);
    // The leading edge of the impact heats sharply, then loses heat as it spreads.
    let flash = (-age * 12.).exp();
    let loss = 0.94 * age - 0.45 * flash;
    mesh.fire_sprite(
        WAVE,
        foot,
        Vec3::X * ring,
        Vec3::Z * ring,
        plume.at(loss, 2.5 * fade),
    );
    mesh.sprite(
        GLOW,
        foot,
        Vec3::X * radius * 3.,
        Vec3::Z * radius * 3.,
        Vec3::from(fx.spark) * fade * 0.08,
    );
    let glare = radius * (0.5 + spread);
    mesh.fire_sprite(
        GLOW,
        center,
        view.right * glare * 1.23,
        view.up * glare,
        plume.at(loss * 0.5, fade * (2.3 + 1.3 * flash)),
    );
    for i in 0..BLAST_LOBES {
        let n = i as f32;
        let a = n * 2.4 + 0.17 * plume.turbulence * (age * 7. + n).sin();
        let lift = sample(i + 59);
        let dir = vec3(a.cos(), 0., a.sin()) * (1. - lift * 0.87) + Vec3::Y * lift * 1.3;
        let out = dir * radius * spread * (0.68 + 0.38 * sample(i + 30));
        let pos = center + out * 0.66;
        let flank = (view.eye - pos).cross(dir).normalize_or_zero();
        let flame = plume.at(loss + 0.14 * sample(i + 93), 1.9 * fade);
        let width = radius * (0.12 + 0.33 * sample(i + 74));
        mesh.fire_sprite(FLAME, pos, -out * 0.8, flank * width, flame);
        let size = radius * (0.04 + spread * 0.31) * (1. - age) * (0.46 + lift);
        let (x, y) = axes(view, a + age * 3., size);
        let burn = age + 0.29 * sample(i + 99) * (1. - age);
        cards.push(Card {
            center: pos,
            x,
            y,
            frame: 15. * burn,
            opacity: 0.14 * fade,
            surface: Surface::Flame(plume.at(loss + 0.17 * sample(i + 54), 0.94 * fade)),
        });
        if plume.smoke > 0. {
            let (x, y) = axes(view, a + 0.7 * age, size + age * 0.47 * radius);
            cards.push(Card {
                center: pos + Vec3::Y * age * radius,
                x,
                y,
                frame: 32. + burn * 31.,
                opacity: plume.smoke * 1.6 * age * (1. - age),
                surface: Surface::Smoke(soot(burn)),
            });
        }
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
                plume.at(loss + age * 0.34 * sample(i), fade * 3.8),
            );
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    // Open in mid-flight. Let the next charge overlap the cooling impact.
    let travel = (DISTANCE / fx.param("speed")).min(fx.duration * 0.74);
    let elapsed = (time + travel * 0.82).rem_euclid(fx.duration);
    let after = (elapsed - travel) / (fx.duration - travel);
    let plume = Plume::new(fx);
    let mut cards = Vec::with_capacity((plume.body_cards + PUFFS + 2 * BLAST_LOBES) as usize);
    smoke(&mut cards, view, &plume, fx, elapsed, travel);
    if after >= 0. {
        blast(mesh, &mut cards, fx, view, &plume, after);
    }
    let (t, gain) = if after < 0.22 {
        (elapsed, 1. - after.max(0.) / 0.22)
    } else if after >= 0.42 {
        (elapsed - fx.duration, (after - 0.42) / 0.58)
    } else {
        composite(mesh, view, &mut cards);
        return;
    };
    let u = (t / travel).clamp(0., 1.);
    let center = path(u);
    let r = fx.param("radius") * gain.sqrt() * (1. + 0.055 * (t * 18.).sin());
    if u > 0. {
        wake(mesh, fx, &plume, u, t, r, gain * (u * 10.).min(1.));
    }
    let floor = center.with_y(0.);
    mesh.sprite(
        GLOW,
        floor,
        Vec3::X * r * 5.,
        Vec3::Z * r * 4.,
        Vec3::from(fx.ribbon) * gain * 0.09,
    );
    mesh.fire_sprite(
        GLOW,
        center,
        view.right * r * 4.,
        view.up * r * 4.,
        plume.at(0.39, gain * 0.34),
    );
    body(&mut cards, view, &plume, t, travel, r, gain);
    composite(mesh, view, &mut cards);
    for i in 0..fx.param("sparks") as u32 {
        let n = i as f32;
        let age = (t * 1.32 + sample(i + 110)).rem_euclid(1.);
        let tail = (t - age * 0.75).max(0.) / travel;
        let a = n * 2.4;
        let v = vec3(-0.55 + sample(i + 22), a.sin(), a.cos());
        let p = path(tail.min(1.)) + v * r * (0.54 + age * 1.5) + Vec3::Y * (age * 0.06);
        let fire = plume.at(
            age * 0.68 + sample(i + 37) * 0.05,
            (1. - age * age) * 3.5 * gain,
        );
        let velocity = v * 0.54 - vec3(1., -0.25, 0.22) * (u * 7.).min(1.);
        ember(
            mesh,
            view,
            p,
            velocity,
            0.011 + 0.021 * sample(i + 42),
            fire,
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn settings() -> Settings {
        toml::from_str(include_str!("../../effects/fireball/effect.toml")).unwrap()
    }

    const FRONT: View = View {
        right: Vec3::X,
        up: Vec3::Y,
        eye: Vec3::Z,
    };

    #[test]
    fn camera_turns_the_cards_but_does_not_move_the_particles() {
        let plume = Plume::new(&settings());
        let side = View {
            right: Vec3::NEG_Z,
            up: Vec3::Y,
            eye: Vec3::X,
        };
        let at = |view| {
            let mut cards = Vec::new();
            body(&mut cards, view, &plume, 0.82, 1., 0.49, 1.);
            cards
        };
        let front = at(&FRONT);
        let side = at(&side);
        assert_eq!(front.len(), plume.body_cards as usize);
        assert_eq!(front.len(), side.len());
        for (a, b) in front.iter().zip(side) {
            assert_eq!((a.center, a.frame), (b.center, b.frame));
            assert_eq!((a.x.z, a.y.z, b.x.x, b.y.x), (0., 0., 0., 0.));
            assert!((0.0..=15.).contains(&a.frame) || (16.0..=31.).contains(&a.frame));
        }
        let center = path(0.82);
        for axis in [Vec3::X, Vec3::Y, Vec3::Z] {
            for sign in [-1., 1.] {
                assert!(
                    front
                        .iter()
                        .any(|card| (card.center - center).dot(axis) * sign > 0.2)
                );
            }
        }
    }

    #[test]
    fn smoke_survives_impact_and_carries_across_the_launch_boundary() {
        let fx = settings();
        let mut plume = Plume::new(&fx);
        plume.smoke_life = 1.5;
        let mut cards = Vec::new();
        smoke(&mut cards, &FRONT, &plume, &fx, 0., 1.75);
        assert!(!cards.is_empty());
        assert!(
            cards
                .iter()
                .all(|card| card.center.x > path(0.).x + 1. && (32.0..=63.).contains(&card.frame))
        );
        cards.clear();
        plume.smoke_life = 0.4;
        smoke(&mut cards, &FRONT, &plume, &fx, 0., 1.75);
        assert!(cards.is_empty());
    }
}
