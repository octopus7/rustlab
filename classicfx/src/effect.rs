use anyhow::{Context, Result, ensure};
use serde::Deserialize;
use std::{fs, path::Path};

#[derive(Clone, Copy, Debug, PartialEq, clap::Args)]
pub struct Camera {
    /// Horizontal orbit in degrees.
    #[arg(long, default_value_t = 0., allow_negative_numbers = true)]
    pub yaw: f32,
    /// Elevation in degrees (0..89).
    #[arg(long, default_value_t = 22.)]
    pub pitch: f32,
    /// Magnification (0.4..4).
    #[arg(long, default_value_t = 1.)]
    pub zoom: f32,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Settings {
    pub title: String,
    pub duration: f32,
    pub particles: u32,
    pub ribbon: [f32; 3],
    pub spark: [f32; 3],
}

pub struct Effect {
    pub settings: Settings,
    pub atlas: image::GrayImage,
}

pub fn discover(root: &Path) -> Result<Vec<String>> {
    let mut ids = Vec::new();
    for entry in fs::read_dir(root).with_context(|| root.display().to_string())? {
        let entry = entry?;
        if entry.path().join("effect.toml").is_file()
            && let Ok(id) = entry.file_name().into_string()
        {
            ids.push(id);
        }
    }
    ids.sort();
    Ok(ids)
}

impl Effect {
    pub fn load(dir: &Path) -> Result<Self> {
        let manifest = dir.join("effect.toml");
        let settings: Settings = toml::from_str(&fs::read_to_string(&manifest)?)
            .with_context(|| manifest.display().to_string())?;
        ensure!(
            settings.duration.is_finite() && settings.duration > 0.,
            "duration must be positive"
        );
        ensure!(settings.particles <= 4096, "at most 4096 particles");
        ensure!(
            settings
                .ribbon
                .iter()
                .chain(&settings.spark)
                .all(|v| v.is_finite() && *v >= 0.),
            "invalid emission color"
        );
        let path = dir.join("atlas.png");
        let atlas = image::open(&path)
            .with_context(|| path.display().to_string())?
            .into_luma8();
        ensure!(
            atlas.width() == atlas.height()
                && atlas.width().is_multiple_of(2)
                && atlas.width() <= 4096,
            "expected a square 2x2 texture atlas up to 4096 px"
        );
        Ok(Self { settings, atlas })
    }
}
