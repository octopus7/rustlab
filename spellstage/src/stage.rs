use crate::{
    mesh::*,
    timeline::{DURATION, hash},
};
use glam::{Vec3, vec3};
use std::f32::consts::TAU;

pub const LANTERNS: u32 = 6;
pub fn lantern(i: u32, time: f32) -> (Frame, Frame) {
    let a = TAU * (i as f32 + 0.52) / LANTERNS as f32 - 0.075;
    let base = Frame::default()
        .y(a)
        .shift(0., 0., 9.52 + hash(i + 10) * 1.24);
    let h = 0.812 + hash(i + 67) * 0.831;
    let top = base.shift(0., h, 0.);
    let crystal = top
        .shift(
            0.,
            0.475 + 0.041 * (time * TAU / DURATION + 2.4 * i as f32).sin(),
            0.,
        )
        .y(time * TAU / DURATION);
    (top, crystal)
}

pub fn draw(solids: &mut Solids, time: f32) {
    let stone = Surface::stone(vec3(0.064, 0.089, 0.129));
    let slate = Surface::stone(vec3(0.044, 0.061, 0.084));
    let dark = Surface::metal(vec3(0.11, 0.070, 0.043));
    let rim = Surface::metal(vec3(0.476, 0.254, 0.097));
    let floor = Surface::floor(vec3(0.021, 0.034, 0.059));
    let filament = Surface::light(vec3(0.12, 0.56, 0.65));
    for (y, r, h, mat) in [
        (-0.060, 3.48, 0.120, floor),
        (-0.131, 3.50, 0.031, rim),
        (-0.209, 3.470, 0.150, dark),
        (-0.227, 3.487, 0.017, filament),
        (-0.301, 3.590, 0.049, rim),
        (-0.411, 3.674, 0.169, slate),
        (-0.532, 3.824, 0.083, stone),
        (-0.615, 3.843, 0.084, dark),
        (-0.724, 4.05, 0.148, slate),
        (-0.827, 4.072, 0.064, rim),
        (-1.431, 3.89, 1.21, slate),
    ] {
        solids.add(Shape::Plinth, Frame::at(Vec3::Y * y), vec3(r, h, r), mat);
    }
    for i in 0..32 {
        let rim_frame = Frame::default()
            .y(TAU * i as f32 / 32.)
            .shift(0., -0.331, 3.596);
        solids.add(Shape::Cube, rim_frame, vec3(0.151, 0.405, 0.105), dark);
        solids.add(
            Shape::Gem,
            rim_frame.shift(0., 0.069, 0.060),
            vec3(0.075, 0.106, 0.047),
            rim,
        );
        solids.add(
            Shape::Gem,
            rim_frame.shift(0., 0.069, 0.079),
            vec3(0.041, 0.066, 0.041),
            filament,
        );
    }
    // Beyond the balcony the towers and hanging lights recede into the fog.
    for i in 0..LANTERNS {
        let (top, crystal) = lantern(i, time);
        let radius = 0.261 + hash(i + 200) * 0.125;
        solids.add(
            Shape::Slab,
            top.shift(0., -3.55, 0.),
            vec3(radius, 7., radius),
            slate,
        );
        for (dy, r, height, mat) in [
            (-0.56, 1.04, 0.086, rim),
            (-0.40, 1.14, 0.24, stone),
            (-0.27, 1.17, 0.029, dark),
            (-0.16, 1.32, 0.186, stone),
            (-0.051, 1.37, 0.033, rim),
            (-0.016, 1.42, 0.038, slate),
        ] {
            solids.add(
                Shape::Slab,
                top.shift(0., dy, 0.),
                vec3(r * radius, height, r * radius),
                mat,
            );
        }
        solids.add(
            Shape::Gem,
            crystal,
            vec3(0.094, 0.208, 0.094),
            Surface::light(vec3(4.66, 1.73, 0.44)),
        );
        for d in [-1., 1.] {
            let post = top.shift(d * radius * 1.22, 0., 0.).z(d * 0.204);
            solids.add(Shape::Spire, post, vec3(0.076, 0.676, 0.076), dark);
            solids.drum(post.shift(0., 0.09, 0.), 0.069, 0.029, rim);
            solids.drum(post.shift(0., 0.47, 0.), 0.052, 0.033, rim);
        }
        for k in 0..6 {
            let rib = top.y(k as f32 * TAU / 6.).shift(0., -2.61, radius * 0.994);
            solids.add(Shape::Cube, rib, vec3(0.063, 4.28, 0.079), dark);
            solids.add(
                Shape::Cube,
                rib.shift(0., 0.87, 0.043),
                vec3(0.021, 2.12, 0.014),
                filament,
            );
            solids.add(
                Shape::Gem,
                rib.shift(0., 1.856, 0.024),
                vec3(0.109, 0.256, 0.089),
                rim,
            );
        }
    }
    for i in 0..78 {
        let a = TAU * (i as f32 + hash(i + 801) * 0.57) / 78.;
        let base = Frame::default()
            .y(a)
            .shift(0., -8., 14. + hash(i + 1123) * 12.);
        let height = 5.1 + hash(i + 660) * 4.61;
        let w = 0.36 + hash(i + 245) * 0.91;
        solids.add(Shape::Spire, base, vec3(w, height, w), slate);
        if i % 3 == 0 {
            let tower = base.shift(0., height * 0.78, 0.);
            solids.add(Shape::Slab, tower, vec3(w * 0.81, 0.296, w * 0.81), dark);
            for d in [-1., 1.] {
                solids.add(
                    Shape::Spire,
                    tower.shift(w * 0.53 * d, 0., 0.),
                    vec3(w * 0.139, height * 0.146, w * 0.139),
                    slate,
                );
            }
        }
    }
}
