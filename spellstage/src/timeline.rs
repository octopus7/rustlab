//! Every cue is evaluated directly from time, so seeking and a continuous
//! performance produce identical poses, trails, and particle ages.
pub const DURATION: f32 = 8.;
pub const CAST: f32 = 2.40;
pub const CONTACT: f32 = 3.65;
pub const BREAK: f32 = 4.12;
pub const CUES: [(&str, f32); 6] = [
    ("Gather", 0.),
    ("Attune", 1.17),
    ("Release", CAST),
    ("Guard", CONTACT),
    ("Fracture", BREAK),
    ("Recover", 5.65),
];

pub fn ramp(t: f32, a: f32, b: f32) -> f32 {
    ((t - a) / (b - a)).clamp(0., 1.)
}
pub fn ease(t: f32, a: f32, b: f32) -> f32 {
    let u = ramp(t, a, b);
    u * u * (3. - 2. * u)
}
pub fn pulse(t: f32, a: f32, b: f32, c: f32, d: f32) -> f32 {
    ease(t, a, b) * (1. - ease(t, c, d))
}
pub fn hash(i: u32) -> f32 {
    let mut n = i.wrapping_mul(747796405).wrapping_add(2891336453);
    n = ((n >> ((n >> 28) + 4)) ^ n).wrapping_mul(277803737);
    ((n >> 22) ^ n) as f32 / 4294967296.
}
