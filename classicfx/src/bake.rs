//! UE 5.9 source clips contain ordered triangle streams, never rendered images.
use crate::{
    effect::{Camera, Effect},
    mesh::{Mesh, Vertex},
};
use anyhow::{Context, Result, ensure};
use serde::{Deserialize, Serialize};
use std::{
    collections::{BTreeMap, BTreeSet},
    fs::{self, File},
    io::{BufWriter, Write},
    path::Path,
};

const DEFAULT_PRESET: &str = include_str!("../ue59/Showcase.toml");
const LOOP_FRAMES: u32 = 150; // 2.5 seconds at 60 fps

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Preset {
    effects: Vec<Row>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Row {
    id: String,
    repeats: u32,
    scale: f32,
    #[serde(default)]
    params: BTreeMap<String, f32>,
}

#[derive(Serialize)]
struct Manifest {
    engine: &'static str,
    pitch: f32,
    yaw: f32,
    effects: Vec<Clip>,
}

#[derive(Serialize)]
struct Clip {
    id: String,
    slug: String,
    center: [f32; 3],
    width: f32,
    height: f32,
    duration: f32,
    frames: u32,
    repeats: u32,
    scale: f32,
    params: BTreeMap<String, f32>,
}

pub fn showcase(out: &Path, root: &Path, preset: Option<&Path>, camera: Camera) -> Result<()> {
    let source = preset.map(fs::read_to_string).transpose()?;
    let plan: Preset = toml::from_str(source.as_deref().unwrap_or(DEFAULT_PRESET))?;
    ensure!(
        plan.effects.len() == 9,
        "the showcase requires nine effects"
    );
    ensure!(
        camera.yaw == 0. && camera.pitch == 22. && camera.zoom == 1.,
        "the showcase camera is fixed, use a single ID to change the bake view"
    );
    let mut entries = Vec::new();
    let mut kinds = BTreeSet::new();
    for row in plan.effects {
        ensure!(
            row.id.bytes().all(|c| c.is_ascii_lowercase() || c == b'-') && !row.id.is_empty(),
            "invalid effect folder"
        );
        ensure!(
            row.repeats > 0
                && row.repeats <= 12
                && LOOP_FRAMES.is_multiple_of(row.repeats)
                && (0.1..=4.).contains(&row.scale),
            "invalid loop count or scale for {}",
            row.id
        );
        let mut effect = Effect::load(&root.join(&row.id))?;
        let kind = effect.settings.kind;
        ensure!(kinds.insert(kind as u8), "duplicate effect type {kind:?}");
        ensure!(
            row.id == toml::Value::try_from(kind)?.as_str().unwrap_or_default(),
            "showcase ID must match the effect kind"
        );
        for (name, value) in &row.params {
            effect.settings.set(name, *value)?;
        }
        entries.push((row, effect));
    }
    export(out, entries, camera)
}

pub fn single(out: &Path, id: &str, effect: Effect, camera: Camera) -> Result<()> {
    let row = Row {
        id: id.into(),
        repeats: 0,
        scale: 1.,
        params: BTreeMap::new(),
    };
    export(out, vec![(row, effect)], camera)
}

fn export(out: &Path, effects: Vec<(Row, Effect)>, camera: Camera) -> Result<()> {
    ensure!(
        cfg!(target_endian = "little"),
        "CFX1 requires a little-endian host"
    );
    fs::create_dir_all(out)?;
    ensure!(
        fs::read_dir(out)?.next().is_none(),
        "choose an empty bake directory"
    );
    let mut manifest = Manifest {
        engine: "5.9",
        pitch: camera.pitch,
        yaw: camera.yaw,
        effects: Vec::new(),
    };
    let mut mesh = Mesh::default();
    for (row, effect) in effects {
        let fx = effect.settings;
        let slug = format!("{:?}", fx.kind);
        let frames = LOOP_FRAMES
            .checked_div(row.repeats)
            .unwrap_or_else(|| (60. * fx.duration).round().max(1.) as u32);
        ensure!(frames <= 3600, "clip longer than one minute");
        let path = out.join(format!("{slug}.cfx"));
        let mut sink = BufWriter::new(File::create_new(&path)?);
        sink.write_all(b"CFX1")?;
        sink.write_all(&frames.to_le_bytes())?;
        sink.write_all(&fx.duration.to_le_bytes())?;
        for frame in 0..frames {
            let t = fx.duration * (frame as f32 / frames as f32);
            mesh.effect_frame(&fx, camera, t);
            write_frame(&mut sink, &mesh.vertices)?;
        }
        sink.flush()?;
        effect.atlas.save(out.join(format!("{slug}.png")))?;
        println!("{slug}: {frames} frames, {} bytes", path.metadata()?.len());
        manifest.effects.push(Clip {
            id: row.id,
            slug,
            center: fx.center,
            width: fx.frame_width(),
            height: fx.height,
            duration: fx.duration,
            frames,
            repeats: row.repeats,
            scale: row.scale,
            params: fx.params,
        });
    }
    fs::write(
        out.join("manifest.toml"),
        toml::to_string_pretty(&manifest)?,
    )
    .context("saving the UE 5.9 manifest")
}

fn write_frame(sink: &mut impl Write, vertices: &[Vertex]) -> Result<()> {
    // CFX1 vertex layout matches the UE reader in ClassicFXActor.cpp.
    const { assert!(size_of::<Vertex>() == 52) };
    ensure!(vertices.len().is_multiple_of(3), "invalid triangle list");
    sink.write_all(&u32::try_from(vertices.len())?.to_le_bytes())?;
    sink.write_all(bytemuck::cast_slice(vertices))?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;

    #[test]
    fn clip_is_viewer_geometry_without_background() -> Result<()> {
        let args = crate::Args::try_parse_from(["classicfx", "--bake-ue59", "Bake"])?;
        let plan: Preset = toml::from_str(DEFAULT_PRESET)?;
        assert_eq!(plan.effects.len(), 9);
        for row in plan.effects {
            let mut fx = Effect::load(&args.root.join(row.id))?.settings;
            for (name, value) in row.params {
                fx.set(&name, value)?;
            }
            let mut mesh = Mesh::default();
            mesh.frame(&fx, args.camera, 16. / 9., 0.);
            let expected = mesh.vertices[6..].to_vec();
            mesh.effect_frame(&fx, args.camera, 0.);
            let mut bytes = Vec::new();
            write_frame(&mut bytes, &mesh.vertices)?;
            assert_eq!(bytes.len(), 4 + expected.len() * 52);
            assert!(bytes[4..] == *bytemuck::cast_slice::<Vertex, u8>(&expected));
            assert!(LOOP_FRAMES.is_multiple_of(row.repeats));
        }
        Ok(())
    }
}
