pub use crate::brush::{ParticleVertex, Particles};
use crate::{
    actors::Pose,
    brush::{AMBER, BLUE, Brush, CYAN, HONEY, RED, ROSE, SKY, TEAL},
    camera::View,
    comet, impact, invocation,
    mesh::Solids,
    stage,
    timeline::*,
    ward,
};
use bytemuck::{Pod, Zeroable};
use glam::{Vec3, Vec4, vec3};
use std::f32::consts::{PI, TAU};

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
pub struct Light {
    position: Vec4,
    power: Vec4,
}
impl Light {
    fn new(p: Vec3, radius: f32, power: Vec3) -> Self {
        Self {
            position: p.extend(radius),
            power: power.extend(0.),
        }
    }
}

pub struct Performance {
    pub t: f32,
    pub caster: Pose,
    pub enemy: Pose,
    pub magic: Vec3,
    pub lights: [Light; 4],
    pub origin: Vec3,
    pub barrier: Vec3,
    pub charge: f32,
    pub ward: f32,
    pub burst: f32,
    pub flight: f32,
}

impl Performance {
    pub fn new(t: f32) -> Self {
        let caster = Pose::new(t, true);
        let enemy = Pose::new(t, false);
        let origin = Pose::new(CAST, true).center;
        let barrier = if t < BREAK {
            enemy.center
        } else {
            Pose::new(BREAK, false).center
        };
        let charge = pulse(t, 0.50, 1.36, 2.39, 2.48);
        let launch = pulse(t, CAST - 0.10, CAST + 0.015, CAST + 0.022, CAST + 0.32);
        let ward = pulse(t, 2.58, 3.23, BREAK, BREAK + 0.18);
        let clash = pulse(
            t,
            CONTACT - 0.052,
            CONTACT + 0.05,
            CONTACT + 0.058,
            CONTACT + 0.24,
        );
        let impact = pulse(t, CONTACT - 0.065, CONTACT + 0.041, BREAK, BREAK + 0.23);
        let burst = pulse(t, BREAK - 0.04, BREAK + 0.031, BREAK + 0.049, BREAK + 0.60);
        let flight = ramp(t, CAST, CONTACT);
        let middle = if t < CAST {
            caster.center
        } else {
            arc(origin, barrier, flight)
        };
        let magic = middle.lerp(caster.center, ease(t, 5.24, 7.92));
        let hand = pulse(t, 0.22, 1.64, 2.53, 3.47);
        let star = pulse(t, 0.59, 1.90, BREAK, BREAK + 0.29);
        let fading = pulse(t, 4.14, 4.49, 4.57, 6.17);
        let lights = [
            Light::new(caster.center, 0.21, TEAL * (0.072 * hand + 0.146 * launch)),
            Light::new(
                middle,
                0.26,
                CYAN * (0.16 * star + 0.15 * impact) + HONEY * (0.39 * clash + 0.82 * burst),
            ),
            Light::new(
                barrier,
                0.24,
                RED * (0.229 * ward + 0.16 * impact) + AMBER * (0.36 * burst),
            ),
            Light::new(
                vec3(caster.root.p.x, 0.30, 0.)
                    .lerp(vec3(barrier.x + 0.60, 0.45, 0.), ease(t, 3.29, 4.05)),
                0.46,
                SKY * (0.144 * pulse(t, 0.05, 1.3, 2.89, 3.27))
                    + ROSE * (0.19 * fading + 0.34 * burst),
            ),
        ];
        Self {
            t,
            caster,
            enemy,
            origin,
            barrier,
            charge,
            flight,
            ward,
            burst,
            lights,
            magic,
        }
    }

    pub fn draw(&self, view: &View, m: &mut Solids, fx: &mut Particles) {
        self.caster.draw(m);
        self.enemy.draw(m);
        let mut b = Brush::new(view, fx);
        atmosphere(&mut b, self.t);
        invocation::draw(self, &mut b, m);
        ward::draw(self, &mut b, m);
        comet::draw(self, &mut b, m);
        impact::draw(self, &mut b);
    }
}

// Cubic arc with an early crest and a shallow rising terminal tangent.
// The origin freezes at release. The end remains locked to the guard.
pub fn arc(origin: Vec3, destination: Vec3, u: f32) -> Vec3 {
    let v = 1. - u;
    origin * (v * v * v)
        + (origin + vec3(0.53, 0.954, -0.35)) * (3. * v * v * u)
        + (destination + vec3(-0.64, -0.286, 0.404)) * (3. * v * u * u)
        + destination * (u * u * u)
}

fn atmosphere(b: &mut Brush, t: f32) {
    let phase = t * TAU / DURATION;
    // Distant pinpricks and parallax dust drift on whole-loop frequencies.
    for i in 0u32..1650 {
        let h = |id: u32| hash(i * 7 + id);
        let a = TAU * h(0);
        let distant = i < 1310;
        let r = if distant {
            8.9 + h(1) * 5.2
        } else {
            2.33 + 4.9 * h(1)
        };
        let p = vec3(a.cos() * r, -0.91 + h(2) * 5.60, a.sin() * r);
        let drift = phase * (1. + (h(3) * 2.49).floor());
        let p = p + vec3(
            (a + drift).cos() * 0.091,
            (a + phase).sin() * 0.186,
            (drift - a).sin() * 0.077,
        );
        let size = if distant {
            0.008 + 0.021 * h(5)
        } else {
            0.005 + 0.013 * h(5)
        };
        let beat = 0.58 + 0.40 * (h(4) * TAU + drift).sin();
        let c = if h(6) < 0.21 {
            HONEY
        } else {
            CYAN.lerp(BLUE, h(4))
        };
        let energy = beat * if distant { 0.41 } else { 0.27 };
        if i % 26 == 0 {
            b.glint(p, 5.2 * size, 7.8 * size, c * energy * 1.02);
        } else {
            b.halo(p, size, c * energy);
        }
    }
    for i in 0..stage::LANTERNS {
        let (_, jewel) = stage::lantern(i, t);
        if b.view.eye.dot(jewel.p) > 0. {
            continue;
        }
        let c = AMBER * (0.79 + 0.12 * (phase * 4. + i as f32).sin());
        b.halo(jewel.p, 0.62, c * 0.169);
        b.glint(jewel.p, 0.41, 0.91, HONEY * 0.44);
        for j in 0..8 {
            let s = i * 8 + j;
            let u = (t / DURATION + hash(s * 7)).fract();
            let fade = (u * PI).sin();
            let a = TAU * hash(s * 11) + phase;
            let r = 0.13 + hash(s * 5) * 0.162;
            let p = jewel.p + vec3(r * a.cos(), u * 0.85, r * a.sin());
            b.halo(p, 0.031, HONEY * fade * 0.61);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::camera::{Camera, Focus};
    #[test]
    fn arc_begins_at_the_hand_and_terminates_on_the_moving_guard() {
        let launch = Performance::new(CAST);
        let contact = Performance::new(CONTACT);
        assert_eq!(launch.magic, launch.caster.center);
        assert_eq!(contact.magic, contact.enemy.center);
        let hit = Performance::new(BREAK + 0.25);
        assert_eq!(hit.barrier, Pose::new(BREAK, false).center);
        assert!(hit.barrier.distance(hit.enemy.center) > 0.2);
    }
    #[test]
    fn geometry_stays_finite_through_a_complete_performance() {
        let mut solids = Solids::default();
        let mut fx = Particles::default();
        for i in 0..=480 {
            let t = i as f32 / 60.;
            let act = Performance::new(t);
            let camera = Camera {
                yaw: -(i as f32) * 0.75,
                pitch: 11.,
                zoom: 1.,
                focus: Focus::Duel,
                fixed_camera: false,
            };
            let view = camera.view(16. / 9., act.magic, t);
            solids.reset();
            act.draw(&view, &mut solids, &mut fx);
            assert!(
                solids
                    .batches
                    .iter()
                    .flatten()
                    .all(|v| v.model.is_finite() && v.paint.is_finite()),
                "solids at {t}"
            );
            let generated: &[f32] = bytemuck::cast_slice(&fx.vertices);
            assert!(
                generated.iter().all(|v| v.is_finite()),
                "effect vertices at {t}"
            );
            assert_eq!(fx.vertices.len() % 3, 0);
        }
    }
}
