//! The two figures are assemblies of turned wood, brass sockets and pins.
//! There is no joint hierarchy or skinning. Each part keeps its own shape.
use crate::{mesh::*, timeline::*};
use glam::{Vec3, vec3};
use std::f32::consts::{FRAC_PI_2, PI, TAU};

pub const HOME: f32 = 1.65;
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
    pub fn new(t: f32, caster: bool) -> Self {
        let s = if caster { 1. } else { -1. };
        let root = Frame::at(vec3(-s * HOME, 0., s * 0.045)).y(if caster { 0. } else { PI });
        let dirs = [-s, s]; // leading hand, trailing hand
        let breathe = (t * TAU * 2. / DURATION + 1.3 * s).sin();
        let gather = pulse(t, 0.10, 1.24, 2.05, 2.44);
        let wind = pulse(t, 1.16, 2.04, 2.04, 2.46);
        let cast = pulse(t, 2.075, 2.46, 2.68, 4.40);
        let hold = pulse(t, 2.22, 2.49, 4.0, 5.87);
        let brace = pulse(t, 1.17, 2.98, 4.12, 4.51);
        let strain = pulse(t, CONTACT - 0.08, CONTACT + 0.13, BREAK, BREAK + 0.23);
        let recoil = pulse(t, BREAK, 4.48, 4.53, 5.74);
        let stagger = pulse(t, 4.46, 5.24, 5.54, 7.48);
        let rebound = pulse(t, 5.08, 5.65, 5.66, 6.87);
        let (step, dip, twist, lean, roll, nod) = if caster {
            (
                -0.072 * wind + 0.073 * cast + 0.032 * hold,
                0.047 * gather + 0.037 * wind + 0.095 * cast + 0.012 * hold,
                -0.48 + 0.48 * gather + 0.33 * wind - 0.46 * cast - 0.24 * hold,
                0.035 - 0.12 * gather + 0.04 * wind + 0.28 * cast + 0.042 * hold,
                -0.018 + 0.12 * gather - 0.12 * cast,
                0.035 + 0.26 * gather - 0.21 * wind + 0.01 * cast,
            )
        } else {
            (
                0.022 * brace - 0.083 * recoil - 0.022 * stagger - 0.023 * strain,
                0.065 * brace + 0.028 * strain + 0.017 * recoil + 0.196 * stagger,
                0.55 + 0.23 * brace - 0.64 * recoil - 0.33 * stagger,
                0.064 + 0.13 * brace - 0.135 * strain - 0.56 * recoil
                    + 0.37 * stagger
                    + 0.18 * rebound,
                0.048 - 0.16 * brace + 0.24 * recoil - 0.22 * stagger,
                0.065 + 0.08 * brace - 0.14 * strain - 0.62 * recoil
                    + 0.43 * stagger
                    + 0.18 * rebound,
            )
        };
        let hip = root
            .shift(step, 0.909 + 0.008 * breathe - dip, 0.)
            .y(-s * 0.47 + 0.22 * (twist + 0.47 * s));
        let chest = root
            .shift(step, hip.p.y + 0.143, 0.)
            .z(-lean)
            .x(roll)
            .shift(0., 0.062, 0.)
            .y(twist);
        let track = if caster { 0.166 } else { 0.229 };
        let nod = nod - track * pulse(t, 2.27, 2.842, 2.974, 3.47)
            + if caster {
                0.151 * pulse(t, 3.72, 4.64, 5.67, 7.47)
            } else {
                0.
            };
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
            let front = i == 0;
            let (goal, axis, inward, bend, pole) = if caster {
                if front {
                    (
                        vec3(0.46, 1.155, -0.21).lerp(vec3(0.393, 1.344, -0.229), gather)
                            + vec3(-0.130, 0.244, 0.018) * wind
                            + vec3(0.53, 0.238, 0.183) * cast
                            + vec3(0.062, 0.026, 0.071) * hold,
                        vec3(0.94, 0.33, 0.09)
                            + vec3(-0.58, 0.39, 0.48) * gather
                            + vec3(-0.61, 0.74, -0.08) * cast
                            + vec3(-0.082, 0.085, 0.02) * hold,
                        vec3(0.05, 0.85, 0.35)
                            + vec3(0.15, -1.06, 0.53) * gather
                            + vec3(1.14, -1.04, -0.26) * cast,
                        0.63 - 0.37 * gather - 0.59 * cast - 0.037 * hold,
                        vec3(-0.38, -1., -0.84) + vec3(0.06, 0.22, 0.) * gather,
                    )
                } else {
                    (
                        vec3(0.091, 0.984, 0.342).lerp(vec3(0.259, 1.176, 0.165), gather)
                            + vec3(-0.06, 0.194, 0.073) * wind
                            + vec3(0.026, 0.071, 0.276) * pulse(t, 1.93, 2.259, 2.31, 2.68)
                            + vec3(-0.72, 0.076, 0.047) * cast
                            + vec3(-0.096, 0.147, 0.119) * hold,
                        vec3(0.34, -0.88, -0.14),
                        vec3(0.2, 0.17, -0.99),
                        0.67 - 0.49 * gather - 0.49 * cast,
                        vec3(-0.74, -0.85, 0.95)
                            + vec3(0.76, -0.54, -1.12) * pulse(t, 1.90, 2.233, 2.40, 2.87),
                    )
                }
            } else if front {
                (
                    vec3(0.512, 1.201, 0.154)
                        + vec3(0.157, 0.069, -0.133) * brace
                        + vec3(-0.054, 0.026, 0.02) * strain
                        + vec3(-0.591, 0.426, 0.401) * recoil,
                    vec3(0.48, 0.88, -0.06) + vec3(-0.40, 0.12, 0.14) * brace,
                    vec3(1., -0.14, -0.28) + vec3(-0.1, 0.32, 0.233) * brace,
                    0.76 - 0.67 * brace - 0.55 * recoil - 0.48 * stagger,
                    vec3(-0.22, -0.93, 0.62) + vec3(-0.20, 0.37, 0.45) * recoil,
                )
            } else {
                (
                    vec3(0.146, 1.101, -0.326)
                        + vec3(0.201, 0.19, 0.162) * brace
                        + vec3(-0.71, 0.147, -0.257) * recoil
                        + vec3(0.159, 0.051, -0.196) * pulse(t, 4.69, 5.056, 5.07, 5.52),
                    vec3(0.73, 0.58, 0.37) + vec3(-0.18, 0.4, 0.58) * brace,
                    vec3(0.52, -0.11, 0.89) + vec3(0.61, 0., -0.37) * brace,
                    1. - 0.51 * brace - 0.82 * recoil - 0.764 * stagger,
                    vec3(-0.87, -0.82, -0.68),
                )
            };
            let a = shoulders[i].p;
            let orient = |y: Vec3, x: Vec3| Frame::axis(Vec3::ZERO, root.q * y, root.q * x).q;
            let mut end = root.pos(goal);
            let idle = orient(axis, inward);
            let mut rotation = idle;
            if caster && !front {
                let cup = orient(vec3(0.95, 0.31, -0.31), vec3(-0.13, 1., -0.46));
                let open = orient(vec3(0.17, -0.033, 0.96), vec3(0.79, -0.42, 0.091));
                let out = orient(vec3(-0.98, -0.015, 0.27), vec3(0.091, -0.78, 0.51));
                rotation = idle
                    .slerp(cup, ease(t, 0.10, 1.24))
                    .slerp(open, ease(t, 2.012, 2.344))
                    .slerp(out, ease(t, 2.22, 2.53))
                    .slerp(idle, ease(t, 2.82, 4.49));
            } else if !caster && front {
                // The palm catches the bent knee during the stagger.
                end = end.lerp(knees[i] + root.q * vec3(-0.054, 0.113, 0.026), stagger);
                let out = orient(vec3(-0.82, 0.16, 0.53), vec3(0.29, 0.93, 0.31));
                let rest = orient(vec3(0.97, -0.20, 0.14), vec3(-0.19, -0.99, 0.));
                rotation = idle.slerp(out, recoil).slerp(rest, stagger);
            } else if !caster {
                let clutch = pulse(t, 4.88, 5.46, 5.92, 7.31);
                end = end.lerp(chest.shift(0.185, 0.116, -0.104).p, clutch);
                let out = orient(vec3(-0.92, -0.20, -0.38), vec3(0.14, -0.78, 0.53));
                let touch = Frame::axis(
                    Vec3::ZERO,
                    chest.q * vec3(-0.011, 0.654, 0.789),
                    chest.q * (-Vec3::X),
                )
                .q;
                rotation = idle.slerp(out, recoil).slerp(touch, clutch);
            }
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
        let palm = hands[0].shift(0., 0.070, 0.).p;
        let center = if caster {
            let cupped = palm.lerp(hands[1].shift(0., 0.072, 0.).p, 0.53)
                + root.q * vec3(0.085, 0.030, 0.023);
            cupped.lerp(
                palm + root.q * vec3(0.159, 0.016, 0.006),
                ease(t, 2.08, CAST),
            )
        } else {
            palm + root.q * vec3(0.107, 0., 0.)
        };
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
    fn planted_feet_and_rigid_lengths_throughout_the_sequence() {
        for step in 0..=800 {
            let t = step as f32 * 0.01;
            for caster in [false, true] {
                let p = Pose::new(t, caster);
                let s = if caster { 1. } else { -1. };
                for (i, d) in [-s, s].into_iter().enumerate() {
                    let hip = p.hip.shift(0., -0.019, 0.111 * d).p;
                    let ankle = p.feet[i].shift(0., 0.096, 0.).p;
                    for (a, b, l) in [
                        (hip, p.knees[i], THIGH),
                        (p.knees[i], ankle, SHIN),
                        (p.shoulders[i].p, p.elbows[i], UPPER),
                        (p.elbows[i], p.hands[i].p, LOWER),
                    ] {
                        let err = (a.distance(b) - l).abs();
                        assert!(
                            err < 0.00001,
                            "time={t} caster={caster} side={i} limb={l} error={err}"
                        );
                    }
                    assert_eq!(p.feet[i].p, Pose::new(0., caster).feet[i].p);
                }
            }
        }
    }
}

#[test]
fn arm_motion_is_continuous_and_avoids_the_carved_parts() {
    for caster in [true, false] {
        let mut old = Pose::new(DURATION, caster);
        for step in 0..=8000 {
            let t = step as f32 / 1000.;
            let p = Pose::new(t, caster);
            for i in 0..2 {
                let hand = p.hands[i].shift(0., 0.079, 0.).p;
                let chest = p.chest.shift(0., 0.183, 0.).p;
                assert!(hand.distance(p.knees[i]) > 0.102);
                assert!(hand.distance(chest) > 0.15);
                assert!(hand.distance(p.head.p) > 0.15);
                assert!(old.hands[i].q.angle_between(p.hands[i].q) < 0.013);
                assert!(old.hands[i].p.distance(p.hands[i].p) < 0.006);
                assert!(old.elbows[i].distance(p.elbows[i]) < 0.008);
            }
            old = p;
        }
    }
}
