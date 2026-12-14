use crate::{actors::HOME, timeline::pulse};
use anyhow::{Result, ensure};
use glam::{Mat4, Vec3, vec3};

#[derive(Clone, Copy, PartialEq, Debug, clap::ValueEnum)]
pub enum Focus {
    Duel,
    Caster,
    Target,
    Spell,
    Track,
}

#[derive(Clone, Copy, PartialEq, Debug, clap::Args)]
pub struct Camera {
    /// Rotation about the scene in degrees. Zero faces the stage.
    #[arg(long,default_value_t=-5.,allow_negative_numbers=true)]
    pub yaw: f32,
    /// Elevation in degrees, from ground level to overhead.
    #[arg(long, default_value_t = 11.)]
    pub pitch: f32,
    /// Magnification.
    #[arg(long, default_value_t = 1.)]
    pub zoom: f32,
    /// Orbit the duel, a figure or the spell. Track follows the authored camera.
    #[arg(long, value_enum, default_value = "duel")]
    pub focus: Focus,
    /// Keep a fixed stage frame during the cast and impact.
    #[arg(long)]
    pub fixed_camera: bool,
}

pub struct View {
    pub matrix: Mat4,
    pub eye: Vec3,
    pub right: Vec3,
    pub up: Vec3,
}

impl Camera {
    pub fn validate(self) -> Result<()> {
        ensure!(self.yaw.is_finite(), "yaw must be finite");
        ensure!(
            (0.0..=89.).contains(&self.pitch),
            "pitch must be 0..89 degrees"
        );
        ensure!((0.40..=4.).contains(&self.zoom), "zoom must be 0.4..4");
        Ok(())
    }
    pub fn view(self, aspect: f32, magic: Vec3, t: f32) -> View {
        let [x, y, frame, pan, tilt] = if self.focus == Focus::Track {
            tracking_shot(t)
        } else {
            [0.; 5]
        };
        let yaw = (self.yaw + pan).rem_euclid(360.).to_radians();
        let pitch = (self.pitch + tilt).clamp(0., 89.).to_radians();
        let forward = vec3(
            yaw.sin() * pitch.cos(),
            pitch.sin(),
            yaw.cos() * pitch.cos(),
        );
        // The stage can ease back to accommodate the exploding shield. A
        // locked camera and all close-up modes keep their exact framing.
        let follow = if self.focus == Focus::Duel && !self.fixed_camera {
            1.
        } else {
            0.
        };
        let windup = follow * pulse(t, 0.18, 1.36, 2.45, 3.31);
        let release = follow * pulse(t, 3.58, 4.61, 4.90, 6.31);
        let center = match self.focus {
            Focus::Duel => vec3(
                -0.082 * windup + 0.142 * release,
                1.01 + 0.013 * windup + 0.082 * release,
                0.,
            ),
            Focus::Caster => vec3(-HOME + 0.095, 1.06, 0.),
            Focus::Target => vec3(HOME - 0.10, 1.06, 0.),
            Focus::Spell => magic,
            Focus::Track => vec3(x, y, 0.),
        };
        let right = Vec3::Y.cross(forward).normalize();
        let up = forward.cross(right);
        let fov = 26.0_f32.to_radians();
        let tan = (0.5 * fov).tan();
        let height = match self.focus {
            Focus::Duel => {
                // Fit circles around the feet, hands and heads to all four
                // perspective frustum planes. This keeps a near figure in
                // view as the user orbits down the long axis of the stage.
                let mut fit = 0_f32;
                let margin = 0.956;
                for axis in [right / (tan * aspect * margin), up / (tan * margin)] {
                    for sign in [-1., 1.] {
                        let n = forward + axis * sign;
                        let radial = vec3(n.x, 0., n.z).length();
                        for x in [-HOME, HOME] {
                            for (y, r) in [(0., 0.997), (1.27, 0.884), (1.91, 0.28)] {
                                let p = vec3(x, y, -0.027 * x) - vec3(0., 1.01, 0.);
                                fit = fit.max(n.dot(p) + r * radial);
                            }
                        }
                    }
                }
                3.13_f32.max(5.55 / aspect).max(2. * fit * tan)
                    * (1. + 0.021 * windup + 0.162 * release)
            }
            Focus::Caster | Focus::Target => 2.33_f32.max(1.68 / aspect),
            Focus::Spell => 1.95_f32.max(2.36 / aspect),
            Focus::Track => frame * (1.68 / aspect).max(1.),
        } / self.zoom;
        let distance = 0.5 * height / tan;
        let eye = center + distance * forward;
        let matrix = glam::camera::rh::proj::directx::perspective(fov, aspect, 0.025, 120.)
            * glam::camera::rh::view::look_at_mat4(eye, center, Vec3::Y);
        View {
            eye,
            right,
            up,
            matrix,
        }
    }
}

// One continuous take. Keys are time, focus X and Y, frame height,
// then pan and tilt relative to the user's own viewing angle.
fn tracking_shot(time: f32) -> [f32; 5] {
    const KEYS: [[f32; 6]; 12] = [
        [0., 0., 1.01, 3.13, 0., 0.],
        [0.46, -0.216, 1.066, 2.968, 7.42, -0.85],
        [1.33, -1.24, 1.246, 1.861, 32.4, -2.71],
        [1.82, -1.269, 1.309, 1.706, 26.2, -3.1],
        [2.34, -0.749, 1.12, 2.64, 9.43, -0.38],
        [2.84, -0.016, 1.052, 3.16, 0., -0.85],
        [3.32, 0.70, 1.36, 2.20, -14.3, -2.48],
        [3.82, 1.224, 1.284, 1.807, -29., -3.7],
        [4.08, 1.252, 1.265, 2.35, -27.4, -1.42],
        [4.77, 0.619, 1.103, 3.914, -15.8, 13.42],
        [5.66, 0.498, 0.98, 3.673, -6.22, 12.25],
        [8., 0., 1.01, 3.13, 0., 0.],
    ];
    let t = time.clamp(0., 8.);
    let left = KEYS
        .partition_point(|key| key[0] <= t)
        .saturating_sub(1)
        .min(KEYS.len() - 2);
    let right = left + 1;
    let dt = KEYS[right][0] - KEYS[left][0];
    let u = (t - KEYS[left][0]) / dt;
    std::array::from_fn(|i| {
        let value = |j: usize| KEYS[j][i + 1];
        // Monotone tangents avoid overshoot at the brief impact hold.
        let tangent = |j: usize| {
            if j == 0 || j + 1 == KEYS.len() {
                return 0.;
            }
            let a = (value(j) - value(j - 1)) / (KEYS[j][0] - KEYS[j - 1][0]);
            let b = (value(j + 1) - value(j)) / (KEYS[j + 1][0] - KEYS[j][0]);
            if a * b <= 0. {
                0.
            } else {
                2. * a * b / (a + b)
            }
        };
        let v = 1. - u;
        value(left) * (1. + 2. * u) * v * v
            + value(right) * (1. + 2. * v) * u * u
            + dt * (tangent(left) * v - tangent(right) * u) * u * v
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::actors::Pose;
    #[test]
    fn tracking_take_is_continuous_and_loops() {
        let camera = Camera {
            yaw: -5.,
            pitch: 11.,
            zoom: 1.,
            focus: Focus::Track,
            fixed_camera: false,
        };
        let shot = |t| camera.view(16. / 9., Vec3::ZERO, t);
        assert_eq!(shot(0.).eye, shot(8.).eye);
        let mut prev = shot(0.);
        for i in 1..=800 {
            let t = i as f32 / 100.;
            let view = shot(t);
            assert!(view.eye.distance(prev.eye) < 0.15, "abrupt move at {t}");
            assert!(view.up.dot(prev.up) > 0.999, "abrupt tilt at {t}");
            assert!(view.right.dot(prev.right) > 0.999, "abrupt pan at {t}");
            prev = view;
        }
    }
    #[test]
    fn stage_keeps_both_performers_in_frame_through_an_orbit() {
        for i in 0..48 {
            let t = i as f32 / 6.;
            for caster in [true, false] {
                let actor = Pose::new(t, caster);
                for yaw in (0..360).step_by(15) {
                    for pitch in [0., 11., 33., 55., 77., 89.] {
                        for aspect in [1., 16. / 9., 2.12] {
                            let c = Camera {
                                yaw: yaw as f32,
                                pitch,
                                zoom: 1.,
                                focus: Focus::Duel,
                                fixed_camera: false,
                            };
                            let v = c.view(aspect, actor.center, t);
                            let landmarks = [
                                actor.head.shift(0., 0.129, 0.).p,
                                actor.feet[0].shift(0.173, 0., 0.).p,
                                actor.feet[1].shift(-0.077, 0., 0.).p,
                                actor.hands[0].shift(0., 0.164, 0.).p,
                                actor.hands[1].shift(0., 0.164, 0.).p,
                            ];
                            for point in landmarks {
                                let clip = v.matrix.project_point3(point);
                                assert!(
                                    clip.x.abs() < 1. && clip.y.abs() < 1.,
                                    "{c:?} time={t} point={point} clip={clip}"
                                );
                            }
                        }
                    }
                }
            }
        }
    }
}
