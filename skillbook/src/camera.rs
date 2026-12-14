use crate::actors::HOME;
use anyhow::{Result, ensure};
use glam::{Mat4, Vec3, vec3};

#[derive(Clone, Copy, PartialEq, Debug, clap::ValueEnum)]
pub enum Focus {
    Duel,
    Caster,
    Target,
    Quarter,
    Track,
}

#[derive(Clone, Copy, PartialEq, Debug, clap::Args)]
pub struct Camera {
    /// Rotation about the scene in degrees. Zero faces the stage.
    #[arg(long,default_value_t=-9.,allow_negative_numbers=true)]
    pub yaw: f32,
    /// Elevation in degrees, from ground level to overhead.
    #[arg(long, default_value_t = 14.)]
    pub pitch: f32,
    /// Magnification.
    #[arg(long, default_value_t = 1.)]
    pub zoom: f32,
    /// Orbit the duel, a figure or a quarter view. Track follows the authored camera.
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
    pub fn view(self, aspect: f32, track: [f32; 6]) -> View {
        let [_, x, y, frame, mut pan, mut tilt] = track;
        if self.focus != Focus::Track || self.fixed_camera {
            pan = 0.;
            tilt = 0.;
        }
        if self.focus == Focus::Quarter {
            pan = -26.;
            tilt = 27.;
        }
        let yaw = (self.yaw + pan).rem_euclid(360.).to_radians();
        let pitch = (self.pitch + tilt).clamp(0., 89.).to_radians();
        let forward = vec3(
            yaw.sin() * pitch.cos(),
            pitch.sin(),
            yaw.cos() * pitch.cos(),
        );
        let center = match self.focus {
            Focus::Duel | Focus::Quarter => vec3(0.10, 0.91, 0.),
            Focus::Caster => vec3(-HOME + 0.095, 1.06, 0.),
            Focus::Target => vec3(HOME, 0.90, 0.),
            Focus::Track => vec3(x, y, 0.),
        };
        let right = Vec3::Y.cross(forward).normalize();
        let up = forward.cross(right);
        let fov = 26.0_f32.to_radians();
        let tan = (0.5 * fov).tan();
        let height = match self.focus {
            Focus::Duel | Focus::Quarter => {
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
                            for (y, r) in [(0., 0.86), (1.27, 0.80), (1.91, 0.28)] {
                                let p = vec3(x, y, -0.027 * x) - center;
                                fit = fit.max(n.dot(p) + r * radial);
                            }
                        }
                    }
                }
                2.73_f32.max(4.72 / aspect).max(2. * fit * tan)
            }
            Focus::Caster | Focus::Target => 2.52_f32.max(2.54 / aspect),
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
