//! A six-sided, shallowly curved buckler assembled at the defender's palm.
//! The same panes that make the shield tumble away when the seal fractures.
use crate::{brush::*, effects::Performance, mesh::Solids, timeline::*};
use glam::{Quat, Vec2, Vec3, vec3};
use std::f32::consts::{FRAC_PI_2, PI, TAU};

struct Shield {
    plane: Plane,
    normal: Vec3,
    radius: f32,
}
impl Shield {
    fn new(act: &Performance) -> Self {
        let t = act.t.min(BREAK);
        let yaw = 0.48 + 0.57 * (1. - ease(t, 2.60, 3.42));
        let u = vec3(yaw.sin(), 0., yaw.cos());
        let v = vec3(-0.067, 1., 0.044).normalize();
        let normal = u.cross(v).normalize();
        let plane = Plane::new(act.barrier, u, v * 1.146);
        let radius = 0.084 + 0.475 * ease(t, 2.58, 3.26) + 0.017 * (t * 8.).sin()
            - 0.061 * pulse(t, CONTACT, CONTACT + 0.079, CONTACT + 0.083, BREAK);
        Self {
            plane,
            normal,
            radius,
        }
    }
    fn point(&self, q: Vec2) -> Vec3 {
        let p = self.plane;
        let sag = q.length_squared() * 0.319;
        p.p + self.radius * (p.u * q.x + p.v * q.y - self.normal * sag)
    }
    fn radial(&self, angle: f32, r: f32) -> Vec3 {
        self.point(Vec2::from_angle(angle) * r)
    }
}

pub fn draw(act: &Performance, b: &mut Brush, _m: &mut Solids) {
    let t = act.t;
    if !(2.37..5.64).contains(&t) {
        return;
    }
    foot_seal(act, b);
    let plate = Shield::new(act);
    let hit = pulse(
        t,
        CONTACT - 0.044,
        CONTACT + 0.049,
        CONTACT + 0.052,
        CONTACT + 0.301,
    );
    let tension = pulse(t, CONTACT + 0.02, CONTACT + 0.174, BREAK, BREAK + 0.16);
    let strength = act.ward;
    // The cells use shared barycentric boundaries until they break loose.
    for sector in 0..6 {
        let a = FRAC_PI_2 + sector as f32 * TAU / 6.;
        let x = Vec2::from_angle(a) / 3.;
        let y = Vec2::from_angle(a + TAU / 6.) / 3.;
        let mut id = sector * 9;
        for i in 0..3 {
            for j in 0..3 - i {
                let p = x * i as f32 + y * j as f32;
                cell(b, act, &plate, id, [p, p + x, p + y]);
                id += 1;
                if i + j < 2 {
                    cell(b, act, &plate, id, [p + x, p + y, p + x + y]);
                    id += 1;
                }
            }
        }
    }
    if strength <= 0. {
        return;
    }
    let alpha = strength * (1. - ease(t, BREAK, BREAK + 0.087));
    let radiance = alpha * (0.57 + hit * 0.93 + 0.32 * tension);
    let heart = act.barrier;
    b.halo(heart, 0.63, RED * 0.132 * alpha);
    b.glint(heart, 0.179, 0.304, HONEY * 0.83 * radiance);
    for i in 0..6 {
        let a = FRAC_PI_2 + i as f32 * TAU / 6.;
        let next = a + TAU / 6.;
        let middle = a + PI / 6.;
        let left = plate.radial(a, 1.);
        let right = plate.radial(next, 1.);
        let corner = plate.radial(a, 1.148);
        let tint = RED.lerp(HONEY, 0.23 + 0.38 * hit);
        b.strand(left, right, 0.049, RED * 0.71 * radiance);
        b.strand(left, right, 0.011, HONEY * 1.39 * radiance);
        b.strand(
            plate.radial(a, 0.891),
            plate.radial(next, 0.891),
            0.006,
            tint * 1.33 * radiance,
        );
        b.strand(
            plate.radial(a, 0.485),
            plate.radial(next, 0.485),
            0.007,
            AMBER * 0.97 * radiance,
        );
        b.strand(
            plate.radial(a, 0.255),
            plate.radial(next, 0.255),
            0.005,
            HONEY * radiance,
        );
        let mid = plate.radial(middle, 0.51);
        for sign in [-1., 1.] {
            let p = plate.radial(a + sign * 0.098, 0.881);
            b.strand(p, corner, 0.009, AMBER * 1.2 * radiance);
            b.strand(p, plate.radial(a, 0.735), 0.006, HONEY * radiance);
            let q = plate.radial(middle + sign * 0.156, 0.692);
            b.strand(mid, q, 0.008, AMBER * radiance);
        }
        b.sprite(left, 0.043, HONEY * 1.36 * radiance);
        b.glint(left, 0.13, 0.184, AMBER * 0.65 * radiance);
        for j in 0..5 {
            let mid = left.lerp(right, 0.228 + 0.139 * j as f32);
            b.strand(mid, mid.lerp(heart, 0.067), 0.006, HONEY * radiance);
        }
    }
    if tension > 0. {
        for i in 0..7 {
            let start = TAU * i as f32 / 7.;
            let count = 10;
            let mut p = heart;
            for k in 1..=count {
                let h = hash(i * 17 + k + 81);
                let u = k as f32 / count as f32;
                let a = start + (h - 0.5) * 0.37;
                let radius = u * 0.82 * ease(t, CONTACT + 0.014, CONTACT + 0.275);
                let q = plate.radial(a, radius);
                let f = tension * (1.28 - u);
                b.strand(p, q, 0.014 * f, AMBER * f);
                b.strand(p, q, 0.005 * f, PEARL * f);
                if k % 3 == 0 {
                    b.streak(plate.radial(a + 0.297, radius + 0.15), p, 0.009, HONEY * f);
                }
                p = q;
            }
        }
    }
    for i in 0u32..67 {
        let age = (hash(i * 7) + 0.91 * t).fract();
        let a = TAU * hash(i * 9) + age * 1.31;
        let q = plate.radial(a, 1.11 + 0.32 * age);
        let p = q - (1. - age) * plate.normal * 0.108;
        let f = alpha * (PI * age).sin();
        b.sprite(p, 0.011 + hash(i * 71) * 0.012, AMBER * f * 0.89);
    }
}

fn cell(b: &mut Brush, act: &Performance, plate: &Shield, id: u32, uv: [Vec2; 3]) {
    let seed = |n: u32| hash(id * 13 + n);
    let t = act.t;
    let center = (uv[0] + uv[1] + uv[2]) / 3.;
    let d = center.length();
    let birth = 2.58 + d * 0.286;
    let age = t - BREAK - 0.038 * d - 0.037 * seed(4);
    let life = 0.62 + 0.69 * seed(1);
    if t < birth || age >= life {
        return;
    }
    let dist = (d - (t - CONTACT) * 3.19).abs();
    let ripple = 1. - ease(dist, 0.043, 0.29);
    let gather = ease(t, birth, birth + 0.204);
    let tumble = age.max(0.);
    let fade = gather * (1. - ease(tumble, life * 0.28, life));
    let p = plate.point(center);
    let axis = vec3(seed(1) - 0.5, seed(2) - 0.5, seed(3) - 0.5).normalize();
    let spin = Quat::from_axis_angle(axis, (1. - gather) * 1.06 + tumble * (2.3 + 8.46 * seed(5)));
    let heading = (p - act.barrier).normalize_or_zero();
    let force = heading * (0.7 + 1.71 * seed(9))
        + vec3(seed(7) * 2.85 - 0.91, 0.71 + seed(4), seed(6) * 1.46 - 0.73);
    let shift = force * tumble - Vec3::Y * (3.76 * tumble * tumble)
        + plate.normal * ((1. - gather) * (-0.13) + 0.038 * ripple);
    let size = (0.31 + 0.69 * gather)
        * (1. - 0.74 * ease(tumble, 0., life))
        * (1. - 0.42 * ease(tumble, 0., 0.168) * seed(5));
    let [a, c, e] = uv.map(|q| p + spin * (plate.point(q) - p) * size + shift);
    let hue = ROSE.lerp(AMBER, seed(8) * 0.88);
    let broken = ease(age, 0., 0.059);
    let flash = act.burst * 0.143;
    let tint = hue * fade * (0.049 + 0.041 * seed(7) + 0.095 * ripple + 0.16 * broken + flash);
    b.face(a, c, e, tint, fade * (0.162 + 0.13 * broken));
    let edge = (0.072 + 0.37 * ripple + 0.39 * broken + flash) * fade;
    for (p, q) in [(a, c), (c, e), (e, a)] {
        b.strand(p, q, 0.004 + 0.003 * broken, AMBER * edge);
    }
    if broken > 0. {
        b.strand(a, c, 0.004, HONEY * broken * fade);
        b.sprite(a, 0.026, hue * broken * fade);
    }
}

fn foot_seal(act: &Performance, b: &mut Brush) {
    let t = act.t;
    let f = pulse(t, 2.37, 3.15, BREAK + 0.058, 5.61);
    if f <= 0. {
        return;
    }
    let p = act.enemy.root.p + Vec3::Y * 0.013;
    let dial = Plane::floor(p).spin(-t * 0.347);
    let r = 0.51 + 0.219 * f + 0.26 * act.burst;
    for i in 0..6 {
        let a = TAU * i as f32 / 6.;
        b.crescent(dial, r, a + 0.076, 0.89, 0.017, AMBER * f * 0.81);
        b.crescent(dial, r * 1.076, a + 0.30, 0.563, 0.052, ROSE * f * 0.47);
        let outer = dial.point(a, r * 1.128);
        for sign in [-1., 1.] {
            let inner = dial.point(a + sign * 0.208, r * 0.813);
            b.strand(outer, inner, 0.008, RED * f);
        }
        b.halo(outer, 0.047, HONEY * f);
    }
    b.circle(dial, r * 0.904, 0.008, RED * f * 0.73);
    for i in 0u32..42 {
        let u = (hash(i * 23) + t * 0.46).fract();
        let p =
            dial.point(hash(i + 15) * TAU, r * 0.93) + Vec3::Y * (u * (0.26 + hash(i * 81) * 0.41));
        b.sprite(
            p,
            0.012 + hash(i * 85) * 0.009,
            AMBER * f * (u * PI).sin() * 0.84,
        );
    }
}
