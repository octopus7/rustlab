mod anchors;
mod atlas;
mod capture;
mod clip;
mod data;
mod engine;
mod export;
mod jobs;
mod particles;
mod placement;
mod ui;
mod world;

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

#[derive(Clone, Copy, Debug, Serialize, Deserialize, clap::ValueEnum)]
enum WorldView {
    Director,
    Wide,
    Overhead,
    Low,
    Sky,
}

#[derive(Clone, Debug, Parser, Serialize, Deserialize)]
#[command(
    version,
    about = "General VFX • Preview world effects and elemental character states."
)]
#[command(group(clap::ArgGroup::new("action").args(["list","check","capture","queue","serve","ui_preview","export"])))]
struct Args {
    /// One effect folder. Defaults to meteor in the viewer.
    id: Option<String>,
    /// Add another effect in the same collection, keeping the first stage and camera.
    #[arg(long, value_name = "ID", requires = "id")]
    overlay: Option<String>,
    #[command(flatten)]
    #[serde(default)]
    placement: placement::Placement,
    /// Folder with effect subdirectories.
    #[arg(long,default_value_os_t=default_root())]
    root: PathBuf,
    /// Show installed IDs without loading their assets.
    #[arg(long)]
    list: bool,
    /// Check the manifest, assets and shaders without starting a GPU.
    #[arg(long)]
    check: bool,
    /// Export source assets, Z-up meshes, animation and optional UE 5.8 build tools.
    #[arg(long, value_name = "DIR")]
    export: Option<PathBuf>,
    /// Capture to a private run now.
    #[arg(long, value_name = "DIR")]
    capture: Option<PathBuf>,
    /// Pack a World clip into a transparent N by N image. Use with --capture or --queue.
    #[arg(long,value_name="N",conflicts_with_all=["frames","fps","material_only"])]
    flipbook: Option<u32>,
    /// Seconds sampled from --time for a flipbook. Defaults to the full four seconds.
    #[arg(long, requires = "flipbook", value_name = "SECONDS")]
    duration: Option<f32>,
    /// Render World PNGs with straight alpha and no background.
    #[arg(long, conflicts_with = "material_only")]
    #[serde(default)]
    transparent: bool,
    /// Hold the World camera at this time while the effects keep moving.
    #[arg(long, value_name = "SECONDS")]
    fixed_shot: Option<f32>,
    /// Freeze the effect at --time and orbit once over --frames (default 120).
    #[arg(long, conflicts_with_all = ["flipbook", "fps"])]
    #[serde(default)]
    turntable: bool,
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
        default_value = "1.7",
        default_value_if("flipbook", clap::builder::ArgPredicate::IsPresent, "0")
    )]
    time: Vec<f32>,
    #[arg(
        long,
        default_value_t = 1,
        default_value_if("turntable", "true", "120")
    )]
    frames: u32,
    #[arg(long, default_value_t = 30.)]
    fps: f32,
    #[arg(
        long,
        default_value_t = 768,
        default_value_if("flipbook", clap::builder::ArgPredicate::IsPresent, "512")
    )]
    width: u32,
    #[arg(
        long,
        default_value_t = 768,
        default_value_if("flipbook", clap::builder::ArgPredicate::IsPresent, "512")
    )]
    height: u32,
    #[arg(long,allow_negative_numbers=true,default_value_t=-40.)]
    yaw: f32,
    #[arg(long, default_value_t = 10., allow_negative_numbers = true)]
    pitch: f32,
    #[arg(long, default_value_t = 1.06)]
    zoom: f32,
    /// Include both figures and the full combat stage.
    #[arg(long)]
    duel: bool,
    /// World camera preset. The default follows the baked shot.
    #[arg(long, value_enum, conflicts_with = "duel")]
    view: Option<WorldView>,
    /// Override the master curve, from 0 to 1.
    #[arg(long)]
    intensity: Option<f32>,
    #[arg(long, default_value_t = 17)]
    seed: u32,
    /// Solo one layer by its one-based index.
    #[arg(long, conflicts_with = "material_only")]
    solo: Option<usize>,
    /// Show only the listed layer numbers, starting at 1.
    #[arg(long, value_delimiter=',', conflicts_with_all=["solo","material_only"])]
    #[serde(default)]
    layers: Vec<usize>,
    /// Show the landscape or character material alone.
    #[arg(long, conflicts_with = "no_material")]
    material_only: bool,
    /// Hide the landscape or the character surface treatment.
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
            focus: match self.view {
                Some(WorldView::Wide) => Focus::Duel,
                Some(WorldView::Overhead) => Focus::Quarter,
                Some(WorldView::Low) => Focus::Caster,
                Some(WorldView::Sky) => Focus::Track,
                _ if self.duel => Focus::Duel,
                _ => Focus::Target,
            },
            fixed_camera: true,
        }
    }
    fn validate(&self) -> Result<()> {
        let mut camera = self.camera();
        // A world orbit is relative to the shot. Validate its actual domain
        // after loading the component; rig views keep the Skillbook limits.
        ensure!((-78.0..=98.0).contains(&camera.pitch), "Pitch out of range");
        camera.pitch = 10.;
        camera.validate()?;
        if self.turntable {
            ensure!(
                (self.capture.is_some() || self.queue.is_some())
                    && self.flipbook.is_none()
                    && self.frames > 1
                    && self.time.len() == 1,
                "Turntable requires --capture or --queue, one time and at least two frames"
            );
        }
        if self.transparent || self.flipbook.is_some() {
            ensure!(
                (self.capture.is_some() || self.queue.is_some()) && !self.material_only,
                "Transparent output requires a World --capture or --queue with visible layers"
            );
        }
        ensure!(
            self.duration
                .is_none_or(|x| self.flipbook.is_some() && (0.01..=4.).contains(&x)),
            "Flipbook duration must be 0.01..4 seconds"
        );
        if let Some(side) = self.flipbook {
            ensure!(
                self.frames == 1 && self.time.len() == 1 && (2..=16).contains(&side),
                "Use one start time and a 2..16 flipbook grid"
            );
            ensure!(
                self.width.max(self.height) <= 8192 / side,
                "Flipbook must fit in 8192 by 8192 pixels"
            );
        }
        ensure!(
            self.fixed_shot.is_none_or(|x| (0.0..=4.).contains(&x)),
            "Camera sample must be in 0..4"
        );
        if let Some(id) = &self.id {
            ensure!(data::valid_id(id), "Invalid effect ID");
        }
        if let Some(other) = &self.overlay {
            ensure!(
                data::valid_id(other) && self.id.as_ref() != Some(other),
                "Expected another valid overlay ID"
            );
        }
        self.placement.validate()?;
        ensure!(
            self.overlay.is_some() || self.placement == placement::Placement::default(),
            "Placement requires an overlay"
        );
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
        if effect.clip.is_none() {
            ensure!(
                self.view.is_none()
                    && self.placement == placement::Placement::default()
                    && self.fixed_shot.is_none()
                    && self.flipbook.is_none()
                    && !self.transparent,
                "World cameras, placement and transparent output require a World component"
            );
            self.camera().validate()?;
        }
        let n = effect.layer_count();
        ensure!(
            self.solo.is_none_or(|i| (1..=n).contains(&i))
                && self.layers.iter().all(|i| (1..=n).contains(i)),
            "Layer index must be 1..{n}"
        );
        Ok(Controls {
            fixed_shot: self.fixed_shot,
            placement: self.placement,
            seed: self.seed,
            intensity: self.intensity,
            material: !self.no_material && self.solo.is_none() && self.layers.is_empty(),
            enabled: (1..=n)
                .map(|i| {
                    !self.material_only
                        && self.solo.is_none_or(|s| s == i)
                        && (self.layers.is_empty() || self.layers.contains(&i))
                })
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
                        "OK  {id}  {} layers, {} primary triangles",
                        effect.layer_count(),
                        effect.clip.as_ref().map_or(effect.mesh.len(), |c| c
                            .models
                            .iter()
                            .map(Vec::len)
                            .sum())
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
    ui::run(args).context("General VFX viewer")
}
