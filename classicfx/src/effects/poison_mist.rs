use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};
use glam::{Vec2, Vec3, vec2, vec3};
use std::f32::consts::TAU;

pub const CONTROLS: &[Control] = &[
    Control::new("spread_speed", "Spread speed (m/s)", 0.1, 0.8, 0.05),
    Control::new("smoke_height", "Smoke height (m)", 0.3, 2.4, 0.1),
    Control::new("wind_speed", "Wind speed (m/s)", 0., 1.2, 0.05),
];

const CLOUD: Vec2 = Vec2::ZERO;
const WISP: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const BUBBLE: Vec2 = vec2(0.5, 0.5);
const LAYER: u32 = 32;

fn smooth(t: f32) -> f32 {
    let u = t.clamp(0., 1.);
    u * u * (3. - 2. * u)
}

fn sample(i: u32) -> f32 {
    let bits = i
        .wrapping_mul(0x9e37_79b9)
        .rotate_left(11)
        .wrapping_mul(0x85eb_ca6b);
    (bits >> 8) as f32 / 16_777_216.
}

fn radial(a: f32) -> Vec3 {
    let (s, c) = a.sin_cos();
    vec3(c, 0., s)
}

struct Card {
    center: Vec3,
    x: Vec3,
    y: Vec3,
    tile: Vec2,
    color: Vec3,
    opacity: f32,
}

struct Flow {
    spread: f32,
    height: f32,
    wind: Vec3,
    phase: f32,
    duration: f32,
    gas: Vec3,
    acid: Vec3,
}

impl Flow {
    fn smoke(&self, view: &View, i: u32) -> Card {
        // Interleave two banks of 32 ages. The eddy takes one full loop,
        // while each puff is born and dissipates three times.
        let high = i >= LAYER;
        let n = (i % LAYER) as f32;
        let offset = (n + if high { 0.76 } else { 0.26 }) / LAYER as f32;
        let u = (self.phase * 3. + offset).fract();
        let secs = u * self.duration / 3.;
        // Stride 11 visits all 32 bearings. Whole harmonics keep the
        // no-wind emission centred as the oldest particles fade.
        let bearing = n * TAU / LAYER as f32;
        let roll = TAU * self.phase + 3. * bearing;
        let heading = 11. * bearing + 0.31 * roll.sin();
        let orbit = radial(heading + if high { 1.73 * u } else { 0. });
        let size = sample(i + 19);
        let lit = sample(i + 103);
        let alpha = smooth(u / 0.16) * smooth((1. - u) / 0.46);
        let (center, radius, flatten, color, opacity) = if high {
            let arc = (5.3 * u + 4. * bearing).sin();
            let lift = self.height * u * (0.66 + 0.29 * size);
            let rise = orbit * (0.29 + self.spread * secs * 0.64 + 0.19 * arc);
            let center = rise + self.wind * secs + Vec3::Y * (0.12 + lift);
            let radius = (0.39 + u * 0.29) * (0.84 + 0.4 * size);
            // Thin out the crest as it reaches the specified plume height.
            let stretch =
                (0.46 + 0.39 * self.height).min((self.height - lift - 0.06).max(0.26) / radius);
            let light = self.gas.lerp(self.acid, 0.30 * lit + 0.092 * u) * (0.45 + 0.76 * lit);
            (
                center,
                radius,
                stretch,
                light,
                alpha * (0.51 - 0.28 * u) * (1. - smooth((u - 0.57) / 0.43)),
            )
        } else {
            let travel = orbit * (0.32 + self.spread * secs);
            let center = travel + self.wind * secs * 0.38 + Vec3::Y * (0.11 + 0.115 * size);
            let radius = (0.50 + u * 0.54) * (0.91 + size * 0.32);
            let shade = vec3(0.005, 0.046, 0.03).lerp(self.gas, (1. - u) * (0.38 + 0.71 * lit));
            (center, radius, 0.31 + size * 0.096, shade, alpha * 0.85)
        };
        // Project an oblate ellipsoid onto the view plane. A ground cloud
        // seen from above keeps its footprint as its apparent height changes.
        let scale = (1. + (flatten * flatten - 1.) * view.up.y.powi(2)).sqrt();
        let wide = view.right * radius;
        let mut tall = view.up * radius * scale;
        if high {
            tall += wide * (self.wind.dot(view.right) * 0.48 * view.up.y);
        }
        let angle = size * TAU + (lit - 0.5) * u * 4. + 0.24 * roll.cos();
        let (s, c) = angle.sin_cos();
        let tile = if high || i.is_multiple_of(2) {
            WISP
        } else {
            CLOUD
        };
        Card {
            center,
            x: wide * c + tall * s,
            y: tall * c - wide * s,
            tile,
            color,
            opacity,
        }
    }

    fn bubbles(&self, cards: &mut Vec<Card>, view: &View, i: u32) {
        let cycle = self.phase * 4. + sample(i + 16);
        let secs = cycle.fract() * self.duration / 4.;
        let life = 0.3 + 0.4 * sample(i + 2);
        let burst = ((secs - life) / 0.145).max(0.);
        if burst >= 1. {
            return;
        }
        let u = (secs / life).min(1.);
        let tilt =
            2.4 * i as f32 + TAU * cycle.floor() / 4. + 0.10 * (TAU * (self.phase + u)).sin();
        let drift = (0.26 + self.spread * 1.49) * (0.25 + sample(i + 93));
        let lift = (0.48 + sample(i + 59) * 0.72) * self.height.min(1.75) * (life / 0.7);
        let center = radial(tilt) * drift + self.wind * secs + Vec3::Y * (0.065 + lift * u);
        let radius = 0.036 + 0.077 * sample(i + 77).powi(2);
        let size = radius * (0.45 + 0.55 * u + 1.21 * burst);
        let light = self.acid * smooth(u / 0.12);
        cards.push(Card {
            center,
            x: view.right * size,
            y: view.up * size,
            tile: BUBBLE,
            color: light * (1. - smooth(burst * 1.8)),
            opacity: 0.,
        });
        if burst > 0. {
            for j in 0..5 {
                let dir =
                    radial(tilt + j as f32 * TAU / 5.) + Vec3::Y * (sample(i * 5 + j) * 2. - 0.62);
                let out = dir * (radius + 0.21 * burst) - Vec3::Y * (0.10 * burst.powi(2));
                let r = radius * 0.89;
                cards.push(Card {
                    center: center + out,
                    x: view.right * r,
                    y: view.up * r,
                    tile: GLOW,
                    color: light * (1. - burst) * smooth((center.y + out.y) / 0.09),
                    opacity: 0.,
                });
            }
        }
    }
}

pub fn draw(mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
    let flow = Flow {
        spread: fx.param("spread_speed"),
        height: fx.param("smoke_height"),
        wind: Vec3::X * fx.param("wind_speed"),
        phase: time / fx.duration,
        duration: fx.duration,
        gas: fx.ribbon.into(),
        acid: fx.spark.into(),
    };
    let radius = 1.1 + flow.spread * flow.duration / 3.;
    let foot = flow.wind * 0.27;
    mesh.sprite(
        GLOW,
        foot,
        Vec3::X * radius * 1.5,
        Vec3::Z * radius * 1.5,
        flow.gas * 1.45,
    );
    let mut cards = Vec::with_capacity(128);
    for i in 0..2 * LAYER {
        cards.push(flow.smoke(view, i));
    }
    for i in 0..32 {
        flow.bubbles(&mut cards, view, i);
    }
    // Stable sort preserves particle number when two centres share a depth.
    let normal = view.right.cross(view.up);
    cards.sort_by(|a, b| a.center.dot(normal).total_cmp(&b.center.dot(normal)));
    for c in cards {
        if c.tile == BUBBLE {
            mesh.smoke(
                GLOW,
                c.center,
                c.x * 2.8,
                c.y * 2.8,
                vec3(0.001, 0.022, 0.008),
                c.color.y * 0.36,
            );
            mesh.sprite(GLOW, c.center, c.x * 3.5, c.y * 3.5, c.color * 0.105);
        }
        if c.tile == CLOUD || c.tile == WISP {
            mesh.smoke(c.tile, c.center, c.x, c.y, c.color, c.opacity);
        } else {
            mesh.sprite(c.tile, c.center, c.x, c.y, c.color);
        }
    }
}
