mod chain_lightning;
mod crescent_slash;
mod fireball;
mod ground_slam;
mod healing_light;
mod ice_spikes;
mod impact_flash;
mod poison_mist;
mod starwell;
mod whirlwind;

use crate::{
    effect::{Control, Settings},
    mesh::{Mesh, View},
};

#[derive(Clone, Copy, Default, Debug, PartialEq, serde::Deserialize, serde::Serialize)]
#[serde(rename_all = "kebab-case")]
pub enum Kind {
    #[default]
    Starwell,
    CrescentSlash,
    ChainLightning,
    HealingLight,
    Fireball,
    ImpactFlash,
    GroundSlam,
    Whirlwind,
    IceSpikes,
    PoisonMist,
}

impl Kind {
    pub fn controls(self) -> &'static [Control] {
        match self {
            Self::Starwell => starwell::CONTROLS,
            Self::CrescentSlash => crescent_slash::CONTROLS,
            Self::ChainLightning => chain_lightning::CONTROLS,
            Self::HealingLight => healing_light::CONTROLS,
            Self::Fireball => fireball::CONTROLS,
            Self::ImpactFlash => impact_flash::CONTROLS,
            Self::GroundSlam => ground_slam::CONTROLS,
            Self::Whirlwind => whirlwind::CONTROLS,
            Self::IceSpikes => ice_spikes::CONTROLS,
            Self::PoisonMist => poison_mist::CONTROLS,
        }
    }

    pub fn draw(self, mesh: &mut Mesh, fx: &Settings, view: &View, time: f32) {
        match self {
            Self::Starwell => starwell::draw(mesh, fx, view, time),
            Self::CrescentSlash => crescent_slash::draw(mesh, fx, view, time),
            Self::ChainLightning => chain_lightning::draw(mesh, fx, view, time),
            Self::HealingLight => healing_light::draw(mesh, fx, view, time),
            Self::Fireball => fireball::draw(mesh, fx, view, time),
            Self::ImpactFlash => impact_flash::draw(mesh, fx, view, time),
            Self::GroundSlam => ground_slam::draw(mesh, fx, view, time),
            Self::Whirlwind => whirlwind::draw(mesh, fx, view, time),
            Self::IceSpikes => ice_spikes::draw(mesh, fx, view, time),
            Self::PoisonMist => poison_mist::draw(mesh, fx, view, time),
        }
    }
}
