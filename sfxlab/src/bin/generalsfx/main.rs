mod anchors;
mod capture;
mod data;
mod engine;
mod export;
mod jobs;
mod particles;
mod ui;

use anyhow::{Context, Result, ensure};
use clap::Parser;
use data::Effect;
use engine::Controls;
use serde::{Deserialize, Serialize};
use skillbook::camera::{Camera, Focus};
use std::path::{Path, PathBuf};

fn default_root() -> PathBuf {
    let effects = Path::new("general/effects");
    if let Ok(exe) = std::env::current_exe() {
        for base in exe.ancestors().skip(1).take(3) {
            let candidate = base.join(effects);
            if candidate.is_dir() {
                return candidate;
            }
        }
    }
    Path::new(env!("CARGO_MANIFEST_DIR")).join(effects)
}

#[derive(Clone, Debug, Parser, Serialize, Deserialize)]
#[command(
    version,
    about = "General SFX • Preview texture, mesh and particle components on a moving rig."
)]
#[command(group(clap::ArgGroup::new("action").args(["list","check","capture","queue","serve","ui_preview","export"])))]
struct Args {
    /// One effect folder. Defaults to freezing in the viewer.
    id: Option<String>,
    /// Add the emitter layers from another component, keeping the first material.
    #[arg(long, value_name = "ID", requires = "id")]
    overlay: Option<String>,
    /// Folder with effect subdirectories.
    #[arg(long,default_value_os_t=default_root())]
    root: PathBuf,
    /// Show installed IDs without loading their assets.
    #[arg(long)]
    list: bool,
    /// Check the manifest, assets and shaders without starting a GPU.
    #[arg(long)]
    check: bool,
    /// Export named textures, Z-up OBJ meshes, emitter parameters and curves.
    #[arg(long, value_name = "DIR")]
    export: Option<PathBuf>,
    /// Capture to a private run now.
    #[arg(long, value_name = "DIR")]
    capture: Option<PathBuf>,
    /// Submit an immutable capture to --serve and return immediately.
    #[arg(long, value_name = "DIR")]
    queue: Option<PathBuf>,
    /// Run the headless render worker until interrupted.
    #[arg(long, value_name = "DIR", conflicts_with = "id")]
    serve: Option<PathBuf>,
    /// Exit when the render queue is empty.
    #[arg(long, requires = "serve")]
    drain: bool,
    /// Render the interactive workspace once without opening a window.
    #[arg(long, value_name = "DIR")]
    ui_preview: Option<PathBuf>,
    /// Seconds in the four-second loop. Multiple times are accepted for capture.
    #[arg(
        long,
        visible_alias = "times",
        value_delimiter = ',',
        default_value = "1.7"
    )]
    time: Vec<f32>,
    #[arg(long, default_value_t = 1)]
    frames: u32,
    #[arg(long, default_value_t = 30.)]
    fps: f32,
    #[arg(long, default_value_t = 768)]
    width: u32,
    #[arg(long, default_value_t = 768)]
    height: u32,
    #[arg(long,allow_negative_numbers=true,default_value_t=-40.)]
    yaw: f32,
    #[arg(long, default_value_t = 10.)]
    pitch: f32,
    #[arg(long, default_value_t = 1.06)]
    zoom: f32,
    /// Include both figures and the full combat stage.
    #[arg(long)]
    duel: bool,
    /// Override the master curve, from 0 to 1.
    #[arg(long)]
    intensity: Option<f32>,
    #[arg(long, default_value_t = 17)]
    seed: u32,
    /// Solo one emitter by its one-based index.
    #[arg(long, conflicts_with = "material_only")]
    solo: Option<usize>,
    /// Hide all emitters.
    #[arg(long, conflicts_with = "no_material")]
    material_only: bool,
    /// Hide the surface treatment and contact light.
    #[arg(long)]
    no_material: bool,
    /// Start the interactive viewer paused.
    #[arg(long)]
    paused: bool,
}
impl Args {
    fn camera(&self) -> Camera {
        Camera {
            yaw: self.yaw,
            pitch: self.pitch,
            zoom: self.zoom,
            focus: if self.duel {
                Focus::Duel
            } else {
                Focus::Target
            },
            fixed_camera: true,
        }
    }
    fn validate(&self) -> Result<()> {
        self.camera().validate()?;
        if let Some(id) = &self.id {
            ensure!(data::valid_id(id), "Invalid effect ID");
        }
        if let Some(other) = &self.overlay {
            ensure!(
                data::valid_id(other) && self.id.as_ref() != Some(other),
                "Expected another valid overlay ID"
            );
        }
        ensure!(
            self.time.len() <= 10000
                && !self.time.is_empty()
                && self.time.iter().all(|t| t.is_finite() && *t >= 0.),
            "Expected nonnegative times"
        );
        ensure!(
            (1..=10000).contains(&self.frames) && (self.frames == 1 || self.time.len() == 1),
            "Use 1..10000 frames and one start time for a sequence"
        );
        ensure!((0.01..=1000.).contains(&self.fps), "FPS out of range");
        ensure!(
            [self.width, self.height]
                .iter()
                .all(|v| (64..=4096).contains(v)),
            "Size must be 64..4096"
        );
        ensure!(
            self.intensity.is_none_or(|k| (0.0..=1.0).contains(&k)),
            "Intensity must be 0..1"
        );
        Ok(())
    }
    fn controls(&self, effect: &Effect) -> Result<Controls> {
        let n = effect.layers().count();
        ensure!(
            self.solo.is_none_or(|i| (1..=n).contains(&i)),
            "Emitter index must be 1..{n}"
        );
        Ok(Controls {
            seed: self.seed,
            intensity: self.intensity,
            material: !self.no_material && self.solo.is_none(),
            enabled: (1..=n)
                .map(|i| !self.material_only && self.solo.is_none_or(|s| s == i))
                .collect(),
        })
    }
}

fn main() -> Result<()> {
    let args = Args::parse();
    args.validate()?;
    if let Some(dir) = &args.serve {
        return jobs::serve(dir, args.drain);
    }
    if let Some(out) = &args.export {
        return export::write(&args, out);
    }
    if args.capture.is_some() || args.queue.is_some() {
        ensure!(
            args.id.is_some(),
            "Name one effect for each independent job"
        );
        return if args.queue.is_some() {
            jobs::enqueue(&args)
        } else {
            jobs::capture(&args)
        };
    }
    if args.list || args.check {
        let ids = match &args.id {
            Some(id) => vec![id.clone()],
            None => data::ids(&args.root)?,
        };
        ensure!(!ids.is_empty(), "No effects found");
        let mut errors = 0;
        for id in ids {
            if args.list {
                println!("{id}");
                continue;
            }
            let result =
                Effect::compose(&args.root, &id, args.overlay.as_deref()).and_then(|effect| {
                    args.controls(&effect)?;
                    engine::validate_shader(&effect)?;
                    println!(
                        "OK  {id}  {} emitters, {} primary triangles",
                        effect.layers().count(),
                        effect.mesh.len()
                    );
                    Ok(())
                });
            if let Err(e) = result {
                eprintln!("FAIL  {id}  {e:#}");
                errors += 1;
            }
        }
        ensure!(errors == 0, "{errors} effect(s) failed");
        return Ok(());
    }
    ensure!(
        args.time.len() == 1 && args.frames == 1,
        "Multiple shots require --capture or --queue"
    );
    ui::run(args).context("General SFX viewer")
}
