//! Prepare the *optional* editor project from a standalone export. The Rust app
//! never invokes Unreal, creates a project in the user's game, or loads a DLL.
use crate::{
    clip::{Clip, Kind},
    data::Effect,
};
use anyhow::{Context, Result, ensure};
use glam::Vec3;
use naga::{
    back::hlsl,
    valid::{Capabilities, ValidationFlags, Validator},
};
use serde::Serialize;
use std::{fs, path::Path};

pub fn write_tools(output: &Path) -> Result<()> {
    let dest = output.join("ue58");
    fs::create_dir(&dest)?;
    macro_rules! copy_sources {
        ($($name:literal),+ $(,)?) => {$(
            fs::write(dest.join($name), include_str!(concat!("../../../../general/tools/ue58/", $name)))?;
        )+}
    }
    copy_sources!(
        "Build.ps1",
        "GeneralFXBuilder.Build.cs",
        "GeneralFXBuilderEditor.Target.cs",
        "GeneralFXBuilder.uproject.in",
        "GeneralFXBuilder.cpp",
        "GeneralFXBuilder.h",
        "materials.py",
        "generate.py",
        "sequences.py",
        "README.ko.md",
    );
    let playback = include_str!("../../../../general/tools/ue58/Playback.hlsl").replace(
        "// READER",
        include_str!("../../../../general/tools/ReadMotion.hlsl"),
    );
    fs::write(dest.join("Playback.hlsl"), playback)?;
    Ok(())
}

// The UE material supplies a TextureObject and sampler to the generated
// functions. The global resource declarations emitted by Naga belong to a
// standalone pipeline and are intentionally omitted.
fn functions(source: &str) -> Result<String> {
    let wgsl = format!(
        "@group(0) @binding(0) var surfaceMap:texture_2d<f32>;
@group(0) @binding(1) var linearFilter:sampler;
fn tile(uv:vec2f) -> vec4f {{ return textureSampleLevel(surfaceMap,linearFilter,uv,0.); }}
{source}"
    );
    let module = naga::front::wgsl::parse_str(&wgsl)
        .map_err(|error| anyhow::anyhow!("{}", error.emit_to_string(&wgsl)))?;
    let info = Validator::new(ValidationFlags::all(), Capabilities::default())
        .validate(&module)
        .map_err(|error| anyhow::anyhow!("{}", error.emit_to_string(&wgsl)))?;
    let mut hlsl = String::new();
    let options = hlsl::Options::default();
    let pipeline = hlsl::PipelineOptions::default();
    hlsl::Writer::new(&mut hlsl, &options, &pipeline).write(&module, &info, None)?;
    let first = hlsl
        .find("float4 tile(")
        .context("Missing tile function in HLSL")?;
    ensure!(
        hlsl.contains("float4 shade("),
        "Missing World shade function"
    );
    Ok(hlsl.split_off(first))
}

#[derive(Serialize)]
struct Settings {
    tracks: usize,
    meshes: usize,
    atlas: [u32; 2],
    sprites: bool,
    solid: bool,
    veil: bool,
    hot: bool,
    min_cm: [f32; 3],
    max_cm: [f32; 3],
    layers: Vec<String>,
}

fn settings(effect: &Effect, clip: &Clip) -> Settings {
    let radii = clip
        .models
        .iter()
        .map(|triangles| {
            triangles
                .iter()
                .flat_map(|face| face.points)
                .map(Vec3::length)
                .fold(0., f32::max)
        })
        .collect::<Vec<_>>();
    let mut out = Settings {
        tracks: clip.tracks.len(),
        meshes: clip.models.len(),
        atlas: effect.info.atlas,
        sprites: false,
        solid: false,
        veil: false,
        hot: false,
        min_cm: [0.; 3],
        max_cm: [0.; 3],
        layers: vec![String::new(); effect.info.layers.len()],
    };
    let mut low = Vec3::splat(f32::INFINITY);
    let mut high = Vec3::splat(f32::NEG_INFINITY);
    let mut expand = |center: Vec3, radius: f32| {
        low = low.min(center - radius);
        high = high.max(center + radius);
    };
    for track in &clip.tracks {
        match track.kind {
            Kind::Light | Kind::Flash => continue,
            Kind::Mesh if track.add => out.hot = true,
            Kind::Mesh => {
                // Every opaque mesh can fade to translucent via its layer gain.
                out.veil = true;
                out.solid |= !track.transparent;
            }
            _ => out.sprites = true,
        }
        out.layers[track.layer].clone_from(&effect.info.layers[track.layer]);
        for key in &track.keys {
            let radius = if track.kind == Kind::Mesh {
                radii[track.mesh] * key.s.abs().max_element()
            } else {
                key.s.truncate().length() * 0.5
            };
            expand(key.p, radius);
            if track.kind == Kind::Beam {
                expand(key.q, radius);
            }
        }
    }
    // Bound both endpoints, allow extra room for animated vertex displacement,
    // and use exactly the same local axes as the imported meshes and positions.
    if !low.is_finite() {
        low = Vec3::ZERO;
        high = Vec3::ZERO;
    }
    let margin = (high - low) * 0.11 + Vec3::splat(2.5);
    out.min_cm = (super::z_up(low - margin) * 100.).floor().to_array();
    out.max_cm = (super::z_up(high + margin) * 100.).ceil().to_array();
    out
}

pub fn write_component(dir: &Path, effect: &Effect, clip: &Clip) -> Result<()> {
    let id = &effect.id;
    let plan = settings(effect, clip);
    fs::write(
        dir.join(format!("{id}_niagara.toml")),
        toml::to_string(&plan)?,
    )?;
    if !clip.models.is_empty() {
        fs::write(
            dir.join(format!("{id}_material.hlsl")),
            functions(&effect.material)?,
        )?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn world_mesh_shaders_translate_and_bounds_cover_both_ends() {
        let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("general/effects");
        for id in crate::data::ids(&root).unwrap() {
            if !root.join(&id).join("motion.bin").exists() {
                continue;
            }
            let fx = Effect::load(&root, &id).unwrap();
            let clip = fx.clip.as_ref().unwrap();
            let plan = settings(&fx, clip);
            if !clip.models.is_empty() {
                let text = functions(&fx.material).unwrap();
                assert!(text.contains("float4 shade("));
                assert!(!text.contains("register("));
                assert_eq!(
                    text.contains("float3 warp("),
                    fx.material.contains("fn warp(")
                );
                assert!(plan.hot || plan.veil);
            }
            let covers = |v: Vec3| {
                let cm = super::super::z_up(v) * 100.;
                assert!(
                    cm.cmpge(plan.min_cm.into()).all() && cm.cmple(plan.max_cm.into()).all(),
                    "{id}: {cm}"
                );
            };
            for t in &clip.tracks {
                if matches!(t.kind, Kind::Light | Kind::Flash) {
                    continue;
                }
                assert!(!plan.layers[t.layer].is_empty());
                for k in &t.keys {
                    covers(k.p);
                    if t.kind == Kind::Beam {
                        covers(k.q);
                    }
                }
            }
        }
    }
}
