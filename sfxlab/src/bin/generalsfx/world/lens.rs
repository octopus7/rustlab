//! Authored shots plus orbit controls in the frame of the current shot.
use crate::clip::Shot;
use glam::{Mat4, Vec3, vec3};
use skillbook::camera::{Camera, Focus, View};

pub struct Lens {
    pub view: View,
    pub forward: Vec3,
    pub shadow: Mat4,
    pub extents: [f32; 2],
}

impl Lens {
    pub fn new(shot: Shot, aspect: f32, camera: Camera) -> Self {
        let back = shot.eye - shot.aim;
        let mut distance = back.length().max(0.15);
        let mut yaw = back.x.atan2(back.z);
        let mut tilt = back.y.atan2(back.x.hypot(back.z));
        let mut roll = 0.;
        let mut aim = shot.aim;
        let mut tan = (0.5 * shot.fov.to_radians()).tan();
        match camera.focus {
            Focus::Target => roll = shot.roll,
            Focus::Duel => {
                distance *= 1.36;
                tan *= 1.17;
                tilt += 0.12;
            }
            Focus::Quarter => {
                // Low, broad fronts are normally framed ahead of their
                // centre to account for foreshortening in the director shot.
                if tilt > 0.28 && aim.y.abs() < 0.08 * distance && aim.length() < distance * 0.4 {
                    aim.x *= 0.35;
                    aim.z *= 0.35;
                }
                tilt = 74f32.to_radians();
                distance *= 1.39;
            }
            Focus::Caster => {
                tilt = ((0.85 - aim.y) / distance).clamp(-0.9, 0.9).asin();
                yaw += 0.33;
            }
            Focus::Track => {
                // Look up at the actual flight path. For nearby ground shots
                // keep the horizon in the lower third, with room for debris.
                let altitude = (aim.y / distance).clamp(0., 1.);
                let lift = 0.148 * (1. - altitude);
                aim.y += distance * lift;
                let height = (distance * 0.08).clamp(0.35, 1.45);
                tilt = -((aim.y - height) / distance).clamp(0.012, 0.91).asin();
                yaw -= 0.29;
                tan *= 1.10;
            }
        }
        yaw += (camera.yaw + 40.).to_radians();
        tilt = (tilt + (camera.pitch - 10.).to_radians()).clamp(-1.564, 1.564);
        let orbit = vec3(yaw.sin() * tilt.cos(), tilt.sin(), yaw.cos() * tilt.cos());
        let mut eye = aim + orbit * distance;
        eye.y = eye.y.max(0.09);
        let axis = (eye - aim).normalize_or(orbit);
        let horizontal = Vec3::Y.cross(axis).normalize_or(Vec3::X);
        let right = horizontal * roll.cos() + axis.cross(horizontal) * roll.sin();
        let up = axis.cross(right);
        // Preserve framing on a wide screen, compromise on height on narrow windows.
        tan *= (1.54 / aspect).max(1.).powf(0.85) * 1.06 / camera.zoom;
        tan = tan.clamp(0.015, 4.);
        let matrix =
            glam::camera::rh::proj::directx::perspective(2. * tan.atan(), aspect, 0.045, 600.)
                * glam::camera::rh::view::look_at_mat4(eye, eye - axis, up);
        let sun = vec3(-0.64, 0.65, -0.4).normalize();
        let center = aim * vec3(1., 0., 1.);
        let radius = (distance * tan * 2.7).clamp(15., 140.);
        let shadow = glam::camera::rh::proj::directx::orthographic(
            -radius, radius, -radius, radius, 0.5, 560.,
        ) * glam::camera::rh::view::look_at_mat4(center + sun * 280., center, Vec3::Y);
        Self {
            view: View {
                matrix,
                eye,
                right,
                up,
            },
            forward: -axis,
            shadow,
            extents: [aspect * tan, tan],
        }
    }
}
