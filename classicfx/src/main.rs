mod bake;
mod capture;
mod effect;
mod effects;
mod mesh;
mod player;
mod render;

use anyhow::{Context, Result, ensure};
use clap::Parser;
use effect::{Camera, Effect};
use std::path::PathBuf;

#[derive(Parser)]
#[command(version, about = "ClassicFX · Mesh, texture and particle effects")]
struct Args {
    /// Effect folder to open. Defaults to the first ID in the catalog.
    id: Option<String>,
    /// Directory containing the effect folders.
    #[arg(long, default_value = concat!(env!("CARGO_MANIFEST_DIR"), "/effects"))]
    root: PathBuf,
    /// Print effect IDs without opening a window or starting the GPU.
    #[arg(long, conflicts_with_all = ["id", "capture", "paused", "set"])]
    list: bool,
    /// Compare four (2x2) or nine (3x3) effects with independent controls.
    #[arg(long, num_args=0..=1, default_missing_value="2", value_parser=clap::value_parser!(u8).range(2..=3), conflicts_with_all = ["id", "list", "set"])]
    grid: Option<u8>,
    /// Capture the simultaneous 15-second slider demonstration at 60 fps.
    #[arg(long, requires_all = ["grid", "capture"], conflicts_with = "time")]
    demo: bool,
    /// Override one effect parameter. Repeat for multiple controls.
    #[arg(long, value_name = "KEY=VALUE")]
    set: Vec<String>,
    #[command(flatten)]
    camera: Camera,
    /// Start the viewer paused.
    #[arg(long, conflicts_with = "capture")]
    paused: bool,
    /// Bake one ID, or all nine showcase presets, as UE 5.9 geometry clips.
    #[arg(long, value_name = "DIR", conflicts_with_all = ["capture", "list", "grid", "paused", "time", "floor"])]
    bake_ue59: Option<PathBuf>,
    /// Override the nine-effect showcase preset file.
    #[arg(long, requires = "bake_ue59", conflicts_with_all = ["id", "set"])]
    preset: Option<PathBuf>,
    /// Render PNGs into a fresh directory under DIR.
    #[arg(long, value_name = "DIR")]
    capture: Option<PathBuf>,
    /// Seconds into the loop. Capture accepts comma-separated times.
    #[arg(
        long,
        visible_alias = "times",
        value_delimiter = ',',
        default_value = "0"
    )]
    time: Vec<f32>,
    #[arg(long, requires = "capture", default_value_t = 1280, value_parser = clap::value_parser!(u32).range(64..=4096))]
    width: u32,
    #[arg(long, requires = "capture", default_value_t = 720, value_parser = clap::value_parser!(u32).range(64..=4096))]
    height: u32,
}

impl Args {
    fn validate(&self) -> Result<()> {
        ensure!(self.camera.yaw.is_finite(), "yaw must be finite");
        ensure!(
            (0.0..=89.0).contains(&self.camera.pitch),
            "pitch must be 0..89"
        );
        ensure!(
            (0.4..=4.0).contains(&self.camera.zoom),
            "zoom must be 0.4..4"
        );
        ensure!(
            self.time.iter().all(|t| t.is_finite() && *t >= 0.),
            "expected nonnegative, finite times"
        );
        ensure!(
            self.time.len() == 1 || self.capture.is_some(),
            "multiple times require --capture"
        );
        Ok(())
    }
}

fn main() -> Result<()> {
    let args = Args::parse();
    args.validate()?;
    let ids = effect::discover(&args.root)?;
    if args.list {
        for id in ids {
            println!("{id}");
        }
        return Ok(());
    }
    ensure!(!ids.is_empty(), "no effects found");
    let selected = match &args.id {
        Some(id) => ids
            .iter()
            .position(|v| v == id)
            .with_context(|| format!("unknown effect '{id}', see --list"))?,
        None => 0,
    };
    let load = |index: usize| -> Result<Effect> {
        let mut effect = Effect::load(&args.root.join(&ids[index]))?;
        if index == selected {
            for entry in &args.set {
                let (key, value) = entry.split_once('=').context("expected --set KEY=VALUE")?;
                effect.settings.set(
                    key,
                    value
                        .parse()
                        .with_context(|| format!("invalid value for {key}"))?,
                )?;
            }
        }
        Ok(effect)
    };
    if let Some(out) = &args.bake_ue59 {
        if let Some(id) = &args.id {
            bake::single(out, id, load(selected)?, args.camera)
        } else {
            ensure!(
                args.set.is_empty(),
                "specify an effect ID to use --set when baking"
            );
            bake::showcase(out, &args.root, args.preset.as_deref(), args.camera)
        }
    } else if let Some(out) = &args.capture
        && args.grid.is_none()
    {
        capture::run(
            out,
            [args.width, args.height],
            load(selected)?,
            args.camera,
            &args.time,
        )
    } else {
        let effects = (0..ids.len()).map(load).collect::<Result<Vec<_>>>()?;
        player::run(effects, selected, args)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn catalog_effects_are_seekable_and_loop() -> Result<()> {
        let args = Args::try_parse_from(["classicfx"])?;
        let ids = effect::discover(&args.root)?;
        assert_eq!(ids[0], "starwell");
        for id in [
            "starwell",
            "crescent-slash",
            "chain-lightning",
            "healing-light",
            "fireball",
            "impact-flash",
            "ground-slam",
            "whirlwind",
            "ice-spikes",
            "poison-mist",
        ] {
            assert!(ids.iter().any(|s| s == id));
            let fx = Effect::load(&args.root.join(id))?.settings;
            let mut mesh = mesh::Mesh::default();
            let mut sample = |t| {
                mesh.frame(&fx, args.camera, 16. / 9., t);
                bytemuck::cast_slice::<_, u8>(&mesh.vertices).to_vec()
            };
            let first = sample(0.);
            let middle = sample(0.37 * fx.duration);
            assert!(middle != first, "{id} does not animate");
            assert!(sample(fx.duration) == first, "{id} does not loop");
            assert!(
                sample(0.37 * fx.duration) == middle,
                "{id} depends on playback order"
            );
        }
        Ok(())
    }

    #[test]
    fn every_control_changes_the_scene_and_respects_limits() -> Result<()> {
        let args = Args::try_parse_from(["classicfx"])?;
        let mut mesh = mesh::Mesh::default();
        for id in effect::discover(&args.root)? {
            let mut fx = Effect::load(&args.root.join(&id))?.settings;
            assert!(fx.set("unknown", 0.).is_err());
            for c in fx.kind.controls() {
                assert!(fx.set(c.key, c.max + c.step).is_err());
                assert!(fx.set(c.key, c.min + c.step * 0.5).is_err());
                assert!(fx.set(c.key, f32::NAN).is_err());
                let mut changed = false;
                for t in [0., 0.015, 0.08, 0.18, 0.33, 0.61, 1.13] {
                    let mut sample = |value| -> Result<Vec<f32>> {
                        fx.set(c.key, value)?;
                        mesh.frame(&fx, args.camera, 16. / 9., t);
                        let vertices: &[f32] = bytemuck::cast_slice(&mesh.vertices);
                        assert!(vertices.iter().all(|v| v.is_finite()), "{id} {}", c.key);
                        Ok(vertices.to_vec())
                    };
                    changed |= sample(c.min)? != sample(c.max)?;
                }
                assert!(changed, "{id} parameter {} has no effect", c.key);
                fx.params.clone_from(&fx.defaults);
            }
        }
        Ok(())
    }

    #[test]
    fn viewer_and_capture_options() {
        let parse = |args: &str| -> Result<()> {
            Args::try_parse_from(std::iter::once("classicfx").chain(args.split_whitespace()))?
                .validate()
        };
        assert!(parse("").is_ok());
        assert!(parse("starwell --time 0.25 --paused --yaw -35").is_ok());
        assert!(parse("--capture captures --times 0,2,4").is_ok());
        assert!(parse("--grid --paused").is_ok());
        assert!(parse("--grid 3 --demo --capture captures").is_ok());
        assert!(parse("--grid --demo --capture captures").is_ok());
        assert!(parse("--grid --capture captures --width 1920 --height 1080").is_ok());
        for invalid in [
            "--grid fireball",
            "--grid 4",
            "--grid --set sparks=10",
            "--grid --list",
            "--grid --demo",
            "--demo --capture captures",
            "--grid --demo --capture captures --time 2",
            "--time 0,1",
            "--time NaN",
            "--pitch 90",
            "--zoom 0",
            "--yaw inf",
            "--capture out --paused",
        ] {
            assert!(parse(invalid).is_err(), "{invalid}");
        }
    }
}
