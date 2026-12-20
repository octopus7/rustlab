mod capture;
mod effect;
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
    #[arg(long, conflicts_with_all = ["id", "capture", "paused"])]
    list: bool,
    #[command(flatten)]
    camera: Camera,
    /// Start the viewer paused.
    #[arg(long, conflicts_with = "capture")]
    paused: bool,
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
    let id = args
        .id
        .as_ref()
        .or(ids.first())
        .context("no effects found")?;
    ensure!(ids.contains(id), "unknown effect '{id}', see --list");
    let effect = Effect::load(&args.root.join(id))?;
    if let Some(out) = args.capture {
        capture::run(
            &out,
            [args.width, args.height],
            effect,
            args.camera,
            &args.time,
        )
    } else {
        player::run(effect, args.camera, args.time[0], args.paused)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sample_is_seekable_and_loops() -> Result<()> {
        let args = Args::try_parse_from(["classicfx"])?;
        assert!(
            effect::discover(&args.root)?
                .iter()
                .any(|id| id == "starwell")
        );
        let effect = Effect::load(&args.root.join("starwell"))?;
        let mut mesh = mesh::Mesh::default();
        let sample = |mesh: &mut mesh::Mesh, t| {
            mesh.frame(&effect.settings, args.camera, 16. / 9., t);
            bytemuck::cast_slice::<_, u8>(&mesh.vertices).to_vec()
        };
        let first = sample(&mut mesh, 0.);
        assert!(sample(&mut mesh, 1.) != first);
        assert!(sample(&mut mesh, effect.settings.duration) == first);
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
        for invalid in [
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
