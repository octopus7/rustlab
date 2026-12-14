//! The two figures are assemblies of turned wood, brass sockets and pins.
//! There is no joint hierarchy or skinning. Each part keeps its own shape.
use crate::{
    book::{Motion, sample},
    mesh::*,
};
use glam::{Vec3, vec3};
use std::f32::consts::{FRAC_PI_2, PI, TAU};

pub const HOME: f32 = 1.32;
const UPPER: f32 = 0.321;
const LOWER: f32 = 0.288;
const THIGH: f32 = 0.449;
const SHIN: f32 = 0.435;

#[derive(Clone, Copy)]
pub struct Trim {
    pub wood: Surface,
    facets: bool,
    joint: Surface,
    pub lacquer: Surface,
    pub jewel: Surface,
}

const MAPLE: Trim = Trim {
    facets: false,
    wood: Surface::wood(vec3(0.76, 0.44, 0.19)),
    joint: Surface::wood(vec3(0.35, 0.16, 0.059)),
    lacquer: Surface::enamel(vec3(0.014, 0.185, 0.197)),
    jewel: Surface::light(vec3(0.10, 3.0, 3.25)),
};
const CHERRY: Trim = Trim {
    facets: true,
    wood: Surface::wood(vec3(0.50, 0.195, 0.079)),
    joint: Surface::wood(vec3(0.242, 0.084, 0.033)),
    lacquer: Surface::enamel(vec3(0.337, 0.023, 0.039)),
    jewel: Surface::light(vec3(3.5, 0.25, 0.080)),
};

#[derive(Clone, Copy)]
pub struct Pose {
    pub caster: bool,
    pub trim: Trim,
    pub hip: Frame,
    pub chest: Frame,
    pub head: Frame,
    pub feet: [Frame; 2],
    pub shoulders: [Frame; 2],
    pub hands: [Frame; 2],
    pub knees: [Vec3; 2],
    pub elbows: [Vec3; 2],
    pub curl: [f32; 2],
    pub center: Vec3,
    pub root: Frame,
}

// The hinge lies on the circle where the two rigid pieces can meet. The
// plane is chosen independently for each elbow and knee, with no simulation.
fn hinge(a: Vec3, b: Vec3, pole: Vec3, l: f32, r: f32) -> Vec3 {
    let d = a.distance(b);
    let axis = (b - a) / d;
    let off = (pole - axis * axis.dot(pole)).normalize();
    let u = (d * d + l * l - r * r) / (2. * d);
    a + axis * u + off * (l * l - u * u).max(0.).sqrt()
}

impl Pose {
    pub fn new(t: f32, caster: bool, m: &Motion, duration: f32) -> Self {
        let s = if caster { 1. } else { -1. };
        let root = Frame::at(vec3(-s * HOME, 0., s * 0.045)).y(if caster { 0. } else { PI });
        let dirs = [-s, s]; // leading hand, trailing hand
        let breathe = (t * TAU * 2. / duration + 1.3 * s).sin();
        let [_, step, dip, twist, lean, roll, nod] = sample(&m.body, t);
        let hip = root
            .shift(step, 0.909 + 0.008 * breathe - dip, 0.)
            .y(-s * 0.47 + 0.22 * (twist + 0.47 * s));
        let chest = root
            .shift(step, hip.p.y + 0.143, 0.)
            .z(-lean)
            .x(roll)
            .shift(0., 0.062, 0.)
            .y(twist);
        let head = Frame::new(chest.shift(0., 0.396, 0.).p, root.q)
            .y(-0.145 * s + twist * 0.115)
            .z(-nod)
            .x(0.4 * roll)
            .shift(0.012, 0.141, 0.);
        let feet = dirs.map(|d| {
            let front = d == -s;
            root.shift(if front { 0.286 } else { -0.303 }, 0., d * 0.206)
                .y(if front { 0.13 * s } else { -0.88 * s })
        });
        let shoulders =
            dirs.map(|d| chest.shift(-0.004, 0.263, d * (if caster { 0.199 } else { 0.214 })));
        let knees = std::array::from_fn(|i| {
            let d = dirs[i];
            let a = hip.shift(0., -0.019, d * 0.111).p;
            let b = feet[i].shift(0., 0.096, 0.).p;
            let pole = root.q
                * vec3(
                    if i == 0 { 1. } else { 0.57 },
                    -0.01,
                    d * if i == 0 { 0.29 } else { 1.1 },
                );
            hinge(a, b, pole, THIGH, SHIN)
        });
        let mut hands = [Frame::default(); 2];
        let mut elbows = [Vec3::ZERO; 2];
        let mut curl = [0.; 2];
        for i in 0..2 {
            let track = if i == 0 { &m.leading } else { &m.trailing };
            let [_, x, y, z, fx, fy, fz, px, py, pz, bend] = sample(track, t);
            let a = shoulders[i].p;
            let end = root.pos(vec3(x, y, z));
            let rotation = if m.slerp {
                let key = track.partition_point(|key| key[0] <= t);
                let a = track[key.saturating_sub(1)];
                let b = track[key.min(track.len() - 1)];
                let orient = |key: [f32; 11]| {
                    Frame::axis(
                        Vec3::ZERO,
                        root.q * vec3(key[4], key[5], key[6]),
                        root.q * vec3(key[7], key[8], key[9]),
                    )
                    .q
                };
                let k = ((t - a[0]) / (b[0] - a[0]).max(0.0001)).clamp(0., 1.);
                orient(a).slerp(orient(b), k * k * (3. - 2. * k))
            } else {
                Frame::axis(
                    Vec3::ZERO,
                    root.q * vec3(fx, fy, fz),
                    root.q * vec3(px, py, pz),
                )
                .q
            };
            let pole = m.poles.map_or(vec3(-0.48, -0.92, dirs[i] * 0.91), |p| {
                Vec3::from_array(p[i])
            });
            // Keep the wrist strictly inside the reach of its two rigid pieces.
            let dir = end - a;
            let reach = UPPER + LOWER - 0.004;
            let length = dir.length();
            let extension = (length - (reach - 0.093)).max(0.);
            let softened = reach - 0.093 * (-extension / 0.093).exp();
            let wrist = a + dir.clamp_length(0.174, softened);
            let elbow = hinge(a, wrist, root.q * pole, UPPER, LOWER);
            elbows[i] = elbow;
            hands[i] = Frame::new(wrist, rotation);
            curl[i] = bend.max(0.035);
        }
        let center = hands[0].shift(0., 0.074, 0.).p;
        Self {
            caster,
            trim: if caster { MAPLE } else { CHERRY },
            root,
            hip,
            chest,
            head,
            feet,
            shoulders,
            hands,
            knees,
            elbows,
            curl,
            center,
        }
    }

    pub fn draw(&self, m: &mut Solids) {
        let trim = self.trim;
        let s = if self.caster { 1. } else { -1. };
        let chest = self.chest;
        m.add(Shape::Hip, self.hip, Vec3::ONE, trim.wood);
        let waist = self.hip.shift(0., 0.154, 0.);
        m.add(Shape::Sphere, waist, vec3(0.093, 0.102, 0.119), trim.joint);
        m.add(
            Shape::Chest,
            chest,
            vec3(
                if self.caster { 1. } else { 1.05 },
                1.,
                if self.caster { 1. } else { 1.085 },
            ),
            trim.wood,
        );
        for (y, w, h, paint) in [
            (0.079, 0.101, 0.048, trim.lacquer),
            (0.055, 0.104, 0.007, GOLD),
            (0.102, 0.098, 0.007, GOLD),
            (0.127, 0.092, 0.006, BRONZE),
        ] {
            m.add(
                Shape::Drum,
                self.hip.shift(0., y, 0.),
                vec3(w, h, w * 1.45),
                paint,
            );
        }
        rosette(
            m,
            self.hip.shift(0.107, 0.079, 0.).z(-FRAC_PI_2),
            0.036,
            trim,
        );
        // Small neck bearing and overlapping enamel gorget.
        let neck = chest.shift(0., 0.383, 0.);
        m.sphere(neck, 0.070, trim.joint);
        for (dy, rx, rz, h, mat) in [
            (-0.050, 0.105, 0.157, 0.009, GOLD),
            (-0.037, 0.101, 0.150, 0.023, trim.lacquer),
            (-0.022, 0.097, 0.137, 0.011, GOLD),
            (-0.008, 0.082, 0.103, 0.023, trim.lacquer),
        ] {
            m.add(Shape::Drum, neck.shift(0., dy, 0.), vec3(rx, h, rz), mat);
        }
        rosette(
            m,
            chest
                .shift(if self.caster { 0.131 } else { 0.138 }, 0.244, 0.)
                .z(-1.48),
            0.039,
            trim,
        );

        m.add(Shape::Head, self.head, Vec3::ONE, trim.wood);
        let band = self.head.shift(-0.004, 0.045, 0.);
        let border = if self.caster { 0.011 } else { 0.017 };
        for (y, h, mat) in [
            (-border, 0.004, GOLD),
            (0., 1.92 * border, trim.lacquer),
            (border, 0.004, GOLD),
        ] {
            m.add(
                Shape::Drum,
                band.shift(0., y, 0.),
                vec3(0.111 - y * 0.17, h, 0.098 - y * 0.15),
                mat,
            );
        }
        let crest = band.shift(0.111, 0., 0.);
        m.add(Shape::Gem, crest, vec3(0.015, 0.040, 0.019), GOLD);
        m.add(
            Shape::Gem,
            crest.shift(0.009, 0., 0.),
            vec3(0.011, 0.026, 0.011),
            trim.jewel,
        );
        for d in [-1., 1.] {
            let hinge = band.shift(-0.012, 0., 0.098 * d).x(FRAC_PI_2 * d);
            m.coin(hinge, 0.019, 0.009, GOLD);
            m.coin(hinge.shift(0., 0.005, 0.), 0.012, 0.005, STEEL);
            m.coin(hinge.shift(0., 0.009, 0.), 0.006, 0.003, trim.jewel);
            if self.caster {
                // Two swept brass quills match the spell's leading edges.
                for k in 0..2 {
                    let root = band.shift(-0.017, 0., d * 0.097);
                    let length = 0.104 - k as f32 * 0.017;
                    let direction =
                        self.head.q * vec3(-0.91, 0.54 - 0.31 * k as f32, 0.068 * d).normalize();
                    let quill = Frame::axis(
                        root.p + direction * (length * 0.464),
                        direction,
                        self.head.q * Vec3::Y,
                    );
                    m.add(Shape::Gem, quill, vec3(0.012, 0.52 * length, 0.007), GOLD);
                    let inset = Frame::new(quill.p + self.head.q * Vec3::Z * d * 0.004, quill.q);
                    m.add(
                        Shape::Gem,
                        inset,
                        vec3(0.007, 0.42 * length, 0.0046),
                        trim.lacquer,
                    );
                }
            }
        }
        for (i, d) in [-s, s].into_iter().enumerate() {
            let hip = self.hip.shift(0., -0.019, d * 0.111);
            let knee = self.knees[i];
            let ankle = self.feet[i].shift(0., 0.096, 0.);
            let lateral = self.root.q * Vec3::Z * d;
            let front = self.root.q * Vec3::X;
            let thigh = Frame::axis(hip.p, knee - hip.p, front);
            let shin = Frame::axis(knee, ankle.p - knee, front);
            let edge = self.root.q * (vec3(0.27, 0., d)).normalize();
            bearing(m, hip.p, lateral, 0.082, trim);
            bearing(m, knee, edge, 0.067, trim);
            bearing(m, ankle.p, lateral, 0.047, trim);
            m.add(Shape::Thigh, thigh, vec3(1., THIGH, 1.), trim.wood);
            m.add(Shape::Shin, shin, vec3(1., SHIN, 1.), trim.wood);
            m.add(Shape::Foot, self.feet[i], Vec3::ONE, trim.wood);
            m.add(
                Shape::Drum,
                thigh.shift(0., 0.382, 0.),
                vec3(0.067, 0.010, 0.063),
                BRONZE,
            );
            m.add(
                Shape::Drum,
                shin.shift(0., 0.055, 0.),
                vec3(0.066, 0.009, 0.060),
                BRONZE,
            );
            m.drum(shin.shift(-0.003, 0.357, 0.), 0.046, 0.040, trim.lacquer);
            m.drum(shin.shift(-0.003, 0.336, 0.), 0.048, 0.007, GOLD);
            m.drum(shin.shift(-0.001, 0.379, 0.), 0.0445, 0.007, GOLD);
            let shoulder = self.shoulders[i];
            let elbow = self.elbows[i];
            let wrist = self.hands[i];
            let upper = Frame::axis(shoulder.p, elbow - shoulder.p, front);
            let lower = Frame::axis(elbow, wrist.p - elbow, front);
            let shaft = self.chest.q * Vec3::Z * d;
            let outward = upper.q * Vec3::Y;
            let lift = shaft.dot(outward).max(0.);
            let spindle = (shaft - lift * outward + Vec3::Y * lift * 0.28).normalize();
            bearing(m, shoulder.p, spindle, 0.087, trim);
            bearing(m, elbow, lateral, 0.056, trim);
            m.sphere(wrist, 0.038, trim.joint);
            let cap = Frame::axis(shoulder.p, spindle, front);
            let shoulder_scale = if self.caster { 0.90 } else { 1.1 };
            if self.caster {
                m.add(
                    Shape::Jaw,
                    cap.shift(0., 0.054, 0.),
                    vec3(0.084 * shoulder_scale, 0.058, 0.084 * shoulder_scale),
                    trim.lacquer,
                );
                m.drum(
                    cap.shift(0., 0.072, 0.),
                    0.077 * shoulder_scale,
                    0.009,
                    GOLD,
                );
            } else {
                // The defender's shield motif repeats at the shoulder.
                for (y, r, h, mat) in [
                    (0.031, 0.106, 0.028, BRONZE),
                    (0.048, 0.105, 0.013, GOLD),
                    (0.063, 0.099, 0.039, trim.lacquer),
                    (0.082, 0.088, 0.007, GOLD),
                    (0.086, 0.079, 0.005, trim.lacquer),
                ] {
                    m.add(Shape::Slab, cap.shift(0., y, 0.), vec3(r, h, r), mat);
                }
            }
            rosette(
                m,
                cap.shift(0., if self.caster { 0.087 } else { 0.096 }, 0.),
                0.048 * shoulder_scale,
                trim,
            );
            m.add(Shape::Arm, upper, vec3(1., UPPER, 1.), trim.wood);
            m.add(Shape::Forearm, lower, vec3(1., LOWER, 1.), trim.wood);
            m.drum(upper.shift(0., 0.084, 0.), 0.071, 0.011, GOLD);
            m.drum(upper.shift(0., 0.265, 0.), 0.055, 0.010, BRONZE);
            m.drum(lower.shift(0., 0.050, 0.), 0.058, 0.008, BRONZE);
            // Tapered bracer, double gold rim and inset.
            m.drum(lower.shift(0., 0.217, 0.), 0.048, 0.072, trim.lacquer);
            m.drum(lower.shift(0., 0.181, 0.), 0.051, 0.012, GOLD);
            m.drum(lower.shift(0., 0.252, 0.), 0.049, 0.010, GOLD);
            m.drum(lower.shift(0., 0.202, 0.), 0.0486, 0.004, GOLD);
            hand(m, wrist, self.curl[i], d, trim);
        }
    }
}

fn bearing(m: &mut Solids, p: Vec3, axis: Vec3, r: f32, trim: Trim) {
    let loc = Frame::axis(p, axis, Vec3::Y);
    m.sphere(loc, r, trim.joint);
    m.coin(loc.shift(0., r * 0.87, 0.), r * 0.49, r * 0.25, STEEL);
    m.coin(loc.shift(0., r, 0.), r * 0.348, r * 0.087, GOLD);
    m.coin(loc.shift(0., r * 1.055, 0.), r * 0.199, r * 0.065, BRONZE);
    m.add(
        Shape::Cube,
        loc.shift(0., r * 1.086, 0.).y(0.54),
        vec3(0.27, 0.036, 0.045) * r,
        STEEL,
    );
}

fn rosette(m: &mut Solids, loc: Frame, r: f32, trim: Trim) {
    let cut = if trim.facets { Shape::Hex } else { Shape::Coin };
    for (dy, radius, h, paint) in [
        (0., 1., 0.36, GOLD),
        (0.175, 0.83, 0.19, STEEL),
        (0.278, 0.52, 0.075, GOLD),
    ] {
        m.add(
            cut,
            loc.shift(0., dy * r, 0.),
            vec3(radius, h, radius) * r,
            paint,
        );
    }
    m.add(
        Shape::Gem,
        loc.shift(0., r * 0.33, 0.),
        vec3(0.426, 0.28, 0.426) * r,
        trim.jewel,
    );
    for i in 0..6 {
        let tip = loc.y(i as f32 * TAU / 6.).shift(r * 0.662, r * 0.27, 0.);
        m.bead(tip.p, 0.074 * r, GOLD);
    }
}

fn hand(m: &mut Solids, wrist: Frame, curl: f32, side: f32, trim: Trim) {
    m.add(Shape::Palm, wrist, Vec3::ONE, trim.wood);
    for i in 0..4 {
        let z = side * (i as f32 - 1.5);
        let length = [0.064, 0.079, 0.084, 0.076][i];
        let p = wrist.shift(0., 0.087, z * 0.019);
        let mut part = p
            .x(z * (0.037 + 0.131 * (1. - curl)))
            .z(-curl * (1.04 - 0.08 * i as f32));
        for f in [0.54, 0.46] {
            let radius = if f > 0.5 { 0.010 } else { 0.0087 };
            m.bead(part.p, radius * 0.91, trim.joint);
            m.add(
                Shape::Finger,
                part,
                vec3(radius, length * f, radius),
                trim.wood,
            );
            part = part.shift(0., length * f, 0.).z(-1.47 * curl);
        }
    }
    let thumb = wrist
        .shift(0.013, 0.041, 0.028 * side)
        .x(side * (0.94 - 0.32 * curl))
        .z(-0.62);
    m.add(Shape::Finger, thumb, vec3(0.015, 0.041, 0.015), trim.wood);
    let tip = thumb.shift(0., 0.041, 0.).x(-0.77 * side).z(-curl);
    m.bead(tip.p, 0.012, trim.joint);
    m.add(Shape::Finger, tip, vec3(0.012, 0.035, 0.012), trim.wood);
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn stable_rigid_limbs_and_planted_feet() -> anyhow::Result<()> {
        let skill = crate::book::Book::locate(None)?.load("abyssal-bind", "live")?;
        for (caster, motion) in [(true, &skill.motion.caster), (false, &skill.motion.target)] {
            let pose = |t| Pose::new(t, caster, motion, skill.page.duration);
            let mut old = pose(0.);
            for n in 1..=960 {
                let t = n as f32 / 240.;
                let p = pose(t);
                for (i, d) in [-1., 1.].into_iter().enumerate() {
                    let hip = p
                        .hip
                        .shift(0., -0.019, d * (if caster { 1. } else { -1. }) * 0.111)
                        .p;
                    let ankle = p.feet[i].shift(0., 0.096, 0.).p;
                    assert_eq!(p.feet[i].p, old.feet[i].p);
                    assert!(
                        (p.knees[i].distance(hip) - THIGH).abs() < 0.0001,
                        "thigh {t}"
                    );
                    assert!(
                        (p.knees[i].distance(ankle) - SHIN).abs() < 0.0001,
                        "shin {t}"
                    );
                    assert!((p.elbows[i].distance(p.shoulders[i].p) - UPPER).abs() < 0.0001);
                    assert!((p.hands[i].p.distance(p.elbows[i]) - LOWER).abs() < 0.0001);
                    assert!(p.hands[i].q.is_normalized());
                    assert!(p.hands[i].p.distance(old.hands[i].p) < 0.05, "wrist {t}");
                    assert!(p.elbows[i].distance(old.elbows[i]) < 0.041, "elbow {t}");
                    assert!(
                        p.hands[i].q.dot(old.hands[i].q).abs() > 0.995,
                        "hand rotation {t}"
                    );
                }
                old = p;
            }
            assert!(pose(0.).center.distance(pose(4.).center) < 0.00001);
        }
        Ok(())
    }
}
