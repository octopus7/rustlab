//! A small library of turned solids. Geometry is uploaded once, then instanced.
//! Every moving piece gets a single rigid transform. The dimensions of each
//! carved component are fixed in its own coordinate system.
use bytemuck::{Pod, Zeroable};
use glam::{Mat3, Mat4, Quat, Vec3, Vec4, vec3};
use std::{
    f32::consts::{PI, TAU},
    ops::Range,
};

#[derive(Clone, Copy)]
#[repr(usize)]
pub enum Shape {
    Sphere,
    Bead,
    Drum,
    Coin,
    Head,
    Jaw,
    Chest,
    Hip,
    Arm,
    Forearm,
    Thigh,
    Shin,
    Foot,
    Palm,
    Finger,
    Gem,
    Swift,
    Spire,
    Cube,
    Plinth,
    Hex,
    Slab,
    Spell,
}

pub const COUNT: usize = Shape::Spell as usize + 1;

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
pub struct Vertex {
    position: [f32; 3],
    normal: [f32; 3],
}

#[derive(Default)]
pub struct Library {
    pub vertices: Vec<Vertex>,
    pub indices: Vec<u32>,
    pub ranges: Vec<Range<u32>>,
}

#[derive(Clone, Copy)]
struct Row {
    y: f32,
    rx: f32,
    rz: f32,
    offset: f32,
}

impl Row {
    fn point(self, angle: f32) -> Vec3 {
        vec3(
            self.offset + self.rx * angle.cos(),
            self.y,
            self.rz * angle.sin(),
        )
    }
}

impl Library {
    fn vertex(&mut self, position: Vec3, normal: Vec3) -> u32 {
        self.vertices.push(Vertex {
            position: position.to_array(),
            normal: normal.to_array(),
        });
        self.vertices.len() as u32 - 1
    }
    fn face(&mut self, a: Vec3, b: Vec3, c: Vec3) {
        let n = (b - a).cross(c - a).normalize();
        let i = self.vertex(a, n);
        self.vertex(b, n);
        self.vertex(c, n);
        self.indices.extend([i, i + 1, i + 2]);
    }
    // Local Y is the spindle axis. An eccentric cut on X shapes toes, chins and calves.
    fn turn(&mut self, profile: &[Row], steps: u32, flat: bool) {
        let start = self.vertices.len() as u32;
        for (i, &row) in profile.iter().enumerate() {
            let prev = profile[i.saturating_sub(1)];
            let next = profile[(i + 1).min(profile.len() - 1)];
            for j in 0..steps {
                let a = TAU * j as f32 / steps as f32;
                let b = TAU * (j + 1) as f32 / steps as f32;
                let p = row.point(a);
                if flat {
                    if i + 1 < profile.len() {
                        self.face(p, next.point(a), next.point(b));
                        self.face(p, next.point(b), row.point(b));
                    }
                } else {
                    let tangent = vec3(-row.rx * a.sin(), 0., row.rz * a.cos());
                    let n = (next.point(a) - prev.point(a)).cross(tangent).normalize();
                    self.vertex(p, n);
                    if i + 1 < profile.len() {
                        let k = start + i as u32 * steps;
                        let v = k + j;
                        let w = k + (j + 1) % steps;
                        self.indices
                            .extend([v, v + steps, w + steps, v, w + steps, w]);
                    }
                }
            }
        }
    }

    fn ellipsoid(&mut self, steps: u32, rows: u32) {
        let profile = (0..=rows)
            .map(|i| {
                let a = (i as f32 / rows as f32 - 0.5) * (PI - 0.0002);
                Row {
                    y: a.sin(),
                    rx: a.cos(),
                    rz: a.cos(),
                    offset: 0.,
                }
            })
            .collect::<Vec<_>>();
        self.turn(&profile, steps, false);
    }

    fn lathe(&mut self, rows: &[[f32; 4]], steps: u32, flat: bool) {
        let profile = rows
            .iter()
            .map(|&[y, rx, rz, offset]| Row { y, rx, rz, offset })
            .collect::<Vec<_>>();
        self.turn(&profile, steps, flat);
    }

    fn simple(&mut self, rows: &[[f32; 2]], steps: u32, flat: bool) {
        let profile = rows
            .iter()
            .map(|&[y, r]| Row {
                y,
                rx: r,
                rz: r,
                offset: 0.,
            })
            .collect::<Vec<_>>();
        self.turn(&profile, steps, flat);
    }

    fn drum(&mut self, steps: u32, edge: f32) {
        self.simple(
            &[
                [-0.5, 0.0001],
                [-0.5, 1. - edge],
                [-0.496, 1. - edge * 0.47],
                [-0.46, 1.],
                [0.46, 1.],
                [0.496, 1. - edge * 0.47],
                [0.5, 1. - edge],
                [0.5, 0.0001],
            ],
            steps,
            false,
        );
    }

    fn cube(&mut self) {
        for (x, y, z) in [
            (Vec3::X, Vec3::Y, Vec3::Z),
            (Vec3::Y, Vec3::Z, Vec3::X),
            (Vec3::Z, Vec3::X, Vec3::Y),
        ] {
            for s in [-1., 1.] {
                let a = 0.5 * (z * s - x * s - y);
                let b = a + x * s;
                self.face(a, b, b + y);
                self.face(a, b + y, a + y);
            }
        }
    }

    pub fn new() -> Self {
        use Shape::*;
        let mut l = Self::default();
        let mut shape = |id: Shape, build: fn(&mut Self)| {
            assert_eq!(l.ranges.len(), id as usize);
            let start = l.indices.len() as u32;
            build(&mut l);
            l.ranges.push(start..l.indices.len() as u32);
        };
        shape(Sphere, |l| l.ellipsoid(32, 22));
        shape(Bead, |l| l.ellipsoid(14, 10));
        shape(Drum, |l| l.drum(40, 0.055));
        shape(Coin, |l| l.drum(20, 0.11));
        shape(Head, |l| {
            l.lathe(
                &[
                    [-0.127, 0.001, 0.001, 0.037],
                    [-0.126, 0.026, 0.028, 0.036],
                    [-0.118, 0.048, 0.047, 0.032],
                    [-0.094, 0.070, 0.064, 0.022],
                    [-0.061, 0.088, 0.080, 0.009],
                    [-0.030, 0.100, 0.089, 0.003],
                    [0.010, 0.108, 0.095, 0.000],
                    [0.048, 0.106, 0.094, -0.004],
                    [0.076, 0.096, 0.088, -0.006],
                    [0.097, 0.078, 0.074, -0.006],
                    [0.116, 0.051, 0.047, -0.006],
                    [0.125, 0.024, 0.022, -0.005],
                    [0.127, 0.001, 0.001, -0.005],
                ],
                48,
                false,
            )
        });
        shape(Jaw, |l| {
            l.simple(
                &[
                    [-0.5, 0.01],
                    [-0.45, 0.71],
                    [-0.30, 0.91],
                    [-0.24, 0.94],
                    [0.20, 1.],
                    [0.36, 0.92],
                    [0.46, 0.82],
                    [0.5, 0.01],
                ],
                36,
                false,
            )
        });
        shape(Chest, |l| {
            l.lathe(
                &[
                    [0.000, 0.001, 0.001, 0.000],
                    [0.002, 0.077, 0.108, -0.008],
                    [0.010, 0.089, 0.124, -0.007],
                    [0.027, 0.095, 0.129, -0.006],
                    [0.082, 0.106, 0.143, -0.002],
                    [0.144, 0.119, 0.163, 0.002],
                    [0.205, 0.129, 0.182, 0.004],
                    [0.244, 0.129, 0.187, 0.005],
                    [0.281, 0.119, 0.184, 0.003],
                    [0.313, 0.104, 0.167, -0.001],
                    [0.342, 0.083, 0.131, -0.002],
                    [0.357, 0.069, 0.096, -0.001],
                    [0.361, 0.061, 0.076, 0.000],
                    [0.362, 0.001, 0.001, 0.000],
                ],
                48,
                false,
            )
        });
        shape(Hip, |l| {
            l.lathe(
                &[
                    [-0.100, 0.001, 0.001, -0.009],
                    [-0.096, 0.047, 0.055, -0.009],
                    [-0.076, 0.077, 0.094, -0.009],
                    [-0.043, 0.101, 0.127, -0.008],
                    [-0.010, 0.113, 0.151, -0.006],
                    [0.026, 0.111, 0.161, -0.004],
                    [0.072, 0.099, 0.148, -0.002],
                    [0.099, 0.089, 0.131, 0.000],
                    [0.108, 0.076, 0.118, 0.000],
                    [0.109, 0.001, 0.001, 0.000],
                ],
                40,
                false,
            )
        });
        // Axial ranges are normalized along the joint-to-joint distance. The
        // inset at either end intentionally leaves the bearing exposed.
        shape(Arm, |l| {
            l.simple(
                &[
                    [0.16, 0.002],
                    [0.17, 0.053],
                    [0.21, 0.066],
                    [0.27, 0.069],
                    [0.39, 0.067],
                    [0.57, 0.062],
                    [0.75, 0.056],
                    [0.82, 0.054],
                    [0.85, 0.051],
                    [0.86, 0.003],
                ],
                32,
                false,
            )
        });
        shape(Forearm, |l| {
            l.simple(
                &[
                    [0.12, 0.002],
                    [0.13, 0.050],
                    [0.19, 0.057],
                    [0.29, 0.059],
                    [0.45, 0.055],
                    [0.64, 0.047],
                    [0.82, 0.039],
                    [0.91, 0.038],
                    [0.93, 0.035],
                    [0.94, 0.002],
                ],
                32,
                false,
            )
        });
        shape(Thigh, |l| {
            l.lathe(
                &[
                    [0.110, 0.001, 0.001, 0.000],
                    [0.121, 0.077, 0.068, 0.000],
                    [0.155, 0.093, 0.081, 0.000],
                    [0.241, 0.096, 0.084, 0.001],
                    [0.372, 0.093, 0.082, 0.005],
                    [0.564, 0.082, 0.076, 0.009],
                    [0.730, 0.071, 0.067, 0.006],
                    [0.855, 0.065, 0.061, 0.000],
                    [0.884, 0.061, 0.058, 0.000],
                    [0.890, 0.001, 0.001, 0.000],
                ],
                36,
                false,
            )
        });
        shape(Shin, |l| {
            l.lathe(
                &[
                    [0.106, 0.001, 0.001, 0.000],
                    [0.116, 0.062, 0.057, 0.000],
                    [0.160, 0.067, 0.062, -0.001],
                    [0.290, 0.073, 0.067, -0.010],
                    [0.403, 0.072, 0.066, -0.014],
                    [0.520, 0.063, 0.060, -0.012],
                    [0.650, 0.051, 0.052, -0.007],
                    [0.803, 0.042, 0.044, -0.003],
                    [0.890, 0.041, 0.042, 0.000],
                    [0.918, 0.039, 0.040, 0.000],
                    [0.922, 0.001, 0.001, 0.000],
                ],
                32,
                false,
            )
        });
        shape(Foot, |l| {
            l.lathe(
                &[
                    [0.001, 0.001, 0.001, 0.058],
                    [0.001, 0.123, 0.054, 0.064],
                    [0.006, 0.132, 0.060, 0.065],
                    [0.020, 0.136, 0.061, 0.063],
                    [0.035, 0.130, 0.059, 0.060],
                    [0.049, 0.116, 0.056, 0.048],
                    [0.060, 0.094, 0.053, 0.025],
                    [0.078, 0.071, 0.051, 0.005],
                    [0.089, 0.056, 0.045, 0.000],
                    [0.092, 0.001, 0.001, 0.000],
                ],
                36,
                false,
            )
        });
        shape(Palm, |l| {
            l.lathe(
                &[
                    [0.010, 0.003, 0.003, 0.000],
                    [0.016, 0.026, 0.028, 0.000],
                    [0.041, 0.027, 0.039, 0.000],
                    [0.075, 0.023, 0.043, 0.000],
                    [0.091, 0.018, 0.040, 0.000],
                    [0.098, 0.003, 0.009, 0.000],
                ],
                20,
                false,
            )
        });
        shape(Finger, |l| {
            l.simple(
                &[
                    [-0.07, 0.02],
                    [0.01, 0.82],
                    [0.16, 1.0],
                    [0.68, 0.91],
                    [0.87, 0.82],
                    [0.98, 0.56],
                    [1.02, 0.05],
                ],
                12,
                false,
            )
        });
        shape(Gem, |l| {
            l.simple(
                &[
                    [-1., 0.001],
                    [-0.12, 0.94],
                    [0.01, 1.],
                    [0.32, 0.76],
                    [1., 0.001],
                ],
                6,
                true,
            )
        });
        // Faceted crystal body. The forward axis runs up the spindle,
        // tapering from the tail to a raised breast, throat and brow.
        shape(Swift, |l| {
            l.lathe(
                &[
                    [-0.226, 0.001, 0.001, 0.019],
                    [-0.122, 0.031, 0.038, 0.004],
                    [-0.046, 0.058, 0.055, -0.003],
                    [0.034, 0.067, 0.062, -0.007],
                    [0.088, 0.054, 0.052, 0.003],
                    [0.108, 0.046, 0.042, 0.021],
                    [0.149, 0.051, 0.046, 0.028],
                    [0.183, 0.037, 0.034, 0.025],
                    [0.201, 0.013, 0.016, 0.017],
                    [0.203, 0.001, 0.001, 0.015],
                ],
                10,
                true,
            )
        });
        shape(Spire, |l| {
            l.simple(
                &[
                    [0., 0.001],
                    [0.005, 0.96],
                    [0.075, 1.],
                    [0.08, 0.83],
                    [0.65, 0.76],
                    [0.82, 0.60],
                    [0.90, 0.51],
                    [1.0, 0.001],
                ],
                8,
                true,
            )
        });
        shape(Cube, |l| l.cube());
        shape(Plinth, |l| l.drum(192, 0.004));
        shape(Hex, |l| {
            l.simple(
                &[
                    [-0.5, 0.0001],
                    [-0.5, 0.95],
                    [-0.40, 1.],
                    [0.38, 1.],
                    [0.5, 0.91],
                    [0.5, 0.0001],
                ],
                6,
                true,
            )
        });
        shape(Slab, |l| {
            l.simple(
                &[
                    [-0.5, 0.0001],
                    [-0.5, 0.98],
                    [-0.45, 1.],
                    [0.45, 1.],
                    [0.5, 0.98],
                    [0.5, 0.0001],
                ],
                12,
                true,
            )
        });
        l.ranges.push(0..0);
        l
    }

    // One grid per surface. Its (u, v, copy) and kind drive the skill vertex program.
    pub fn grids(&mut self, grids: &[[u32; 4]]) {
        let start = self.indices.len() as u32;
        for &[kind, count, cols, rows] in grids {
            for copy in 0..count {
                let offset = self.vertices.len() as u32;
                for y in 0..=rows {
                    for x in 0..=cols {
                        self.vertices.push(Vertex {
                            position: [x as f32 / cols as f32, y as f32 / rows as f32, copy as f32],
                            normal: [kind as f32, 0., 0.],
                        });
                        if x < cols && y < rows {
                            let a = offset + y * (cols + 1) + x;
                            let b = a + cols + 1;
                            self.indices
                                .extend_from_slice(&[a, a + 1, b, b, a + 1, b + 1]);
                        }
                    }
                }
            }
        }
        self.ranges[Shape::Spell as usize] = start..self.indices.len() as u32;
    }
}

#[derive(Clone, Copy, Pod, Zeroable)]
#[repr(C)]
pub struct Instance {
    pub model: Mat4,
    pub paint: Vec4,
}

#[derive(Clone, Copy)]
pub struct Surface(pub Vec3, pub f32);
impl Surface {
    pub const fn wood(rgb: Vec3) -> Self {
        Self(rgb, 0.)
    }
    pub const fn metal(rgb: Vec3) -> Self {
        Self(rgb, 1.)
    }
    pub const fn enamel(rgb: Vec3) -> Self {
        Self(rgb, 2.)
    }
    pub const fn light(rgb: Vec3) -> Self {
        Self(rgb, 3.)
    }
    pub const fn stone(rgb: Vec3) -> Self {
        Self(rgb, 4.)
    }
    pub const fn floor(rgb: Vec3) -> Self {
        Self(rgb, 5.)
    }
}

pub const GOLD: Surface = Surface::metal(vec3(0.90, 0.53, 0.19));
pub const BRONZE: Surface = Surface::metal(vec3(0.33, 0.15, 0.055));
pub const STEEL: Surface = Surface::metal(vec3(0.074, 0.050, 0.042));

#[derive(Clone, Copy, Default)]
pub struct Frame {
    pub p: Vec3,
    pub q: Quat,
}

impl Frame {
    pub fn new(p: Vec3, q: Quat) -> Self {
        Self { p, q }
    }
    pub fn at(p: Vec3) -> Self {
        Self::new(p, Quat::IDENTITY)
    }
    pub fn axis(p: Vec3, y: Vec3, front: Vec3) -> Self {
        let y = y.normalize();
        let z = front
            .cross(y)
            .try_normalize()
            .unwrap_or_else(|| y.any_orthonormal_vector());
        let x = y.cross(z);
        Self::new(p, Quat::from_mat3(&Mat3::from_cols(x, y, z)))
    }
    pub fn pos(self, p: Vec3) -> Vec3 {
        self.p + self.q * p
    }
    pub fn offset(self, p: Vec3) -> Self {
        Self::new(self.pos(p), self.q)
    }
    pub fn shift(self, x: f32, y: f32, z: f32) -> Self {
        self.offset(vec3(x, y, z))
    }
    pub fn turn(self, q: Quat) -> Self {
        Self::new(self.p, self.q * q)
    }
    pub fn x(self, angle: f32) -> Self {
        self.turn(Quat::from_rotation_x(angle))
    }
    pub fn y(self, angle: f32) -> Self {
        self.turn(Quat::from_rotation_y(angle))
    }
    pub fn z(self, angle: f32) -> Self {
        self.turn(Quat::from_rotation_z(angle))
    }
}

pub struct Solids {
    pub batches: [Vec<Instance>; COUNT],
}
impl Default for Solids {
    fn default() -> Self {
        Self {
            batches: std::array::from_fn(|_| Vec::with_capacity(48)),
        }
    }
}
impl Solids {
    pub fn reset(&mut self) {
        for batch in &mut self.batches {
            batch.clear()
        }
    }
    pub fn add(&mut self, shape: Shape, loc: Frame, size: Vec3, paint: Surface) {
        let batch = &mut self.batches[shape as usize];
        // Every piece of timber is cut at a different point in the grain.
        let material = if paint.1 == 0. {
            0.48 * (batch.len() as f32 * 0.618034).fract()
        } else {
            paint.1
        };
        batch.push(Instance {
            model: Mat4::from_scale_rotation_translation(size, loc.q, loc.p),
            paint: paint.0.extend(material),
        })
    }
    pub fn sphere(&mut self, loc: Frame, r: f32, paint: Surface) {
        self.add(Shape::Sphere, loc, Vec3::splat(r), paint)
    }
    pub fn bead(&mut self, p: Vec3, r: f32, paint: Surface) {
        self.add(Shape::Bead, Frame::at(p), Vec3::splat(r), paint)
    }
    pub fn drum(&mut self, loc: Frame, r: f32, h: f32, paint: Surface) {
        self.add(Shape::Drum, loc, vec3(r, h, r), paint)
    }
    pub fn coin(&mut self, loc: Frame, r: f32, h: f32, paint: Surface) {
        self.add(Shape::Coin, loc, vec3(r, h, r), paint)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn all_surfaces_have_unit_normals_and_valid_indices() {
        let library = Library::new();
        assert_eq!(library.ranges.len(), COUNT);
        assert!(
            library
                .vertices
                .iter()
                .all(|v| Vec3::from_array(v.normal).is_normalized())
        );
        assert!(
            library
                .indices
                .iter()
                .all(|&i| (i as usize) < library.vertices.len())
        );
    }
}
