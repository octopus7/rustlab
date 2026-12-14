mod batch;
mod catalog;
mod render;
mod shots;
mod showcase;
mod ui;

use anyhow::{Result, ensure};
use clap::Parser;
use std::path::PathBuf;

#[derive(Parser)]
#[command(version, about = "Browse real-time 3D effects or render them offline.")]
struct Args {
    #[command(flatten)]
    camera: render::Camera,
    /// Effect to open. With --capture, name any number of effects (default: all).
    #[arg(value_name = "ID")]
    ids: Vec<String>,
    /// Open one effect directly.
    #[arg(long, short, value_name = "ID", conflicts_with = "ids")]
    effect: Option<String>,
    /// Use a different effects directory.
    #[arg(long, default_value = concat!(env!("CARGO_MANIFEST_DIR"), "/effects"))]
    root: PathBuf,
    /// List all effect IDs without starting the renderer.
    #[arg(long, conflicts_with_all = ["ids", "effect", "capture", "new"])]
    list: bool,
    /// Reserve a new folder and populate it with a starter effect.
    #[arg(long, value_name = "ID", conflicts_with_all = ["ids", "effect", "capture"])]
    new: Option<String>,
    /// Full-screen 5 x 4 cards. S toggles developer picks.
    #[arg(long, conflicts_with_all=["ids","effect","capture","new","list","video"])]
    film: bool,
    /// Encode the 1080p developer picks and full catalog reel with FFmpeg.
    #[arg(long, value_name="FILE.mp4", conflicts_with_all=["ids","effect","capture","new","list"])]
    video: Option<PathBuf>,
    /// Save 480x480 PNGs and a Markdown report in a new run directory.
    #[arg(long, value_name = "DIR")]
    capture: Option<PathBuf>,
    #[command(flatten)]
    shots: shots::Options,
    /// Archive the source files used by this run in sources/<ID>/.
    #[arg(long, requires = "capture")]
    save_source: bool,
    /// Maximum simultaneous capture workers.
    #[arg(long, short, requires = "capture", default_value_t = 4, value_parser = clap::value_parser!(u16).range(1..=64))]
    jobs: u16,
}

fn main() -> Result<()> {
    let mut args = Args::parse();
    args.camera.validate()?;
    if let Some(id) = args.new {
        return catalog::create(&args.root, &id);
    }
    args.ids.extend(args.effect);
    for id in &args.ids {
        ensure!(catalog::valid_id(id), "invalid effect ID '{id}'");
    }
    if let Some(out) = args.capture {
        let shots = args.shots.plan(args.camera)?;
        let effects = if args.ids.is_empty() {
            catalog::discover(&args.root)?
        } else {
            let mut seen = std::collections::HashSet::new();
            args.ids
                .iter()
                .filter(|id| seen.insert(*id))
                .map(|id| catalog::Effect::load(&args.root, id))
                .collect()
        };
        ensure!(!effects.is_empty(), "no effects to capture");
        return batch::capture(&effects, &out, &shots, args.jobs as usize, args.save_source);
    }
    let effects = catalog::discover(&args.root)?;
    if args.list {
        for effect in effects {
            match effect.meta {
                Ok(m) => println!("{}\t{}\t{}\t{}", effect.id, m.scale, m.title, m.description),
                Err(err) => eprintln!("{}: {err:#}", effect.id),
            }
        }
        return Ok(());
    }
    ensure!(args.ids.len() <= 1, "multiple IDs require --capture DIR");
    let selected = args
        .ids
        .first()
        .map(|id| {
            effects
                .iter()
                .position(|e| e.id == *id)
                .ok_or_else(|| anyhow::anyhow!("unknown effect '{id}', see --list"))
        })
        .transpose()?;
    if args.film || args.video.is_some() {
        ensure!(!effects.is_empty(), "no effects to film");
    }
    if let Some(path) = args.video {
        return showcase::film::encode(args.root, effects, args.camera, &path);
    }
    showcase::run(args.root, effects, selected, args.camera, args.film)
}
