use crate::effect::{Camera, Settings};
use bytemuck::{Pod, Zeroable};
use glam::{Mat4, Quat, Vec2, Vec3, vec2, vec3};
use std::f32::consts::{PI, TAU};

// Top-left UV of each mask in the 2x2 atlas.
const SEAL: Vec2 = Vec2::ZERO;
const TRAIL: Vec2 = vec2(0.5, 0.);
const GLOW: Vec2 = vec2(0., 0.5);
const STAR: Vec2 = vec2(0.5, 0.5);

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
pub struct Vertex {
    position: Vec3,
    uv: Vec2,
    emission: Vec3,
}

#[derive(Default)]
pub struct Mesh {
    pub vertices: Vec<Vertex>,
}

impl Mesh {
    fn quad(&mut self, corners: [Vec3; 4], tile: Vec2, u: [f32; 2], emission: Vec3) {
        let points = [0, 1, 2, 3].map(|i| Vertex {
            position: corners[i],
            uv: tile + vec2(u[i % 2], (i / 2) as f32) * 0.5,
            emission,
        });
        self.vertices.extend([0, 1, 2, 2, 1, 3].map(|i| points[i]));
    }

    fn sprite(&mut self, tile: Vec2, center: Vec3, x: Vec3, y: Vec3, color: Vec3) {
        self.quad(
            [
                center - x + y,
                center + x + y,
                center - x - y,
                center + x - y,
            ],
            tile,
            [0., 1.],
            color,
        );
    }

    // Each pair of edges follows the orbit in world space. The UV runs the full
    // length of the strip so one painted stroke spans all of its triangles.
    fn ribbon(&mut self, center: Vec3, tilt: Quat, phase: f32, radius: f32, color: Vec3) -> Vec3 {
        let point = |u: f32| {
            let a = phase - (1. - u) * 1.58 * PI;
            center + tilt * vec3(radius * a.cos(), 0., radius * a.sin())
        };
        let edge = tilt * Vec3::Y * 0.20;
        let mut a = point(0.);
        const STEPS: u32 = 96;
        for step in 1..=STEPS {
            let u = step as f32 / STEPS as f32;
            let b = point(u);
            self.quad(
                [a + edge, b + edge, a - edge, b - edge],
                TRAIL,
                [(step - 1) as f32 / STEPS as f32, u],
                color,
            );
            a = b;
        }
        a
    }

    /// Rebuild from absolute time so scrubbing and offline capture agree.
    pub fn frame(&mut self, fx: &Settings, camera: Camera, aspect: f32, time: f32) -> Mat4 {
        self.vertices.clear();
        let cycle = time.rem_euclid(fx.duration) / fx.duration;
        let phase = cycle * TAU;
        let ribbon = Vec3::from(fx.ribbon);
        let spark = Vec3::from(fx.spark);
        let rotation = Quat::from_rotation_y(camera.yaw.to_radians())
            * Quat::from_rotation_x(-camera.pitch.to_radians());
        let right = rotation * Vec3::X;
        let up = rotation * Vec3::Y;
        let target = Vec3::Y * 0.78;
        let fov = 30_f32.to_radians();
        let height = 3.46_f32.max(3.6 / aspect) / camera.zoom;
        let eye = target + rotation * Vec3::Z * (height * 0.5 / (fov * 0.5).tan());
        let view = glam::camera::rh::view::look_at_mat4(eye, target, up);
        let projection = glam::camera::rh::proj::directx::perspective(fov, aspect, 0.01, 400.);

        self.sprite(
            GLOW,
            target,
            right * height * aspect,
            up * height,
            vec3(0.018, 0.041, 0.087),
        );
        let turn = Quat::from_rotation_y(phase);
        self.sprite(
            SEAL,
            Vec3::ZERO,
            turn * Vec3::X * 1.43,
            turn * Vec3::Z * 1.43,
            ribbon * 0.68,
        );
        self.sprite(
            GLOW,
            Vec3::ZERO,
            Vec3::X * 3.8,
            Vec3::Z * 3.8,
            ribbon * 0.16,
        );

        let center = Vec3::Y * (0.98 + 0.08 * (phase * 2.).sin());
        for (tilt, angle, radius, color) in [
            (0.58, phase * 2. + 0.3, 1.06, ribbon),
            (-0.72, phase * 2. + PI, 0.92, spark),
        ] {
            let tip = self.ribbon(center, Quat::from_rotation_z(tilt), angle, radius, color);
            self.sprite(GLOW, tip, right * 0.31, up * 0.31, color * 2.);
            self.sprite(STAR, tip, right * 0.14, up * 0.23, color * 5.);
        }
        let pulse = 1. + 0.15 * (phase * 3.).cos();
        self.sprite(GLOW, center, right * 1.04, up * 1.04, spark * 0.53 * pulse);
        self.sprite(STAR, center, right * 0.46, up * 0.67, spark * 4. * pulse);

        // Stable per-particle offsets. Fade through zero at the loop boundary.
        for i in 0..fx.particles {
            let n = i as f32;
            let age = (cycle + n * 0.618034).fract();
            let radius = 0.19 + 1.14 * (n * 0.414214).fract();
            let angle = age * 2.5 + 1.895 * n;
            let p = vec3(radius * angle.cos(), age * 2.08, radius * angle.sin());
            let light = if i % 3 == 0 { ribbon } else { spark };
            let color = light * (age * PI).sin().powi(2) * (1.3 + 0.7 * (n + age * 19.).cos());
            let size = 0.014 + 0.044 * (n * 0.73205).fract();
            self.sprite(GLOW, p, right * size, up * size, color);
            if i % 8 == 0 {
                self.sprite(STAR, p, right * 0.073, up * 0.107, color);
            }
        }
        projection * view
    }
}
