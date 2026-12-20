//! Sample the defender at either the current time or a particle's birth time.
//! Geometry and surface areas are static. Only rigid transforms vary per frame.
use glam::Vec3;
use skillbook::{
    actors::Pose,
    book::{Cast, hash},
    mesh::{Frame, Library, Shape, Solids},
};

const HZ: usize = 60;
const STEPS: usize = HZ * 4;
type Anchor = (Vec3, Vec3);

struct Key {
    joints: [Anchor; 16],
    parts: Vec<Frame>,
}

// Keep the same pivots and order as skillbook's Globals.joints[16..32].
fn joints(p: &Pose) -> [Anchor; 16] {
    let side = p.chest.q * Vec3::Z;
    let elbow = |i: usize| {
        let axis = p.shoulders[i].p.lerp(p.hands[i].p, 0.5);
        (p.elbows[i], (p.elbows[i] - axis).normalize_or(Vec3::Y))
    };
    let knee = |i: usize| {
        let axis = p.hip.p.lerp(p.feet[i].p, 0.5);
        (p.knees[i], (p.knees[i] - axis).normalize_or(Vec3::NEG_X))
    };
    [
        (p.root.p, Vec3::Y),
        (p.hip.p, p.hip.q * Vec3::X),
        (p.chest.p, p.chest.q * Vec3::X),
        (p.head.p, p.head.q * Vec3::Y),
        (p.feet[0].p, Vec3::Y),
        (p.feet[1].p, Vec3::Y),
        knee(0),
        knee(1),
        (p.hands[0].p, p.hands[0].q * Vec3::X),
        (p.hands[1].p, p.hands[1].q * Vec3::X),
        (p.center, p.hands[0].q * Vec3::X),
        (p.hands[1].shift(0., 0.074, 0.).p, p.hands[1].q * Vec3::X),
        elbow(0),
        elbow(1),
        (p.shoulders[0].p, side),
        (p.shoulders[1].p, -side),
    ]
}

struct Part {
    scale: Vec3,
    first_index: usize,
    face_areas: Vec<f32>,
}

// Both levels use cumulative areas. A single triangle table per part serves
// the whole body and its material or limb subsets.
#[derive(Default)]
struct Group {
    parts: Vec<usize>,
    areas: Vec<f32>,
}

impl Group {
    fn add(&mut self, part: usize, area: f32) {
        self.parts.push(part);
        self.areas
            .push(self.areas.last().copied().unwrap_or(0.) + area);
    }
}

fn pick(areas: &[f32], seed: u32) -> usize {
    let threshold = hash(seed) * areas[areas.len() - 1];
    areas.partition_point(|&area| area < threshold)
}

fn vertex(mesh: &Library, index: usize) -> Anchor {
    let vertices = bytemuck::cast_slice::<_, [f32; 6]>(&mesh.vertices);
    let [x, y, z, nx, ny, nz] = vertices[mesh.indices[index] as usize];
    (Vec3::new(x, y, z), Vec3::new(nx, ny, nz))
}

pub struct Rig {
    mesh: Library,
    keys: Vec<Key>,
    parts: Vec<Part>,
    body: Group,
    metal: Group,
    arms: [Group; 2],
    legs: [Group; 2],
}

impl Rig {
    pub fn new(motion: &Cast) -> Self {
        let mut rig = Self {
            mesh: Library::new(),
            keys: Vec::with_capacity(STEPS + 1),
            parts: Vec::new(),
            body: Group::default(),
            metal: Group::default(),
            arms: Default::default(),
            legs: Default::default(),
        };
        let mut solids = Solids::default();
        for i in 0..=STEPS {
            let pose = Pose::new(i as f32 / HZ as f32, false, &motion.target, 4.);
            solids.reset();
            pose.draw(&mut solids);
            let mut parts = Vec::with_capacity(rig.parts.len());
            for (shape, batch) in solids.batches.iter().enumerate() {
                for (slot, instance) in batch.iter().enumerate() {
                    let (scale, q, p) = instance.model.to_scale_rotation_translation();
                    if i == 0 {
                        rig.add_part(shape, slot, scale, instance.paint.w == 1.);
                    }
                    parts.push(Frame::new(p, q));
                }
            }
            debug_assert_eq!(parts.len(), rig.parts.len());
            rig.keys.push(Key {
                joints: joints(&pose),
                parts,
            });
        }
        rig
    }

    fn add_part(&mut self, shape: usize, slot: usize, scale: Vec3, metal: bool) {
        let range = &self.mesh.ranges[shape];
        let first_index = range.start as usize;
        let mut face_areas = Vec::with_capacity(range.len() / 3);
        let mut area = 0.;
        for i in (first_index..range.end as usize).step_by(3) {
            let a = vertex(&self.mesh, i).0;
            let ab = (vertex(&self.mesh, i + 1).0 - a) * scale;
            let ac = (vertex(&self.mesh, i + 2).0 - a) * scale;
            area += 0.5 * ab.cross(ac).length();
            face_areas.push(area);
        }
        let id = self.parts.len();
        self.parts.push(Part {
            scale,
            first_index,
            face_areas,
        });
        self.body.add(id, area);
        if metal {
            self.metal.add(id, area);
        }
        // Pose::draw emits both halves of each limb in leading/trailing order.
        if shape == Shape::Arm as usize || shape == Shape::Forearm as usize {
            self.arms[slot].add(id, area);
        }
        if shape == Shape::Thigh as usize || shape == Shape::Shin as usize {
            self.legs[slot].add(id, area);
        }
    }

    pub fn at(&self, name: &str, seed: u32, t: f32) -> (Vec3, Vec3) {
        let frame = t.clamp(0., 4.) * HZ as f32;
        let i = (frame as usize).min(STEPS - 1);
        let (a, b) = (&self.keys[i], &self.keys[i + 1]);
        let f = frame - i as f32;
        let group = match name {
            "body" => &self.body,
            "metal" => &self.metal,
            "arm0" => &self.arms[0],
            "arm1" => &self.arms[1],
            "leg0" => &self.legs[0],
            "leg1" => &self.legs[1],
            _ => {
                let j = match name {
                    "root" => 0,
                    "hip" => 1,
                    "chest" => 2,
                    "head" => 3,
                    "foot0" => 4,
                    "foot1" => 5,
                    "knee0" => 6,
                    "knee1" => 7,
                    "wrist0" => 8,
                    "wrist1" => 9,
                    "palm0" => 10,
                    "palm1" => 11,
                    "elbow0" => 12,
                    "elbow1" => 13,
                    "shoulder0" => 14,
                    "shoulder1" => 15,
                    _ => unreachable!("unvalidated anchor {name}"),
                };
                let (p, n) = a.joints[j];
                let (q, m) = b.joints[j];
                return (p.lerp(q, f), n.lerp(m, f).normalize_or(n));
            }
        };

        // Sampling depends only on the slot. Even when scrubbing backwards,
        // the same local position and normal stay on the same rigid part.
        let id = group.parts[pick(&group.areas, seed)];
        let part = &self.parts[id];
        let face = pick(&part.face_areas, seed ^ 0xa1b2_59fd);
        let first = part.first_index + 3 * face;
        let (p, n) = vertex(&self.mesh, first);
        let (q, m) = vertex(&self.mesh, first + 1);
        let (r, l) = vertex(&self.mesh, first + 2);
        let mut u = hash(seed ^ 0x5b3c_e091);
        let mut v = hash(seed ^ 0xe26d_04b7);
        if u + v > 1. {
            u = 1. - u;
            v = 1. - v;
        }
        let point = (p + u * (q - p) + v * (r - p)) * part.scale;
        let normal = (n + u * (m - n) + v * (l - n)) / part.scale;
        let (start, end) = (a.parts[id], b.parts[id]);
        let rotation = start.q.lerp(end.q, f);
        (
            start.p.lerp(end.p, f) + rotation * point,
            rotation * normal.normalize(),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn motion() -> Cast {
        toml::from_str(include_str!(
            "../../../../skillbook/skills/abyssal-bind/motion.toml"
        ))
        .unwrap()
    }

    #[test]
    fn pivots_match_the_rendered_target_in_world_space() {
        let cast = motion();
        let rig = Rig::new(&cast);
        for t in [0., 0.75, 1.5, 3.25, 4.] {
            let p = Pose::new(t, false, &cast.target, 4.);
            for (name, position) in [
                ("root", p.root.p),
                ("chest", p.chest.p),
                ("palm0", p.center),
                ("palm1", p.hands[1].shift(0., 0.074, 0.).p),
                ("elbow1", p.elbows[1]),
                ("shoulder0", p.shoulders[0].p),
            ] {
                assert!(rig.at(name, 42, t).0.distance(position) < 1e-6);
            }
        }
    }

    #[test]
    fn surface_slots_are_deterministic_across_seeks_and_follow_their_parts() {
        let rig = Rig::new(&motion());
        for (name, group) in [
            ("body", &rig.body),
            ("metal", &rig.metal),
            ("arm0", &rig.arms[0]),
            ("arm1", &rig.arms[1]),
            ("leg0", &rig.legs[0]),
            ("leg1", &rig.legs[1]),
        ] {
            assert_ne!(rig.at(name, 0, 0.).0, rig.at(name, 1, 0.).0);
            for seed in 0..64 {
                let (p, n) = rig.at(name, seed, 1.237);
                assert!(p.is_finite() && n.is_normalized());
                let id = group.parts[pick(&group.areas, seed)];
                let local = |time: usize| {
                    let part = rig.keys[time * HZ].parts[id];
                    let point = rig.at(name, seed, time as f32).0;
                    part.q.conjugate() * (point - part.p)
                };
                assert!(local(0).distance(local(2)) < 1e-5);
                assert_eq!((p, n), rig.at(name, seed, 1.237));
            }
        }
    }
}
