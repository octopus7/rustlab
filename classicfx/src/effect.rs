use crate::effects::Kind;
use anyhow::{Context, Result, ensure};
use serde::Deserialize;
use std::{collections::BTreeMap, fs, path::Path};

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
    /// Draw the reference grid on the ground plane.
    #[arg(long)]
    pub floor: bool,
}

pub struct Control {
    pub key: &'static str,
    pub label: &'static str,
    pub min: f32,
    pub max: f32,
    pub step: f32,
}

impl Control {
    pub fn snap(&self, value: f32) -> f32 {
        let tick = ((value - self.min) / self.step).round();
        (self.min + tick * self.step).clamp(self.min, self.max)
    }

    pub const fn new(
        key: &'static str,
        label: &'static str,
        min: f32,
        max: f32,
        step: f32,
    ) -> Self {
        Self {
            key,
            label,
            min,
            max,
            step,
        }
    }

    fn validate(&self, value: f32) -> Result<()> {
        ensure!(
            (self.min..=self.max).contains(&value),
            "{} must be {}..{}",
            self.key,
            self.min,
            self.max
        );
        let ticks = (value - self.min) / self.step;
        ensure!(
            (ticks.round() - ticks).abs() < 0.001,
            "{} must advance in steps of {} from {}",
            self.key,
            self.step,
            self.min
        );
        Ok(())
    }
}

fn default_center() -> [f32; 3] {
    [0., 0.78, 0.]
}
fn default_width() -> f32 {
    3.6
}
fn default_height() -> f32 {
    3.46
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Settings {
    #[serde(default)]
    pub kind: Kind,
    pub title: String,
    pub duration: f32,
    pub ribbon: [f32; 3],
    pub spark: [f32; 3],
    #[serde(default = "default_center")]
    pub center: [f32; 3],
    #[serde(default = "default_width")]
    pub width: f32,
    #[serde(default = "default_height")]
    pub height: f32,
    // Original Starwell manifests stored the particle count at the top level.
    particles: Option<u32>,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    #[serde(skip)]
    pub defaults: BTreeMap<String, f32>,
    /// Continuity correction in degrees when the vortex speed changes.
    #[serde(skip)]
    pub spin_offset: f32,
}

impl Settings {
    pub fn frame_width(&self) -> f32 {
        // Leave room for the near end of a long, diagonal row of crystals.
        if self.kind == Kind::IceSpikes {
            let span = (self.param("crystals") - 1.) * self.param("spacing");
            self.width.max(span + 3.25)
        } else {
            self.width
        }
    }

    /// Anchor the current angle when a control changes angular velocity.
    pub fn anchor_spin(&mut self, previous: f32, time: f32) {
        if self.kind == Kind::Whirlwind && self.param("spin") != previous {
            let correction = (previous - self.param("spin")) * time.rem_euclid(self.duration);
            self.spin_offset = (self.spin_offset + correction).rem_euclid(360.);
        }
    }

    pub fn param(&self, key: &str) -> f32 {
        self.params[key]
    }

    pub fn set(&mut self, key: &str, value: f32) -> Result<()> {
        let control = self
            .kind
            .controls()
            .iter()
            .find(|c| c.key == key)
            .with_context(|| format!("unknown parameter '{key}' for {}", self.title))?;
        control.validate(value)?;
        self.params.insert(key.to_owned(), value);
        Ok(())
    }

    fn validate(&mut self) -> Result<()> {
        ensure!(
            self.duration.is_finite() && self.duration > 0.,
            "duration must be positive"
        );
        ensure!(
            self.center.iter().all(|v| v.is_finite())
                && [self.width, self.height]
                    .iter()
                    .all(|v| v.is_finite() && *v > 0.),
            "invalid framing"
        );
        ensure!(
            self.ribbon
                .iter()
                .chain(&self.spark)
                .all(|v| v.is_finite() && *v >= 0.),
            "invalid emission color"
        );
        if let Some(count) = self.particles.take() {
            ensure!(
                self.kind == Kind::Starwell && !self.params.contains_key("particles"),
                "set particles only once under [params]"
            );
            self.params.insert("particles".into(), count as f32);
        }
        for c in self.kind.controls() {
            let value = self
                .params
                .get(c.key)
                .with_context(|| format!("missing [params] entry '{}'", c.key))?;
            c.validate(*value)?;
        }
        for key in self.params.keys() {
            ensure!(
                self.kind.controls().iter().any(|c| c.key == key),
                "unknown parameter '{key}'"
            );
        }
        self.defaults.clone_from(&self.params);
        Ok(())
    }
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
    ids.sort_by(|a, b| (a != "starwell", a).cmp(&(b != "starwell", b)));
    Ok(ids)
}

impl Effect {
    pub fn load(dir: &Path) -> Result<Self> {
        let manifest = dir.join("effect.toml");
        let mut settings: Settings = toml::from_str(&fs::read_to_string(&manifest)?)
            .with_context(|| manifest.display().to_string())?;
        settings
            .validate()
            .with_context(|| manifest.display().to_string())?;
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
