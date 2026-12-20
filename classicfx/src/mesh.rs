use crate::effect::{Camera, Settings};
use bytemuck::{Pod, Zeroable};
use glam::{Mat4, Quat, Vec2, Vec3, vec2, vec3};

pub struct View {
    pub right: Vec3,
    pub up: Vec3,
    pub eye: Vec3,
}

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
    pub fn quad(&mut self, corners: [Vec3; 4], tile: Vec2, u: [f32; 2], emission: Vec3) {
        let points = [0, 1, 2, 3].map(|i| Vertex {
            position: corners[i],
            uv: tile + vec2(u[i % 2], (i / 2) as f32) * 0.5,
            emission,
        });
        self.vertices.extend([0, 1, 2, 2, 1, 3].map(|i| points[i]));
    }

    pub fn sprite(&mut self, tile: Vec2, center: Vec3, x: Vec3, y: Vec3, color: Vec3) {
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

    pub fn triangle(&mut self, points: [Vec3; 3], uv: [Vec2; 3], emission: Vec3) {
        self.vertices.extend([0, 1, 2].map(|i| Vertex {
            position: points[i],
            uv: uv[i],
            emission,
        }));
    }

    /// Rebuild from absolute time so scrubbing and offline capture agree.
    pub fn frame(&mut self, fx: &Settings, camera: Camera, aspect: f32, time: f32) -> Mat4 {
        self.vertices.clear();
        let rotation = Quat::from_rotation_y(camera.yaw.to_radians())
            * Quat::from_rotation_x(-camera.pitch.to_radians());
        let right = rotation * Vec3::X;
        let up = rotation * Vec3::Y;
        let target = Vec3::from(fx.center);
        let fov = 30_f32.to_radians();
        let height = fx.height.max(fx.width / aspect) / camera.zoom;
        let eye = target + rotation * Vec3::Z * (height * 0.5 / (fov * 0.5).tan());
        let camera_matrix = glam::camera::rh::view::look_at_mat4(eye, target, up);
        let projection = glam::camera::rh::proj::directx::perspective(fov, aspect, 0.01, 400.);

        self.sprite(
            vec2(0., 0.5),
            target,
            right * height * aspect,
            up * height,
            vec3(0.018, 0.041, 0.087),
        );
        let view = View { right, up, eye };
        fx.kind.draw(self, fx, &view, time.rem_euclid(fx.duration));
        projection * camera_matrix
    }
}
