use crate::effect::{Camera, Settings};
use bytemuck::{Pod, Zeroable};
use glam::{Mat4, Quat, Vec2, Vec3, vec2, vec3};

pub struct View {
    pub right: Vec3,
    pub up: Vec3,
    pub eye: Vec3,
}

/// Distances are measured along the entire unwrapped blade, in UV units.
#[derive(Clone, Copy)]
pub struct Trail {
    pub scroll: f32,
    pub head: f32,
    pub tail: f32,
    pub feather: f32,
}

#[derive(Clone, Copy)]
pub struct Fire {
    pub heat: f32,
    pub gain: f32,
    pub variation: f32,
}

// The material and its parameters are constant across a primitive. This lets
// the same draw call interleave additive light and translucent smoke in order.
#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Material {
    kind: u32,
    params: [f32; 4],
}

impl Material {
    const LIGHT: Self = Self {
        kind: 0,
        params: [0.; 4],
    };

    fn fire(fire: Fire) -> Self {
        Self {
            kind: 1,
            params: [fire.heat, fire.gain, fire.variation, 0.],
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
pub struct Vertex {
    position: Vec3,
    uv: Vec2,
    emission: Vec3,
    material: Material,
}

#[derive(Default)]
pub struct Mesh {
    pub vertices: Vec<Vertex>,
}

impl Mesh {
    fn strip(
        &mut self,
        corners: [Vec3; 4],
        tile: Vec2,
        u: [f32; 2],
        emission: Vec3,
        material: Material,
    ) {
        let points = [0, 1, 2, 3].map(|i| Vertex {
            position: corners[i],
            uv: tile + vec2(u[i % 2], (i / 2) as f32) * 0.5,
            emission,
            material,
        });
        self.vertices.extend([0, 1, 2, 2, 1, 3].map(|i| points[i]));
    }

    pub fn quad(&mut self, corners: [Vec3; 4], tile: Vec2, u: [f32; 2], emission: Vec3) {
        self.strip(corners, tile, u, emission, Material::LIGHT);
    }

    pub fn uv_trail(
        &mut self,
        corners: [Vec3; 4],
        tile: Vec2,
        u: [f32; 2],
        emission: Vec3,
        trail: Trail,
    ) {
        // Keep the tile index separate so the sampler never wraps into a neighbor.
        let index = (tile.x * 2. + tile.y * 4.) as u32;
        self.strip(
            corners,
            Vec2::ZERO,
            u,
            emission,
            Material {
                kind: 3 + index,
                params: [trail.scroll, trail.head, trail.tail, trail.feather],
            },
        );
    }

    pub fn flame(&mut self, corners: [Vec3; 4], tile: Vec2, u: [f32; 2], fire: Fire) {
        self.strip(corners, tile, u, Vec3::ONE, Material::fire(fire));
    }

    fn corners(center: Vec3, x: Vec3, y: Vec3) -> [Vec3; 4] {
        [
            center - x + y,
            center + x + y,
            center - x - y,
            center + x - y,
        ]
    }

    pub fn sprite(&mut self, tile: Vec2, center: Vec3, x: Vec3, y: Vec3, color: Vec3) {
        self.quad(Self::corners(center, x, y), tile, [0., 1.], color);
    }

    pub fn fire_sprite(&mut self, tile: Vec2, center: Vec3, x: Vec3, y: Vec3, fire: Fire) {
        self.flame(Self::corners(center, x, y), tile, [0., 1.], fire);
    }

    /// The two flame sequences occupy cells 0..15 and 16..31.
    pub fn fire_card(
        &mut self,
        center: Vec3,
        x: Vec3,
        y: Vec3,
        fire: Fire,
        frame: f32,
        opacity: f32,
    ) {
        self.strip(
            Self::corners(center, x, y),
            Vec2::ZERO,
            [0., 1.],
            Vec3::splat(opacity),
            Material {
                kind: 8,
                params: [fire.heat, fire.gain, fire.variation, frame.clamp(0., 31.)],
            },
        );
    }

    pub fn smoke_card(
        &mut self,
        center: Vec3,
        x: Vec3,
        y: Vec3,
        color: Vec3,
        frame: f32,
        opacity: f32,
    ) {
        self.strip(
            Self::corners(center, x, y),
            Vec2::ZERO,
            [0., 1.],
            color,
            Material {
                kind: 9,
                params: [opacity, 0., 0., frame.clamp(32., 63.)],
            },
        );
    }

    pub fn solid_triangle(&mut self, points: [Vec3; 3], color: Vec3, opacity: f32) {
        self.vertices.extend(points.map(|position| Vertex {
            position,
            uv: Vec2::ZERO,
            emission: color,
            material: Material {
                kind: 10,
                params: [opacity, 0., 0., 0.],
            },
        }));
    }

    pub fn smoke(&mut self, tile: Vec2, center: Vec3, x: Vec3, y: Vec3, color: Vec3, opacity: f32) {
        self.strip(
            Self::corners(center, x, y),
            tile,
            [0., 1.],
            color,
            Material {
                kind: 2,
                params: [opacity, 0., 0., 0.],
            },
        );
    }

    pub fn triangle(&mut self, points: [Vec3; 3], uv: [Vec2; 3], emission: Vec3) {
        self.vertices.extend([0, 1, 2].map(|i| Vertex {
            position: points[i],
            uv: uv[i],
            emission,
            material: Material::LIGHT,
        }));
    }

    fn floor(&mut self) {
        // World coordinates in metres keep the reference squares the same size
        // across effects, independent of the camera angle and magnification.
        let points = [vec2(-8., -8.), vec2(8., -8.), vec2(-8., 8.), vec2(8., 8.)];
        self.vertices.extend([0, 1, 2, 2, 1, 3].map(|i| Vertex {
            position: vec3(points[i].x, 0., points[i].y),
            uv: points[i],
            emission: vec3(0.024, 0.037, 0.057),
            material: Material {
                kind: 7,
                params: [0.; 4],
            },
        }));
    }

    /// Rebuild from absolute time so scrubbing and offline capture agree.
    pub fn frame(&mut self, fx: &Settings, camera: Camera, aspect: f32, time: f32) -> Mat4 {
        self.build(fx, camera, aspect, time, true)
    }

    /// Do not export the viewer's vignette or reference grid into game assets.
    pub fn effect_frame(&mut self, fx: &Settings, camera: Camera, time: f32) {
        self.build(fx, camera, 16. / 9., time, false);
    }

    fn build(
        &mut self,
        fx: &Settings,
        camera: Camera,
        aspect: f32,
        time: f32,
        backdrop: bool,
    ) -> Mat4 {
        self.vertices.clear();
        let rotation = Quat::from_rotation_y(camera.yaw.to_radians())
            * Quat::from_rotation_x(-camera.pitch.to_radians());
        let right = rotation * Vec3::X;
        let up = rotation * Vec3::Y;
        let target = Vec3::from(fx.center);
        let fov = 30_f32.to_radians();
        let height = fx.height.max(fx.frame_width() / aspect) / camera.zoom;
        let eye = target + rotation * Vec3::Z * (height * 0.5 / (fov * 0.5).tan());
        let camera_matrix = glam::camera::rh::view::look_at_mat4(eye, target, up);
        let projection = glam::camera::rh::proj::directx::perspective(fov, aspect, 0.01, 400.);

        if backdrop {
            self.sprite(
                vec2(0., 0.5),
                target,
                right * height * aspect,
                up * height,
                vec3(0.018, 0.041, 0.087),
            );
            if camera.floor {
                self.floor();
            }
        }
        let view = View { right, up, eye };
        fx.kind.draw(self, fx, &view, time.rem_euclid(fx.duration));
        projection * camera_matrix
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;

    #[test]
    fn slash_scrolls_on_a_fixed_arc_and_cuts_twice() -> anyhow::Result<()> {
        let args = crate::Args::try_parse_from(["classicfx"])?;
        let fx = crate::Effect::load(&args.root.join("crescent-slash"))?.settings;
        let mut mesh = Mesh::default();
        let mut trail = |time| {
            mesh.frame(&fx, args.camera, 16. / 9., time);
            mesh.vertices
                .iter()
                .copied()
                .filter(|v| (3..=6).contains(&v.material.kind))
                .collect::<Vec<_>>()
        };
        let swing = fx.param("swing");
        let start = trail(fx.duration - swing * 0.75);
        let end = trail(fx.duration - swing * 0.25);
        assert!(!start.is_empty());
        assert_eq!(start.len(), end.len());
        for (a, b) in start.iter().zip(&end) {
            assert_eq!(
                (a.position, a.uv, a.material.kind),
                (b.position, b.uv, b.material.kind)
            );
            assert_ne!(a.material.params[0], b.material.params[0]); // UV scroll
            assert!(a.material.params[1] < b.material.params[1]); // leading edge
        }
        let second = fx.param("interval");
        assert!(!trail(0.).is_empty());
        assert!(trail(second / 2.).is_empty());
        assert!(!trail(second).is_empty());
        assert!(trail(second + fx.param("fade") + 0.01).is_empty());
        Ok(())
    }
}
