//! Compression at the shield, a secondary pulse into the chest, and delayed
//! ground rings. Spark trajectories include the first restitution bounce.
use crate::{brush::*, effects::Performance, timeline::*};
use glam::{Vec3, vec3};
use std::f32::consts::{PI, TAU};

pub fn draw(act: &Performance, b: &mut Brush) {
    let t = act.t;
    if !(CONTACT - 0.085..7.16).contains(&t) {
        return;
    }
    let p = act.barrier;
    let shield = Plane::new(p, vec3(0.462, 0., 0.887), vec3(-0.068, 0.997, 0.036));
    if t < BREAK + 0.227 {
        contact(act, b, shield);
    }
    if t < BREAK - 0.037 {
        return;
    }
    let recoil = t - BREAK;
    let wave = pulse(recoil, -0.037, 0.031, 0.049, 0.302);
    let color = CYAN.lerp(HONEY, 0.34);
    if wave > 0. {
        b.glint(p, 1.156, 0.792, color * 2.08 * wave);
        b.halo(p, 0.688, AMBER * (wave * 0.38));
        b.halo(p, 0.281, PEARL * wave);
    }
    let hit = act.enemy.chest.shift(0.115, 0.238, 0.).p;
    burst(act, b, hit, shield);
    embers(act, b, hit);
    aftershock(act, b);
    falling_light(act, b);
}

fn contact(act: &Performance, b: &mut Brush, plane: Plane) {
    let age = act.t - CONTACT;
    let p = plane.p;
    let f = pulse(age, -0.074, 0.025, 0.059, 0.310);
    let gathering = pulse(age, -0.065, 0.051, 0.445, 0.593);
    let radius = 0.146 + age.max(0.) * 0.199;
    b.halo(p, 0.574, CYAN * (0.321 * f + 0.209 * gathering));
    b.halo(p, 0.247, TEAL * (0.87 * gathering));
    b.glint(p, 0.802, 0.549, PEARL * (1.67 * f + 0.19 * gathering));
    b.glint(p, 0.317, 0.366, CYAN * gathering);
    if age > 0. {
        for i in 0..4 {
            let a = i as f32 * TAU * 0.25 + act.t * 7.49;
            b.crescent(plane, radius, a, 1.248, 0.017, TEAL * 1.84 * gathering);
            b.crescent(
                plane,
                radius * 1.306,
                a + 0.471,
                1.031,
                0.007,
                CYAN * 0.87 * gathering,
            );
            b.crescent(plane, age * 2.449, a + 0.53, 1.251, 0.016, SKY * f * 1.47);
        }
        for i in 0u32..65 {
            let h = |n: u32| hash(i * 7 + n);
            let elapsed = age - h(0) * 0.069;
            let life = 0.137 + 0.31 * h(1);
            if !(0.0..life).contains(&elapsed) {
                continue;
            }
            let a = h(2) * TAU;
            let dir = vec3(-0.84 * h(3) - 0.013, a.sin(), a.cos());
            let u = elapsed / life;
            let radial = 0.168 + 0.599 * h(4);
            let to = p + dir * radial * (1. - (1. - u).powi(2)) - Vec3::Y * (0.19 * u * u);
            let from = to - dir * (1. - u) * 0.179;
            let c = if i % 3 == 0 { HONEY } else { CYAN };
            b.streak(from, to, 0.006 + h(5) * 0.012, c * (1. - u) * 1.49);
            b.sprite(to, 0.011 + h(6) * 0.018, c * (1. - u));
        }
    }
}

fn burst(act: &Performance, b: &mut Brush, hit: Vec3, plane: Plane) {
    let age = act.t - BREAK;
    if age > 1.023 {
        return;
    }
    let p = act.barrier;
    let direct = pulse(age, 0., 0.086, 0.137, 0.482);
    let pulse_at_chest = pulse(age, 0.077, 0.142, 0.163, 0.49);
    let front = ease(age, 0., 0.143);
    let head = p.lerp(hit, front);
    if direct > 0. {
        let width = 0.129 + 0.064 * direct;
        b.halo(head, 0.483, SKY * direct * 0.67);
        b.halo(head, 0.239, TEAL * direct * 0.92);
        b.glint(head, 0.493, 0.418, CYAN * 2.17 * direct);
        b.streak(p, head, width, CYAN * direct * 1.32);
        for i in 0..6 {
            let a = TAU * i as f32 / 6. + age * 7.437;
            let c = if i % 2 == 0 { TEAL } else { SKY };
            b.curve(24, |q| {
                let r = (q * PI).sin().max(0.);
                let offset = plane.radial(a + q * 2.99) * r * 0.154;
                Ink::new(p.lerp(head, q) + offset, 0.012 + 0.037 * r, c * direct)
            });
        }
    }
    b.glint(hit, 0.856, 0.43, HONEY * pulse_at_chest * 1.36);
    // Detached rings deform away from the broken shield along its normal.
    for j in 0..2 {
        let delay = 0.107 * j as f32;
        let u = ramp(age - delay, 0., 0.76);
        let strength = pulse(age - delay, 0., 0.075, 0.128, 0.719);
        if strength <= 0. {
            continue;
        }
        let center = plane.p + vec3(0.37 * u, 0.01, 0.);
        let disk = Plane::new(center, plane.u, plane.v);
        let r = 0.13 + (1. - (1. - u).powi(3)) * (0.89 + 0.13 * j as f32);
        let c = if j == 0 { TEAL } else { AMBER };
        for k in 0..6 {
            let a = k as f32 * TAU / 6. + age;
            b.crescent(
                disk,
                r,
                a,
                0.866,
                0.011 + 0.011 * (1. - u),
                c * strength * 1.35,
            );
            b.crescent(disk, r * 0.96, a + 0.12, 0.68, 0.042, c * strength * 0.27);
        }
    }
    // Curved lobes fan from the impact and twist through depth. Continued
    // growth comes with a narrowing base, instead of fading the whole burst.
    for i in 0u32..15 {
        let angle = TAU * (i as f32 + 0.33 * hash(i + 105)) / 15.;
        let seed = hash(i + 921);
        let wind = hash(i * 38 + 4) * 2. - 1.;
        let elapsed = age - 0.028 - seed * 0.083;
        let u = ramp(elapsed, 0., 0.508 + seed * 0.268);
        let power = pulse(u, 0., 0.067, 0.212, 1.);
        if power <= 0. {
            continue;
        }
        let first = u.powf(1.11);
        let last = 1. - (1. - u).powi(4);
        let c = if i % 5 == 0 {
            HONEY
        } else if i % 2 == 0 {
            TEAL
        } else {
            SKY
        };
        let len = 0.56 + 0.71 * hash(i + 1301);
        let ribbon = |q: f32| {
            let amount = first + (last - first) * q;
            let a = angle + 0.41 * wind * amount;
            let radial = vec3(wind * 0.57 + 0.29, a.sin(), a.cos());
            let lift = Vec3::Y * (0.326 * amount - 0.57 * amount * amount);
            let p = p + len * radial * amount + lift;
            let taper = (q * PI).sin().max(0.).sqrt() * (1. - u * 0.74);
            Ink::new(
                p,
                (0.031 + 0.043 * seed) * taper,
                c * power * (0.26 + q * 0.61),
            )
        };
        b.curve(27, ribbon);
        b.curve(27, |q| {
            let mut v = ribbon(q);
            v.width *= 0.187;
            v.color *= 1.49;
            v
        });
        b.sprite(ribbon(1.).p, 0.028, c * power * 1.86);
    }
}

fn embers(act: &Performance, b: &mut Brush, hit: Vec3) {
    let age = act.t - BREAK;
    if age <= 0. || age >= 2.207 {
        return;
    }
    for i in 0u32..239 {
        let h = |n: u32| hash(i * 9 + n + 17);
        let delay = h(1) * 0.132;
        let t = age - delay;
        let life = 0.417 + h(2) * 1.50;
        if !(0.0..life).contains(&t) {
            continue;
        }
        let a = TAU * h(3);
        let power = (1. - t / life).powf(1.51);
        let dir = vec3(0.55 + a.cos(), h(5) * 2.27 - 0.816, a.sin());
        let v = dir * (0.49 + h(4) * 2.016);
        let k = 3.06 + 1.16 * h(8);
        let origin = act.barrier;
        let ground = (v.y + (v.y * v.y + 4. * k * (origin.y - 0.014)).sqrt()) / (2. * k);
        let at = |dt: f32| {
            if dt < ground {
                origin + v * dt - Vec3::Y * k * dt * dt
            } else {
                let rest = dt - ground;
                let deflection = (2. * k * ground - v.y) * 0.243;
                let h = 0.014 + (rest * deflection - k * rest * rest).max(0.);
                let d = ground + rest * 0.46;
                vec3(origin.x + v.x * d, h, origin.z + v.z * d)
            }
        };
        let p = at(t);
        if p.x * p.x + p.z * p.z > 11.95 && p.y < 0.18 {
            continue;
        }
        let c = if i % 5 < 2 {
            TEAL
        } else if i % 5 == 2 {
            HONEY
        } else {
            AMBER
        };
        let size = 0.012 + 0.016 * h(7);
        b.sprite(p, size, c * (1.15 + 0.98 * h(6)) * power);
        if t < ground {
            let q = at((t - 0.095 * power).max(0.));
            b.streak(q, p, size * 0.59, c * power);
        } else if t - ground < 0.105 {
            b.halo(p, 0.056, c * power);
        }
        if i % 17 == 0 {
            b.glint(p, 0.146, 0.092, c * power);
        }
    }
    let sting = pulse(age, 0.144, 0.31, 0.366, 1.84);
    b.halo(hit, 0.239, RED * 0.394 * sting);
    b.glint(hit, 0.187, 0.248, AMBER * sting);
    for i in 0u32..33 {
        let u = (hash(i + 66) + age * 0.813).fract();
        let drift = vec3(
            hash(i * 67) * 0.42 - 0.28,
            0.42 + 0.29 * hash(i + 991),
            hash(i * 41) * 0.64 - 0.32,
        );
        let p = hit + drift * u;
        b.halo(p, 0.008 + 0.017 * hash(i * 911), AMBER * sting * (1. - u));
    }
}

fn aftershock(act: &Performance, b: &mut Brush) {
    let age = act.t - BREAK;
    let center = act.enemy.root.p + Vec3::Y * 0.023 - Vec3::X * 0.056;
    if !(0.115..1.53).contains(&age) {
        return;
    }
    for i in 0..3 {
        let elapsed = age - 0.115 - 0.096 * i as f32;
        let u = ramp(elapsed, 0., 1.023);
        let f = pulse(u, 0., 0.09, 0.189, 0.898);
        if f <= 0. {
            continue;
        }
        let r = 0.082 + (1. - (1. - u).powi(3)) * (1.589 - 0.183 * i as f32);
        let plane = Plane::floor(center).spin(i as f32 + age * 0.875);
        let c = if i == 1 { CYAN } else { AMBER };
        for j in 0..8 {
            let a = j as f32 * TAU / 8.;
            b.crescent(plane, r, a, 0.788, 0.029, c * f * 1.32);
            b.crescent(plane, r - 0.059, a + 0.108, 0.64, 0.076, c * f * 0.26);
        }
    }
    for i in 0u32..89 {
        let seed = |n: u32| hash(i * 4 + n);
        let delayed = age - 0.284 - seed(1) * 0.18;
        let u = ramp(delayed, 0., 0.52 + seed(2) * 0.457);
        let f = pulse(u, 0., 0.069, 0.115, 0.965);
        if f <= 0. {
            continue;
        }
        let dir = Plane::floor(center).radial(TAU * seed(0));
        let point = center + dir * (0.691 + 0.295 * seed(1) + 0.548 * u);
        let to = point + Vec3::Y * (0.011 + 0.442 * (u * PI).sin() * seed(3));
        let c = AMBER.lerp(HONEY, seed(2));
        b.halo(point, 0.126, c * f * 0.049);
        b.sprite(to, 0.012 + 0.015 * seed(1), c * f);
        b.streak(point, to, 0.003 + 0.016 * seed(3), RED * f * 0.43);
    }
}

fn falling_light(act: &Performance, b: &mut Brush) {
    let age = act.t - BREAK;
    for i in 0u32..21 {
        let seed = |n: u32| hash(i * 9 + n);
        let life = 1.28 + seed(1) * 1.47;
        let u = (age - 0.083 * seed(5)) / life;
        if !(0.0..1.).contains(&u) {
            continue;
        }
        let fade = pulse(u, 0., 0.154, 0.68, 1.);
        let phase = TAU * seed(0);
        let a = phase + u * 11.304;
        let travel = 1. - (1. - u).powi(3);
        let height = act.barrier.y * (1. - u * u) + seed(4) * 0.69 * (u * PI).sin();
        let p = vec3(act.barrier.x, height, act.barrier.z)
            + vec3((phase.cos() * 1.79) + 0.436, 0., phase.sin() * 1.32) * travel
            + vec3(a.cos() * 0.153, a.sin() * 0.128, a.sin() * 0.123) * fade;
        let axis = vec3(a.cos(), -0.4 + 0.68 * (a * 1.12).sin(), a.sin()).normalize();
        let size = 0.048 + 0.054 * seed(2);
        let tall = axis * size;
        let across = vec3(-a.sin(), 0., a.cos());
        let width = across * (a * 1.61).cos() + axis.cross(across) * (a * 1.61).sin();
        let wide = width * size * 0.223;
        let bend = axis.cross(width) * size * 0.22;
        let c = if i % 4 == 0 { HONEY } else { CYAN };
        let base = p - tall;
        let tip = p + tall + bend;
        let mid = p + 0.03 * tall;
        for sign in [-1., 1.] {
            let q = p + wide * sign;
            let hue = if sign > 0. { c } else { SKY };
            b.face(base, q, mid, hue * 0.43 * fade, 0.23 * fade);
            b.face(tip, q, mid, hue * 0.73 * fade, 0.29 * fade);
            b.strand(tip, q, 0.0029, hue * fade * 0.91);
        }
        b.strand(base, mid, 0.0039, c * fade);
        b.strand(mid, tip, 0.0031, c * fade);
        b.halo(p, 0.139, SKY * fade * 0.093);
        if i % 3 == 0 {
            b.glint(p, 0.088, 0.125, c * fade * 0.42);
        }
    }
}
