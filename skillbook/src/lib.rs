//! The stage and its viewer share one rig and one renderer with General SFX.
pub mod actors;
pub mod book;
pub mod camera;
pub mod capture;
pub mod language;
pub mod mesh;
mod page;
pub mod player;
pub mod render;
mod stage;

#[derive(Clone, Copy)]
pub struct Shot {
    pub time: f32,
    pub camera: camera::Camera,
}
