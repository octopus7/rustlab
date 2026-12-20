mod chain_lightning;
mod crescent_slash;
mod fireball;
mod healing_light;
mod starwell;

use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};

#[derive(Clone, Copy, Default, Debug, PartialEq, serde::Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum Kind {
    #[default]
    Starwell,
    CrescentSlash,
    ChainLightning,
    HealingLight,
    Fireball,
}

impl Kind {
    pub fn controls(self) -> &'static [Control] {
        match self {
            Self::Starwell => starwell::CONTROLS,
            Self::CrescentSlash => crescent_slash::CONTROLS,
            Self::ChainLightning => chain_lightning::CONTROLS,
            Self::HealingLight => healing_light::CONTROLS,
            Self::Fireball => fireball::CONTROLS,
        }
    }

    pub fn draw(self, mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
        match self {
            Self::Starwell => starwell::draw(mesh, fx, view, time),
            Self::CrescentSlash => crescent_slash::draw(mesh, fx, view, time),
            Self::ChainLightning => chain_lightning::draw(mesh, fx, view, time),
            Self::HealingLight => healing_light::draw(mesh, fx, view, time),
            Self::Fireball => fireball::draw(mesh, fx, view, time),
        }
    }
}
