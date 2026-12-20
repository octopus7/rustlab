//! CPU-side General VFX assets. Listing components never parses their contents.
use std::{fs, path::Path};

use anyhow::{Context, Result, bail, ensure};
use glam::Vec3;
use image::RgbaImage;
use serde::Deserialize;

const DURATION: f32 = 4.0;
const JOINTS: &[&str] = &[
    "root",
    "hip",
    "chest",
    "head",
    "foot0",
    "foot1",
    "knee0",
    "knee1",
    "wrist0",
    "wrist1",
    "palm0",
    "palm1",
    "elbow0",
    "elbow1",
    "shoulder0",
    "shoulder1",
];

#[derive(Debug)]
pub struct Effect {
    pub id: String,
    pub info: Manifest,
    pub surface: RgbaImage,
    pub sprite: RgbaImage,
    pub mesh: Vec<[Vec3; 3]>,
    pub material: String,
    pub overlay: Option<Box<Effect>>,
    pub clip: Option<crate::clip::Clip>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Manifest {
    pub title: String,
    pub description: String,
    pub channels: String,
    pub accent: [f32; 3],
    pub light: [f32; 3],
    pub atlas: [u32; 2],
    pub curve: Vec<[f32; 2]>,
    pub hold: Option<[f32; 2]>,
    #[serde(default)]
    pub emitter: Vec<Emitter>,
    #[serde(default)]
    pub layers: Vec<String>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Kind {
    Sprite,
    Mesh,
    Grow,
    Arc,
    Vine,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Blend {
    #[default]
    Alpha,
    Add,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Emitter {
    pub name: String,
    pub kind: Kind,
    pub anchor: String,
    pub count: u32,
    pub size: [f32; 2],
    pub color: [f32; 3],
    #[serde(default = "one")]
    pub opacity: f32,
    #[serde(default)]
    pub blend: Blend,
    #[serde(default = "default_life")]
    pub life: [f32; 2],
    #[serde(default)]
    pub offset: [f32; 3],
    #[serde(default)]
    pub spread: [f32; 3],
    #[serde(default)]
    pub velocity: [f32; 3],
    #[serde(default)]
    pub scatter: [f32; 3],
    #[serde(default)]
    pub gravity: f32,
    #[serde(default)]
    pub spin: f32,
    #[serde(default = "one")]
    pub aspect: f32,
    #[serde(default)]
    pub start: f32,
    #[serde(default = "default_end")]
    pub end: f32,
    #[serde(default)]
    pub burst: bool,
    #[serde(default)]
    pub follow: bool,
    #[serde(default)]
    pub floor: bool,
    #[serde(default = "default_fade")]
    pub fade: Vec<[f32; 2]>,
    #[serde(default = "default_scale")]
    pub scale: Vec<[f32; 2]>,
    #[serde(default = "default_to")]
    pub to: String,
    #[serde(default = "default_radius")]
    pub radius: f32,
    #[serde(default = "default_turns")]
    pub turns: f32,
    #[serde(default)]
    pub first: u32,
    #[serde(default = "default_frames")]
    pub frames: u32,
}

fn one() -> f32 {
    1.0
}
fn default_life() -> [f32; 2] {
    [0.6, 1.2]
}
fn default_end() -> f32 {
    DURATION
}
fn default_fade() -> Vec<[f32; 2]> {
    vec![[0.0, 0.0], [0.12, 1.0], [0.68, 0.85], [1.0, 0.0]]
}
fn default_scale() -> Vec<[f32; 2]> {
    vec![[0.0, 0.6], [1.0, 1.2]]
}
fn default_to() -> String {
    "head".into()
}
fn default_radius() -> f32 {
    0.1
}
fn default_turns() -> f32 {
    2.0
}
fn default_frames() -> u32 {
    1
}

/// Sample linearly, holding the nearest value outside the authored interval.
pub fn curve(points: &[[f32; 2]], t: f32) -> f32 {
    let i = points.partition_point(|p| p[0] <= t);
    if i == 0 {
        return points.first().map_or(0.0, |p| p[1]);
    }
    let [start, a] = points[i - 1];
    let Some(&[end, b]) = points.get(i) else {
        return a;
    };
    a + (b - a) * ((t - start) / (end - start))
}

fn check_curve(name: &str, points: &[[f32; 2]], duration: f32, max: f32) -> Result<()> {
    ensure!(!points.is_empty(), "{name} needs at least one key");
    ensure!(
        points.windows(2).all(|p| p[0][0] < p[1][0]),
        "{name} times must be strictly increasing"
    );
    for &[t, v] in points {
        ensure!(
            (0.0..=duration).contains(&t),
            "{name} time {t} outside 0..{duration}"
        );
        ensure!((0.0..=max).contains(&v), "Invalid {name} value {v} at {t}");
    }
    Ok(())
}

fn nonnegative(x: f32) -> bool {
    x >= 0.0 && x.is_finite()
}

impl Manifest {
    // Ease into the lock at normal speed and catch up continuously on release.
    // The particle clock keeps advancing while the rig is still.
    pub fn pose_time(&self, t: f32) -> f32 {
        let Some([lock, release]) = self.hold else {
            return t;
        };
        let a = lock - 0.22;
        if t <= a {
            return t;
        }
        if t < lock {
            let x = (t - a) / (lock - a);
            return a + (lock - a) * (x + x * x * (1. - x));
        }
        if t <= release {
            return lock;
        }
        let d = DURATION - release;
        let x = (t - release) / d;
        lock + (DURATION - lock) * x * x * (3. - 2. * x) + d * x * x * (x - 1.)
    }
    fn validate(&self) -> Result<()> {
        if let Some([a, b]) = self.hold {
            ensure!(a >= 0.22 && a < b && b < DURATION, "Invalid pose hold");
        }
        for (name, text) in [
            ("title", &self.title),
            ("description", &self.description),
            ("channels", &self.channels),
        ] {
            ensure!(!text.trim().is_empty(), "{name} must not be empty");
        }
        ensure!(
            self.accent.iter().all(|v| (0.0..=1.0).contains(v)),
            "accent must be in 0..1"
        );
        ensure!(
            self.light.into_iter().all(nonnegative),
            "Invalid light color"
        );
        check_curve("curve", &self.curve, DURATION, 1.0)?;
        if !self.layers.is_empty() {
            ensure!(
                (3..=8).contains(&self.layers.len())
                    && self.layers.iter().all(|s| !s.trim().is_empty()),
                "Expected 3..8 named world layers"
            );
            ensure!(
                self.hold.is_none() && self.emitter.is_empty(),
                "Cannot mix world layers and rig emitters"
            );
        }
        let tiles = self.atlas[0]
            .checked_mul(self.atlas[1])
            .filter(|&n| n > 0)
            .context("Invalid atlas dimensions")?;
        let mut count = 0;
        for (index, e) in self.emitter.iter().enumerate() {
            e.validate(tiles)
                .with_context(|| format!("Emitter {} ({})", index + 1, e.name))?;
            count += e.count;
            ensure!(count <= 4096, "Combined emitter count exceeds 4096");
        }
        Ok(())
    }
}

impl Emitter {
    fn validate(&self, tiles: u32) -> Result<()> {
        ensure!(!self.name.trim().is_empty(), "Missing emitter name");
        let joint = JOINTS.contains(&self.anchor.as_str());
        ensure!(
            joint
                || matches!(
                    self.anchor.as_str(),
                    "body" | "metal" | "arm0" | "arm1" | "leg0" | "leg1"
                ),
            "Unknown anchor '{}'",
            self.anchor
        );
        ensure!(
            JOINTS.contains(&self.to.as_str()),
            "Unknown destination joint '{}'",
            self.to
        );
        if matches!(self.kind, Kind::Arc | Kind::Vine) {
            ensure!(
                joint && self.anchor != self.to,
                "A ribbon needs two distinct joints"
            );
        }
        ensure!((1..=512).contains(&self.count), "count must be in 1..512");
        ensure!(
            self.frames > 0
                && self
                    .first
                    .checked_add(self.frames)
                    .is_some_and(|end| end <= tiles),
            "first and frames must select valid frames in the {tiles}-tile atlas"
        );
        for (name, [min, max]) in [("size", self.size), ("life", self.life)] {
            ensure!(
                0.0 < min && min <= max && max.is_finite(),
                "Invalid {name} range"
            );
        }
        for (name, vector) in [
            ("color", self.color),
            ("spread", self.spread),
            ("scatter", self.scatter),
        ] {
            ensure!(
                vector.into_iter().all(nonnegative),
                "Invalid {name} components"
            );
        }
        ensure!(
            self.offset.into_iter().all(f32::is_finite),
            "Invalid offset"
        );
        ensure!(
            self.velocity.into_iter().all(f32::is_finite),
            "Invalid velocity"
        );
        ensure!(self.gravity.is_finite(), "Invalid gravity");
        ensure!(nonnegative(self.spin), "Invalid spin");
        ensure!(nonnegative(self.radius), "Invalid radius");
        ensure!(self.turns.is_finite(), "Invalid turns");
        ensure!(
            self.aspect.is_finite() && self.aspect > 0.0,
            "Invalid aspect"
        );
        ensure!(
            (0.0..=1.0).contains(&self.opacity),
            "opacity must be in 0..1"
        );
        ensure!(
            0.0 <= self.start && self.start < self.end && self.end <= DURATION,
            "Expected 0 <= start < end <= {DURATION}"
        );
        check_curve("fade", &self.fade, 1.0, 1.0)?;
        check_curve("scale", &self.scale, 1.0, f32::MAX)
    }
}

pub fn valid_id(id: &str) -> bool {
    id.starts_with(|c: char| c.is_ascii_lowercase() || c.is_ascii_digit())
        && id
            .bytes()
            .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(b, b'-' | b'_'))
}

pub fn ids(root: &Path) -> Result<Vec<String>> {
    let mut result = Vec::new();
    for entry in root
        .read_dir()
        .with_context(|| root.display().to_string())?
    {
        let entry = entry?;
        let name = entry.file_name();
        if let Some(id) = name.to_str().filter(|id| valid_id(id))
            && entry.path().join("effect.toml").is_file()
        {
            result.push(id.to_owned());
        }
    }
    result.sort_unstable();
    Ok(result)
}

pub fn files(dir: &Path) -> Vec<&'static str> {
    let mut names = vec!["effect.toml", "material.wgsl", "surface.png", "sprite.png"];
    if dir.join("mesh.obj").is_file() {
        names.push("mesh.obj");
    }
    if dir.join("motion.bin").is_file() {
        names.push("motion.bin");
    }
    names
}

impl Effect {
    pub fn compose(root: &Path, id: &str, overlay: Option<&str>) -> Result<Self> {
        let mut base = Self::load(root, id)?;
        if let Some(other) = overlay {
            ensure!(id != other, "Choose a different component to overlay");
            let mut extra = Self::load(root, other)?;
            ensure!(
                base.clip.is_some() == extra.clip.is_some(),
                "Choose two World components or two States"
            );
            // One body motion drives all attached emitters. Timing, atlas and mesh
            // still come from the component that authored each emitter.
            extra.info.hold = base.info.hold;
            base.overlay = Some(Box::new(extra));
        }
        Ok(base)
    }
    pub fn layer_count(&self) -> usize {
        self.layers().count()
            + self.info.layers.len()
            + self.overlay.as_ref().map_or(0, |e| e.info.layers.len())
    }

    pub fn layers(&self) -> impl Iterator<Item = &Emitter> {
        self.info
            .emitter
            .iter()
            .chain(self.overlay.iter().flat_map(|e| &e.info.emitter))
    }
    pub fn load(root: &Path, id: &str) -> Result<Self> {
        ensure!(valid_id(id), "Invalid effect ID '{id}'");
        let dir = root.join(id);
        let read = |name: &str| {
            fs::read_to_string(dir.join(name)).with_context(|| format!("Reading {id}/{name}"))
        };
        let png = |name: &str| {
            image::open(dir.join(name))
                .map(|img| img.into_rgba8())
                .with_context(|| format!("Decoding {id}/{name}"))
        };
        let info: Manifest =
            toml::from_str(&read("effect.toml")?).with_context(|| format!("{id}/effect.toml"))?;
        info.validate()
            .with_context(|| format!("{id}/effect.toml"))?;
        let material = read("material.wgsl")?;
        ensure!(!material.trim().is_empty(), "{id}/material.wgsl is empty");
        let surface = png("surface.png")?;
        ensure!(
            surface.width() == surface.height(),
            "{id}/surface.png must be square"
        );
        let sprite = png("sprite.png")?;
        let [cols, rows] = info.atlas;
        ensure!(
            sprite.width().is_multiple_of(cols) && sprite.height().is_multiple_of(rows),
            "{id}/sprite.png does not divide evenly into {cols} columns and {rows} rows"
        );
        let mesh = if info
            .emitter
            .iter()
            .any(|e| matches!(e.kind, Kind::Mesh | Kind::Grow))
        {
            parse_obj(&read("mesh.obj")?).with_context(|| format!("{id}/mesh.obj"))?
        } else {
            Vec::new()
        };
        let clip = if info.layers.is_empty() {
            None
        } else {
            Some(crate::clip::Clip::load(
                &dir,
                info.layers.len(),
                info.atlas,
            )?)
        };
        Ok(Self {
            clip,
            id: id.to_owned(),
            info,
            surface,
            sprite,
            mesh,
            material,
            overlay: None,
        })
    }
}

fn parse_obj(text: &str) -> Result<Vec<[Vec3; 3]>> {
    let mut vertices = Vec::<Vec3>::new();
    let mut triangles = Vec::new();
    for (index, raw) in text.lines().enumerate() {
        let line = index + 1;
        let record = raw.split_once('#').map_or(raw, |(s, _)| s);
        let fields: Vec<_> = record.split_whitespace().collect();
        match fields.as_slice() {
            [] => continue,
            ["v", x, y, z] => {
                let coord = |s: &str| {
                    s.parse::<f32>()
                        .with_context(|| format!("Invalid coordinate '{s}' on line {line}"))
                };
                let v = Vec3::new(coord(x)?, coord(y)?, coord(z)?);
                ensure!(
                    v.is_finite() && (0.0..=1.0).contains(&v.y),
                    "Invalid vertex on line {line}"
                );
                vertices.push(v);
            }
            ["f", a, b, c] => {
                let vertex = |s: &str| {
                    s.parse::<usize>()
                        .ok()
                        .and_then(|n| n.checked_sub(1))
                        .and_then(|i| vertices.get(i))
                        .copied()
                        .with_context(|| format!("Invalid vertex index '{s}' on line {line}"))
                };
                let [a, b, c] = [vertex(a)?, vertex(b)?, vertex(c)?];
                ensure!(
                    (b - a).cross(c - a).try_normalize().is_some(),
                    "Degenerate triangle on line {line}"
                );
                triangles.push([a, b, c]);
            }
            _ => bail!("Expected 'v x y z' or 'f i j k' on line {line}"),
        }
    }
    ensure!(!triangles.is_empty(), "Expected at least one triangle");
    Ok(triangles)
}

#[cfg(test)]
mod tests {
    use super::*;

    const SAMPLE: &str = r#"
title = "Frost"
description = "Frost blooms on the sleeve."
channels = "RGBA normal and frost coverage"
accent = [0.4, 0.9, 1]
light = [0, 0.1, 0.02]
atlas = [2, 2]
curve = [[0, 0], [0.5, 1], [4, 0]]

[[emitter]]
name = "Flakes"
kind = "sprite"
anchor = "arm0"
count = 16
size = [0.04, 0.1]
color = [0.3, 0.9, 1.8]
"#;

    #[test]
    fn hold_is_continuous_and_does_not_change_the_clock_outside_the_transition() {
        let mut m: Manifest = toml::from_str(SAMPLE).unwrap();
        assert_eq!(m.pose_time(2.2), 2.2);
        m.hold = Some([2.1, 2.91]);
        assert_eq!(m.pose_time(2.19), m.pose_time(2.86));
        assert!((m.pose_time(4.) - 4.).abs() < 0.0001);
        for tick in 1..=960 {
            let t = tick as f32 / 240.;
            let delta = m.pose_time(t) - m.pose_time(t - 1. / 240.);
            assert!((-0.00001..0.011).contains(&delta));
        }
    }
    #[test]
    fn ids_reject_paths_and_hidden_folders() {
        assert!(valid_id("01-snow_flakes"));
        for id in [
            "", ".", "..", "../snow", "a\\b", "a:b", "Snow", "_draft", "-draft",
        ] {
            assert!(!valid_id(id), "{id}");
        }
    }

    #[test]
    fn minimal_emitter_has_documented_defaults() -> Result<()> {
        let m: Manifest = toml::from_str(SAMPLE)?;
        m.validate()?;
        let e = &m.emitter[0];
        assert_eq!((e.kind, e.blend), (Kind::Sprite, Blend::Alpha));
        assert_eq!((e.start, e.end, e.opacity, e.aspect), (0.0, 4.0, 1.0, 1.0));
        assert_eq!((e.first, e.frames), (0, 1));
        assert_eq!(e.life, [0.6, 1.2]);
        assert_eq!(e.to, "head");
        assert_eq!((e.radius, e.turns), (0.1, 2.0));
        assert_eq!(curve(&e.fade, 0.68), 0.85);
        assert_eq!(curve(&e.scale, 1.0), 1.2);
        assert!(!e.burst && !e.follow && !e.floor);
        assert!(toml::from_str::<Manifest>(&format!("{SAMPLE}frmaes = 2")).is_err());
        assert!(toml::from_str::<Manifest>(&SAMPLE.replace("count = 16", "")).is_err());
        Ok(())
    }

    #[test]
    fn curve_holds_endpoints_and_interpolates_linearly() {
        let points = [[0.25, 0.0], [1.25, 1.0], [3.25, 0.5]];
        assert_eq!(curve(&points, 0.0), 0.0);
        assert_eq!(curve(&points, 0.5), 0.25);
        assert_eq!(curve(&points, 1.25), 1.0);
        assert_eq!(curve(&points, 2.25), 0.75);
        assert_eq!(curve(&points, 4.0), 0.5);
        assert_eq!(curve(&[[0.5, 0.25]], 0.0), 0.25);
    }

    #[test]
    fn rejects_invalid_ranges_and_nonfinite_data() -> Result<()> {
        for field in [
            "first = 3\nframes = 2",
            "first = 4294967295",
            "frames = 0",
            "life = [0.5, 0.3]",
            "end = 4.01",
            "start = 2\nend = 1",
            "opacity = 1.1",
            "fade = [[0, 1], [0, 0]]",
            "scale = [[0, -1]]",
            "fade = []",
            "gravity = nan",
            "offset = [0, 0, inf]",
            "aspect = 0",
            "to = 'unknown'",
        ] {
            let m: Manifest = toml::from_str(&format!("{SAMPLE}{field}"))?;
            assert!(m.validate().is_err(), "{field}");
        }
        let mut m: Manifest = toml::from_str(SAMPLE)?;
        m.atlas = [u32::MAX, 2];
        assert!(m.validate().is_err());
        m.atlas = [1, 1];
        m.curve[1][1] = 1.1;
        assert!(m.validate().is_err());
        Ok(())
    }

    #[test]
    fn slot_limits_apply_to_each_emitter_and_the_component() -> Result<()> {
        let mut m: Manifest = toml::from_str(SAMPLE)?;
        m.emitter[0].count = 513;
        assert!(m.validate().is_err());
        m.emitter[0].count = 512;
        m.emitter = vec![m.emitter[0].clone(); 8];
        m.validate()?;
        m.emitter.push(m.emitter[0].clone());
        assert!(m.validate().is_err());
        Ok(())
    }

    #[test]
    fn obj_preserves_winding_and_rejects_invalid_faces() -> Result<()> {
        let vertices = "# triangle\nv 0 0 0\nv 1 0 0\nv 0 1 0\n";
        let faces = parse_obj(&format!("{vertices}f 1 3 2 # reversed\n"))?;
        assert_eq!(faces, [[Vec3::ZERO, Vec3::Y, Vec3::X]]);
        for face in [
            "",
            "f 0 1 2",
            "f 1 2 4",
            "f 1 1 3",
            "f 1 2 3 1",
            "f 1/1 2 3",
            "vn 0 1 0\nf 1 2 3",
        ] {
            assert!(parse_obj(&format!("{vertices}{face}")).is_err(), "{face}");
        }
        Ok(())
    }
}
