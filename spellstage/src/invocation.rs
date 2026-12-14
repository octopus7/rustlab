use crate::{
    brush::*,
    effects::Performance,
    mesh::{Frame, Shape, Solids, Surface},
    timeline::*,
};
use glam::{Vec3, vec3};
use std::f32::consts::{FRAC_PI_2, PI, TAU};

pub fn draw(act: &Performance, b: &mut Brush, m: &mut Solids) {
    let t = act.t;
    if !(0.07..4.42).contains(&t) {
        return;
    }
    let base = act.caster.root.p + Vec3::Y * 0.014;
    let energy = pulse(t, 0.11, 0.84, 2.50, 3.92);
    let swell = ease(t, 0.10, 0.91);
    let surge = pulse(t, 2.17, CAST, CAST + 0.01, CAST + 0.43);
    if energy > 0. {
        let dial = Plane::floor(base).spin(t * 0.32);
        let r = 0.33 + swell * 0.54 + surge * 0.052;
        compass(b, dial, r, t, energy, surge);
        let rising = pulse(t, 0.23, 1.08, 2.11, 2.73);
        if rising > 0. {
            streams(act, b, base, rising);
        }
        for i in 0u32..115 {
            let seed = |n: u32| hash(i * 5 + n);
            let u = (seed(0) + t * (0.19 + 0.32 * seed(1))).fract();
            let a = seed(2) * TAU + u * 1.05;
            let life = (u * PI).sin() * energy;
            let p = dial.point(a, r * (0.58 + 0.46 * seed(3)) - u * 0.17)
                + Vec3::Y * (u * (0.43 + 1.05 * seed(1)));
            let size = 0.008 + seed(4) * 0.015;
            let c = if i % 4 == 0 { HONEY } else { TEAL };
            b.sprite(p, size, c * life * 1.48);
            if i % 5 == 0 {
                b.streak(p - Vec3::Y * 0.091, p, 0.007, c * life);
            }
        }
    }
    let crown = pulse(t, 0.72, 1.68, 2.23, 2.98);
    if crown > 0. {
        let center = base + vec3(-0.175, 1.30, -0.51);
        let plane = Plane::new(center, vec3(0.965, 0., -0.261), vec3(0.04, 0.991, 0.131));
        let size = 0.47 + 0.321 * ease(t, 0.72, 1.68) + 0.112 * ease(t, 2.26, 2.86);
        astrolabe(b, plane, size, t, crown);
    }
    if act.charge > 0. {
        charge(act, b, m);
    }
    // A transverse wave sheds from the palm at release. The center of each
    // ring remains fixed in space once the hand has pushed through it.
    for i in 0..3 {
        let age = t - CAST + 0.072 - i as f32 * 0.108;
        if !(0.0..0.91).contains(&age) {
            continue;
        }
        let u = ramp(age, 0., 0.89);
        let flash = pulse(age, 0., 0.09, 0.10, 0.82);
        let p = act.origin + vec3(-0.039 + 0.081 * u, 0.044 * u, 0.);
        let plane =
            Plane::new(p, vec3(-0.32, 0., 0.946), vec3(-0.11, 0.99, -0.05)).spin(t + i as f32);
        let radius = 0.086 + 0.56 * (1. - (1. - u).powi(3));
        let color = if i == 1 { HONEY } else { TEAL };
        for j in 0..3 {
            b.crescent(
                plane,
                radius,
                TAU * j as f32 / 3.,
                1.84,
                0.018 * (1. - u) + 0.005,
                color * flash * 1.68,
            );
        }
        if i == 0 {
            b.circle(plane, radius * 0.96, 0.009, CYAN * flash);
            for j in 0..24 {
                let a = TAU * j as f32 / 24.;
                let mid = plane.point(a, radius);
                let stroke = 0.111 * (1. - u).powi(2);
                b.streak(mid, mid + plane.radial(a) * stroke, 0.013, HONEY * flash);
            }
        }
    }
    if surge > 0. {
        let glow = if t < CAST {
            act.caster.center
        } else {
            act.origin
        };
        b.halo(glow, 0.57, TEAL * surge * 0.29);
        b.glint(glow, 0.84, 0.46, PEARL * surge * 1.04);
    }
    let wisp = pulse(t, 2.46, 2.83, 3.24, 4.41);
    if wisp > 0. {
        let palm = act.caster.hands[0].shift(0.02, 0.088, 0.).p;
        b.halo(palm, 0.126, CYAN * 0.36 * wisp);
        for i in 0..38 {
            let u = (hash(i) + t * 0.59).fract();
            let dir = vec3(
                hash(i * 3) * 0.39,
                0.23 + hash(i + 711) * 0.23,
                hash(i + 1241) * 0.44 - 0.22,
            );
            let p = palm + dir * u;
            b.sprite(
                p,
                0.012 + 0.009 * hash(i + 312),
                TEAL * wisp * (PI * u).sin(),
            );
        }
    }
}

fn compass(b: &mut Brush, dial: Plane, r: f32, t: f32, energy: f32, surge: f32) {
    let e = energy * (0.84 + 0.24 * surge);
    let light = CYAN * e;
    b.circle(dial, r * 0.892, 0.012, light * 0.97);
    b.circle(dial, r * 0.727, 0.006, TEAL * e);
    b.circle(dial, r * 0.735, 0.037, SKY * e * 0.45);
    b.circle(dial, r * 1.036, 0.008, TEAL * e);
    for j in 0..8 {
        let a = TAU * j as f32 / 8.;
        let tip = dial.point(a, r);
        let n = dial.radial(a);
        let u = dial.radial(a + FRAC_PI_2);
        b.crescent(dial, r, a + 0.085, 0.615, 0.017, HONEY * e);
        b.crescent(dial, r * 1.06, a + 0.07, 0.621, 0.046, TEAL * e * 0.49);
        b.diamond(tip, n * (r * 0.137), u * (r * 0.075), 0.009, light * 1.45);
        b.halo(tip, 0.155, TEAL * e * 0.47);
        b.sprite(tip, 0.027, HONEY * e * 2.);
        for k in 0..5 {
            let angle = a + 0.156 + 0.119 * k as f32;
            b.strand(
                dial.point(angle, r * 0.923),
                dial.point(angle, r * 0.965),
                0.012,
                light,
            );
        }
    }
    let turning = dial.spin(-t * 0.41);
    for k in 0..6 {
        let a = k as f32 * TAU / 6.;
        let tip = turning.point(a, r * 0.899);
        let c = SKY.lerp(TEAL, 0.51) * e;
        for sign in [-1., 1.] {
            let p = turning.point(a + sign * 0.44, r * 0.434);
            b.strand(p, tip, 0.010, c);
            b.strand(
                p,
                turning.point(a + sign * 0.53, r * 0.151),
                0.008,
                c * 0.74,
            );
        }
    }
}

fn astrolabe(b: &mut Brush, dial: Plane, r: f32, t: f32, fade: f32) {
    let f = fade * (0.71 + 0.15 * (5.3 * t).sin());
    let outer = dial.spin(t * 0.296);
    let inner = dial.spin(-t * 0.451);
    b.halo(dial.p, 1.36, BLUE * f * 0.132);
    b.circle(outer, r * 0.877, 0.006, SKY * f * 0.77);
    b.circle(outer, r * 0.897, 0.004, TEAL * f * 0.87);
    for i in 0..8 {
        let a = i as f32 * TAU / 8.;
        let crest = outer.point(a, r);
        let long = outer.radial(a);
        let cross = outer.radial(a + FRAC_PI_2);
        b.crescent(outer, r, a + 0.067, 0.648, 0.009, TEAL * f * 1.72);
        b.crescent(outer, r * 1.055, a + 0.124, 0.52, 0.004, CYAN * f * 0.86);
        b.diamond(
            crest,
            long * (0.094 * r),
            cross * (0.042 * r),
            0.005,
            HONEY * f * 1.11,
        );
        if i % 2 == 0 {
            b.strand(
                crest - long * (0.136 * r),
                crest + long * (0.188 * r),
                0.004,
                HONEY * f,
            );
            b.glint(crest, 0.084, 0.126, HONEY * f * 1.74);
        }
        for j in 0..4 {
            let angle = a + 0.182 + 0.133 * j as f32;
            let ray = outer.radial(angle);
            let p = outer.point(angle, r * 0.948);
            b.strand(
                p - ray * (0.015 * r),
                p + ray * (0.015 * r),
                0.0055,
                TEAL * f,
            );
        }
        let c = inner.point(a, r * 0.874);
        b.strand(
            c,
            inner.point(a + TAU * 3. / 8., r * 0.874),
            0.004,
            SKY * f * 0.84,
        );
        b.halo(c, 0.043, CYAN * f * 1.18);
    }
    for k in 0..3 {
        let a = k as f32 * TAU / 3.;
        b.crescent(inner, r * 0.657, a, 1.741, 0.012, HONEY * f * 0.82);
    }
}

fn streams(act: &Performance, b: &mut Brush, base: Vec3, rising: f32) {
    let t = act.t;
    let orb = act.caster.center;
    let n = ease(t, 0.28, 1.39);
    for k in 0..4 {
        let phi = k as f32 * FRAC_PI_2;
        let f = |u: f32| {
            let a = phi + u * 4.89 - t * 2.01;
            let radius = 0.74 * (1. - u.powf(1.62)) + 0.10;
            let p = base.lerp(orb, u * u * (2. - u));
            vec3(
                p.x + radius * a.cos(),
                base.y + (orb.y - base.y) * u,
                p.z + radius * a.sin(),
            )
        };
        let c = if k % 3 == 0 {
            HONEY
        } else if k == 1 {
            SKY
        } else {
            TEAL
        };
        b.curve(65, |u| {
            let u = u * n;
            let ribbon = (u * PI).sin().max(0.);
            let l = (a_cos(t * 5.9 - u * 8. + phi) * 0.86 + 0.14) * rising;
            Ink::new(
                f(u),
                0.007 + 0.026 * ribbon * l,
                c * (0.08 + l * 0.79) * ribbon * rising,
            )
        });
        let bud = (t * 0.54 + k as f32 * 0.247).fract();
        let w = (bud * PI).sin() * rising;
        b.sprite(f(bud), 0.039, c * (1.69 * w));
        b.curve(18, |a| {
            let u = (bud - (1. - a) * 0.19).max(0.);
            Ink::new(f(u), 0.012, c * w * a * 1.21)
        });
    }
}

fn a_cos(a: f32) -> f32 {
    0.5 + 0.5 * a.cos()
}

fn charge(act: &Performance, b: &mut Brush, m: &mut Solids) {
    let t = act.t;
    let f = act.charge;
    let p = act.caster.center;
    let pulse = (t * 12.68).sin();
    let radius = f * (0.111 + 0.038 * ease(t, 1., 1.99) + 0.006 * pulse);
    let crystal = Frame::at(p).y(t * 2.7).z(0.167);
    if radius > 0.001 {
        m.add(
            Shape::Gem,
            crystal,
            vec3(0.40, 0.73, 0.40) * radius,
            Surface::light(CYAN * 2.45),
        );
    }
    b.halo(p, radius * 3.7, SKY * 0.35 * f);
    b.halo(p, radius * 2.12, TEAL * 0.43 * f);
    b.glint(p, radius * 2.43, radius * 2.91, PEARL * f * 1.28);
    for j in 0..3 {
        let tilt = Frame::at(p)
            .y(t * 1.73 + j as f32 * TAU / 3.)
            .x(0.79 + 0.32 * (t * 2.1).sin());
        let plane = Plane::new(p, tilt.q * Vec3::X, tilt.q * Vec3::Z);
        let r = radius * (1. + j as f32 * 0.153);
        let phase = t * 3.13 + j as f32;
        let c = if j == 0 { HONEY } else { CYAN };
        b.crescent(plane, r, phase, 5.72, 0.010, c * f * 1.58);
        b.sprite(plane.point(phase, r), 0.031, HONEY * f * 1.57);
    }
    for i in 0u32..89 {
        let h = |n: u32| hash(i * 7 + n);
        let u = (t * (0.56 + 0.37 * h(1)) + h(2)).fract();
        let a = TAU * h(3) + u * 3.52;
        let d = vec3(a.cos(), h(4) * 2. - 1., a.sin()).normalize();
        let r = radius * (0.54 + 0.75 * h(5)) + (1. - u).powi(2) * (0.23 + 0.34 * h(6));
        let q = p + d * r;
        let c = if i % 3 == 0 { HONEY } else { CYAN };
        let fade = f * (u * PI).sin();
        b.sprite(q, 0.012 + 0.013 * h(0), c * fade);
        if i % 5 == 0 {
            b.streak(q + d * (1. - u) * 0.109, q, 0.011, c * fade);
        }
    }
}
