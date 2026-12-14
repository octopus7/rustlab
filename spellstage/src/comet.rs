//! The spell's crystal unfolds into a swift in flight. The wing spars,
//! vanes, orb and streamers share one moving frame along the flight arc.
use crate::{
    brush::*,
    effects::{Performance, arc},
    mesh::{Frame, Shape, Solids, Surface},
    timeline::*,
};
use glam::{Quat, Vec3, vec3};
use std::f32::consts::{PI, TAU};

#[derive(Clone, Copy)]
struct Flight {
    p: Vec3,
    x: Vec3,
    up: Vec3,
    side: Vec3,
    beat: f32,
    span: f32,
}

impl Flight {
    fn at(act: &Performance, u: f32) -> Self {
        let phase = u * TAU;
        let p = arc(act.origin, act.barrier, u);
        let before = arc(act.origin, act.barrier, u - 0.004);
        let after = arc(act.origin, act.barrier, u + 0.004);
        let slope = (after - before).normalize();
        let x = slope.lerp(Vec3::X, 0.42).normalize();
        let roll = 0.91 - 0.18 * (phase + 1.01).cos() - 0.83 * ease(u, 0.66, 1.);
        let across = Quat::from_axis_angle(x, roll) * x.cross(Vec3::Y).normalize();
        let up = across.cross(x);
        let beat = (phase * 1.29 + 0.31).cos();
        let span = pulse(u, 0., 0.194, 0.807, 0.994);
        Self {
            p,
            x,
            up,
            side: across,
            beat,
            span,
        }
    }
    fn loc(self, x: f32, y: f32, z: f32) -> Vec3 {
        self.p + self.x * x + self.up * y + self.side * z
    }
    fn tip(self, sign: f32, f: f32) -> Vec3 {
        let a = 0.775 * (1. - f);
        let open = 0.653 + 0.17 * self.beat;
        let spread = (0.101 + open * a) * (1. - 0.148 * f);
        let sweep = -0.378 - 0.123 * (f * PI).sin() + 0.147 * f;
        let lift = (0.12 + 0.34 * self.beat) * (1. - f * 0.98) + 0.068 * f;
        self.loc(sweep, lift * self.span, sign * spread * self.span)
    }
}

pub fn draw(act: &Performance, b: &mut Brush, m: &mut Solids) {
    if act.t < CAST - 0.047 || act.t > BREAK + 0.47 {
        return;
    }
    let u = act.flight;
    let bird = Flight::at(act, u);
    let f = pulse(
        act.t,
        CAST - 0.047,
        CAST + 0.112,
        CONTACT - 0.101,
        CONTACT + 0.071,
    );
    let core = pulse(
        act.t,
        CAST - 0.046,
        CAST + 0.050,
        CONTACT - 0.059,
        CONTACT + 0.054,
    );
    wake(act, b);
    if f > 0.001 {
        let p = bird.p;
        let x = bird.x;
        let up = bird.up;
        let span = bird.span;
        wings(b, bird, f);
        let frame = Frame::axis(p, x, up);
        let scale = f * (0.58 + 0.42 * span);
        let size = Vec3::splat(scale);
        let place = |x, y, z| p + (bird.loc(x, y, z) - p) * scale;
        m.add(
            Shape::Swift,
            frame,
            size,
            Surface::crystal(vec3(0.018, 0.412, 0.659)),
        );
        if span > 0.01 {
            let tip = place(0.234, 0.006, 0.);
            let brow = place(0.174, 0.029, 0.);
            let beak = Frame::axis(halfway(tip, brow), tip - brow, up);
            m.add(
                Shape::Gem,
                beak,
                vec3(0.022, 0.052, 0.019) * scale,
                Surface::crystal(vec3(3.22, 1.278, 0.189)),
            );
            for sign in [-1., 1.] {
                let mark = place(0.147, 0.042, 0.041 * sign);
                let crest = place(-0.006, 0.130, 0.071 * sign);
                let guard = place(0.058, 0.074, 0.054 * sign);
                let eye = Frame::axis(mark, x + up * 0.152, up);
                m.add(
                    Shape::Gem,
                    eye,
                    vec3(0.016, 0.036, 0.008) * scale,
                    Surface::crystal(vec3(0.005, 0.038, 0.089)),
                );
                m.bead(
                    mark + bird.side * sign * 0.006 * scale,
                    0.0079 * scale,
                    Surface::crystal(HONEY * 2.3),
                );
                b.face(crest, guard, mark, HONEY * 0.81 * span, 0.79 * span);
                b.strand(mark, crest, 0.0048, HONEY * 1.34 * span);
                let throat = place(0.082, -0.029, 0.043 * sign);
                b.strand(
                    throat,
                    place(-0.119, -0.016, 0.034 * sign),
                    0.0047,
                    TEAL * span,
                );
                let collar = place(0.071, 0.022, 0.055 * sign);
                let chest = place(-0.038, 0.053, 0.023 * sign);
                b.strand(collar, chest, 0.005, HONEY * span);
                b.face(
                    collar,
                    chest,
                    place(-0.182, 0.034, 0.021 * sign),
                    SKY * 0.83 * span,
                    0.84 * span,
                );
                b.strand(
                    chest,
                    place(-0.182, 0.034, 0.021 * sign),
                    0.003,
                    CYAN * span,
                );
                let tail_root = place(-0.081, 0.01, 0.024 * sign);
                let tail = place(-0.544, -0.008, 0.139 * sign);
                let vane = place(-0.274, 0.026, 0.077 * sign);
                b.face(tail_root, vane, tail, BLUE * 0.49 * span, 0.73 * span);
                b.face(
                    tail_root,
                    tail,
                    place(-0.245, 0.008, 0.009 * sign),
                    SKY * 0.72 * span,
                    0.75 * span,
                );
                b.strand(tail_root, tail, 0.005, HONEY * span);
                b.strand(vane, tail, 0.006, CYAN * span);
                b.sprite(tail, 0.022, HONEY * span);
            }
        }
        let rings = Plane::new(p, up, bird.side).spin(u * 5.42);
        for i in 0..3 {
            let a = i as f32 * TAU / 3.;
            let r = 0.139 + 0.014 * (u * TAU * 2.).sin();
            b.crescent(rings, r, a, 1.65, 0.007, HONEY * f * (1. - 0.77 * span));
            b.sprite(
                rings.point(a + 0.20, r),
                0.017,
                CYAN * f * (1. - 0.67 * span),
            );
        }
        b.halo(p, 0.489, BLUE * core * 0.27);
        b.halo(p, 0.268, TEAL * core * 0.207);
        b.glint(p, 0.374, 0.28, PEARL * core * 0.57 * (1. - span));
    }
}

fn halfway(a: Vec3, b: Vec3) -> Vec3 {
    (a + b) * 0.5
}

fn wings(b: &mut Brush, bird: Flight, brightness: f32) {
    let f = brightness * bird.span;
    if f < 0.001 {
        return;
    }
    let root = bird.loc(0.067, 0.031, 0.);
    let back = bird.loc(-0.105, -0.007, 0.);
    for sign in [-1., 1.] {
        let joint = bird.loc(
            0.009,
            (0.064 + bird.beat * 0.086) * bird.span,
            0.229 * sign * bird.span,
        );
        let tip = bird.tip(sign, 0.);
        let shoulder = halfway(root, joint) + bird.x * 0.042;
        let ridge = halfway(joint, tip) + bird.x * 0.078;
        b.face(root, shoulder, joint, HONEY * 0.49 * f, 0.74 * f);
        b.face(root, joint, back, TEAL * 0.53 * f, 0.76 * f);
        b.face(joint, ridge, tip, SKY * 0.54 * f, 0.73 * f);
        for (a, c) in [
            (root, shoulder),
            (shoulder, joint),
            (joint, ridge),
            (ridge, tip),
        ] {
            b.strand(a, c, 0.0064, HONEY * 1.12 * f);
            b.strand(a, c, 0.018, AMBER * 0.23 * f);
        }
        b.glint(tip, 0.123, 0.177, HONEY * 1.17 * f);
        b.glint(joint, 0.083, 0.105, CYAN * f);
        for i in 0..8 {
            let u = i as f32 / 7.;
            let start = joint.lerp(back, u);
            let end = bird.tip(sign, u);
            let wide = bird.side * sign * (0.038 - 0.017 * u) * bird.span;
            let center = start.lerp(end, 0.378);
            let outer = center + wide + bird.x * (0.017 - 0.029 * u);
            let inner = center - wide - bird.x * 0.022;
            let hue = TEAL.lerp(SKY, u);
            let layer = if i % 2 == 0 { 1. } else { 0.84 };
            b.face(start, outer, end, hue * (0.64 * layer * f), 0.74 * f);
            b.face(
                start,
                inner,
                end,
                BLUE.lerp(TEAL, u) * (0.37 * layer * f),
                0.77 * f,
            );
            b.strand(start, outer, 0.003, CYAN * 0.81 * f);
            b.strand(outer, end, 0.004, CYAN * 0.79 * f);
            b.strand(inner, end, 0.003, TEAL * 0.86 * f);
            b.strand(start, end, 0.003, HONEY * 0.63 * f);
            b.streak(end, start, 0.016, hue * f * 0.31);
            if i % 2 == 0 {
                b.sprite(end, 0.019, HONEY * 1.28 * f);
            }
        }
    }
}

fn wake(act: &Performance, b: &mut Brush) {
    let u = (act.t - CAST) / (CONTACT - CAST);
    let fade = pulse(u, 0., 0.13, 1., 1.47);
    if fade <= 0. {
        return;
    }
    // Older samples are evaluated at their own beat, so the trails keep the
    // path of the wing tips when scrubbing or jumping directly to a frame.
    for sign in [-1., 1.] {
        for strand in 0..2 {
            let tint = if strand == 0 { TEAL } else { HONEY };
            let duration = 0.34 + 0.066 * strand as f32;
            let first = (u - duration).max(0.);
            let last = u.min(1.);
            if first >= last {
                continue;
            }
            b.curve(48, |q| {
                let at = first + (last - first) * q;
                let old = Flight::at(act, at);
                let end = old.tip(sign, 0.33 * strand as f32);
                let p = old.p.lerp(end, old.span) + old.up * (0.042 * (1. - q));
                let size = if strand == 0 { 0.046 } else { 0.020 };
                Ink::new(p, size * q, tint * (0.76 * old.span * fade * q))
            });
        }
    }
    for k in 0..6 {
        let phase = TAU * k as f32 / 6.;
        let hue = match k % 3 {
            0 => TEAL,
            1 => SKY,
            _ => HONEY,
        };
        let life = 0.62 + 0.17 * hash(k * 83);
        let first = (u - life).max(0.);
        let last = u.min(1.);
        let signal = pulse(u, 0., 0.09, 1., 1.33);
        if first >= last || signal <= 0. {
            continue;
        }
        let path = |q: f32| {
            let at = first + (last - first) * q;
            let old = Flight::at(act, at);
            let spiral = phase - 10.49 * at + 3.72 * u;
            let r = (0.085 + 0.14 * (1. - q)) * (PI * q).sin().max(0.).sqrt();
            let offset = old.side * spiral.cos() + old.up * spiral.sin();
            old.p + offset * r + Vec3::Y * (0.031 * (1. - q) * spiral.sin())
        };
        let tail = |q: f32| {
            let taper = (q * PI).sin().max(0.).sqrt();
            let w = [0.039, 0.062, 0.016][k as usize % 3];
            Ink::new(path(q), w * taper, hue * signal * q * (0.55 + 0.45 * taper))
        };
        b.curve(72, tail);
        if k % 3 == 0 {
            b.curve(66, |q| {
                let mut a = tail(q);
                a.width *= 0.28;
                a.color = CYAN * signal * q;
                a
            });
        }
    }
    for i in 0u32..197 {
        let h = |j: u32| hash(i * 5 + j);
        let birth = h(0);
        let age = u - birth;
        let life = 0.11 + h(1) * 0.48;
        if !(0.0..life).contains(&age) {
            continue;
        }
        let q = age / life;
        let old = Flight::at(act, birth);
        let pivot = if i % 4 == 0 {
            old.p
        } else {
            old.tip(if i % 2 == 0 { 1. } else { -1. }, h(3))
        };
        let origin = old.p.lerp(pivot, old.span);
        let velocity = vec3(h(2) * 0.80 - 0.41, h(3) * 1.01 - 0.42, h(4) * 1.17 - 0.58);
        let p = origin + velocity * age - Vec3::Y * age * age * 0.86;
        let power = (1. - q) * fade * (0.41 + 0.59 * old.span);
        let c = if i % 3 == 0 { HONEY } else { CYAN };
        b.sprite(p, 0.010 + 0.019 * h(1), c * power * 1.73);
        if i % 8 == 0 {
            b.glint(p, 0.116, 0.089, c * power);
        }
    }
}
