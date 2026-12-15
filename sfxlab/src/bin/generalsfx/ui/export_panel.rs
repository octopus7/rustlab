//! Non-blocking asset handoff. Each job owns its selection and destination.
use super::{ACCENT, BAR, Category, DIM, RULE, TEXT};
use crate::{data::Effect, export, placement::Placement};
use anyhow::{Context, Result};
use eframe::egui::{self, Align2, Context as UiContext, RichText, Stroke, vec2};
use std::{
    path::{Path, PathBuf},
    thread::JoinHandle,
    time::Duration,
};

pub(super) struct ExportPanel {
    pub open: bool,
    root: PathBuf,
    folder: PathBuf,
    job: Option<JoinHandle<Result<PathBuf>>>,
    label: String,
    saved: Option<PathBuf>,
    error: Option<String>,
    copied: bool,
}

impl ExportPanel {
    pub fn new(root: &Path) -> Result<Self> {
        let root = std::path::absolute(root)?;
        // Works both beside a portable installation and in a Cargo checkout.
        let base = if root.ends_with("general/effects") {
            root.ancestors().nth(2).unwrap_or(&root)
        } else {
            root.parent().unwrap_or(&root)
        };
        let folder = base.join("captures").join("exports");
        Ok(Self {
            open: false,
            root,
            folder,
            job: None,
            label: String::new(),
            saved: None,
            copied: false,
            error: None,
        })
    }

    pub fn busy(&self) -> bool {
        self.job.is_some()
    }

    fn start(&mut self, ids: Vec<String>, placement: Option<Placement>, label: String) {
        if self.busy() {
            return;
        }
        self.label = label;
        self.error = None;
        self.saved = None;
        self.copied = false;
        let root = self.root.clone();
        let folder = self.folder.clone();
        match std::thread::Builder::new()
            .name("general-sfx-export".into())
            .spawn(move || export::package(&root, &ids, placement, &folder))
        {
            Ok(job) => self.job = Some(job),
            Err(error) => self.error = Some(error.to_string()),
        }
    }

    pub fn poll(&mut self, ctx: &UiContext) {
        if self.job.as_ref().is_some_and(JoinHandle::is_finished) {
            let result = self.job.take().unwrap().join().unwrap_or_else(|_| {
                Err(anyhow::anyhow!("The export worker stopped unexpectedly."))
            });
            match result {
                Ok(path) => self.saved = Some(path),
                Err(e) => self.error = Some(format!("{e:#}")),
            }
        }
        if self.busy() {
            ctx.request_repaint_after(Duration::from_millis(80));
        }
    }

    fn reveal(path: &Path) -> Result<()> {
        #[cfg(target_os = "windows")]
        let tool = "explorer.exe";
        #[cfg(target_os = "macos")]
        let tool = "open";
        #[cfg(not(any(target_os = "macos", target_os = "windows")))]
        let tool = "xdg-open";
        let child = std::process::Command::new(tool)
            .arg(path)
            .spawn()
            .context("Could not open export folder")?;
        // Reap the short-lived launcher without blocking the viewer.
        std::thread::spawn(move || {
            let mut child = child;
            let _ = child.wait();
        });
        Ok(())
    }

    pub fn show(
        &mut self,
        ctx: &UiContext,
        effect: &Effect,
        placement: Placement,
        collection: &[String],
        loading: bool,
    ) {
        if !self.open {
            return;
        }
        let world = Category::of(effect) == Category::World;
        let group = if world { "World" } else { "States" };
        let ids: Vec<_> = std::iter::once(effect.id.clone())
            .chain(effect.overlay.as_ref().map(|part| part.id.clone()))
            .collect();
        let mix = (world && ids.len() == 2).then_some(placement);
        let mut open = true;
        egui::Window::new("Export assets")
            .id(egui::Id::new("asset_export_window"))
            .open(&mut open)
            .fade_in(false)
            .fade_out(false)
            .collapsible(false)
            .anchor(Align2::RIGHT_TOP, vec2(-12., 52.))
            .resizable(false)
            .frame(egui::Frame::new().fill(BAR).stroke(Stroke::new(1., RULE)).corner_radius(8).inner_margin(14))
            .show(ctx, |ui| {
                ui.set_width(316.);
                ui.spacing_mut().item_spacing = vec2(8., 8.);
                let selection = ids.join("  +  ");
                ui.label(RichText::new(&selection).monospace().color(ACCENT));
                let details = if mix.is_some() {
                    "Both 3D components, all layers, mix placement and UE 5.8 build tools"
                } else if world {
                    "All layers, 3D assets, motion, camera and UE 5.8 build tools"
                } else {
                    "Textures, mesh data, emitter settings and curves for the selected character states"
                };
                ui.colored_label(TEXT, details);
                ui.add_enabled_ui(!loading && !self.busy(), |ui| {
                    ui.horizontal(|ui| {
                        let main = egui::Button::new(RichText::new("Export selection").color(ACCENT))
                            .fill(egui::Color32::from_rgb(36,69,72));
                        if ui.add_sized([154., 32.], main).clicked() {
                            self.start(ids, mix, selection);
                        }
                        let all = format!("All {group}  ({})", collection.len());
                        if ui.add_sized([154., 32.], egui::Button::new(&all)).clicked() {
                            self.start(collection.to_vec(), None, all);
                        }
                    });
                });
                ui.separator();
                if self.busy() {
                    ui.horizontal(|ui| {
                        ui.spinner();
                        ui.colored_label(TEXT, format!("Writing {}", self.label));
                    });
                } else if let Some(saved) = &self.saved {
                    ui.colored_label(ACCENT, format!("Saved  ·  {}", self.label));
                    ui.horizontal(|ui| {
                        if ui.button("Open folder").clicked()
                            && let Err(e) = Self::reveal(saved)
                        {
                            self.error = Some(format!("{e:#}"));
                        }
                        if ui.button(if self.copied { "Copied" } else { "Copy path" }).clicked() {
                            ctx.copy_text(saved.to_string_lossy().into_owned());
                            self.copied = true;
                        }
                    });
                } else {
                    ui.colored_label(DIM, "Each export creates a new folder.");
                }
                if let Some(error) = &self.error {
                    ui.colored_label(egui::Color32::from_rgb(251,153,127),error);
                }
                let path = self.saved.as_ref().unwrap_or(&self.folder).display().to_string();
                ui.add(egui::Label::new(RichText::new(&path).monospace().size(11.).color(DIM))
                    .truncate()).on_hover_text(path);
            });
        self.open = open;
    }
}

impl Drop for ExportPanel {
    fn drop(&mut self) {
        // Finish the last write if the viewer closes mid-export.
        if let Some(job) = self.job.take() {
            let _ = job.join();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        Args,
        ui::{Viewer, box_at},
    };
    use clap::Parser;
    use eframe::{
        egui::{Event, PointerButton, Pos2, pos2},
        egui_wgpu::RenderState,
        wgpu,
    };
    use std::{fs, time::Instant};

    #[test]
    #[ignore = "requires a GPU, no desktop window"]
    fn export_tracks_the_original_selection_while_the_viewer_moves_on() -> Result<()> {
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let args = Args::try_parse_from([
            "generalsfx",
            "magma",
            "--overlay",
            "eruption",
            "--delay",
            "0.91",
            "--scale",
            "0.36",
            "--paused",
        ])?;
        let ctx = UiContext::default();
        let mut viewer = Viewer::new(args, &gpu, &ctx)?;
        let folder = skillbook::capture::reserve(Path::new("captures/general-tests"))?;
        viewer.export.folder = folder.clone();
        let frame = |viewer: &mut Viewer, events| {
            let input = egui::RawInput {
                screen_rect: Some(box_at(0., 0., 1360., 860.)),
                events,
                ..Default::default()
            };
            ctx.run_ui(input, |ui| viewer.paint(ui, &gpu))
        };
        let click = |viewer: &mut Viewer, pos: Pos2| {
            let mut output = egui::FullOutput::default();
            for pressed in [true, false] {
                output.append(frame(
                    viewer,
                    vec![
                        Event::PointerMoved(pos),
                        Event::PointerButton {
                            pos,
                            button: PointerButton::Primary,
                            pressed,
                            modifiers: Default::default(),
                        },
                    ],
                ));
            }
            output
        };
        let mut output = frame(&mut viewer, vec![]);
        output.append(click(&mut viewer, pos2(1300., 28.)));
        assert!(viewer.export.open);
        for _ in 0..4 {
            output.append(frame(&mut viewer, vec![]));
        }
        let screenshot = folder.join("export.png");
        skillbook::player::screenshot(&gpu, &ctx, output, [1360, 860], &screenshot)?;
        println!("Panel at {}", screenshot.display());
        click(&mut viewer, pos2(1095., 194.)).drop_without_applying_deltas();
        assert!(viewer.export.busy());
        viewer.load(&gpu, "storm".into(), None);
        viewer.play = true;
        let initial = viewer.time;
        let start = Instant::now();
        while viewer.export.busy() || viewer.pending.is_some() {
            frame(&mut viewer, vec![]).drop_without_applying_deltas();
            assert!(start.elapsed() < Duration::from_secs(45));
            std::thread::sleep(Duration::from_millis(5));
        }
        assert_ne!(viewer.time, initial);
        assert_eq!(viewer.engine.effect().id, "storm");
        assert_eq!(viewer.export.error, None);
        let path = viewer.export.saved.as_ref().unwrap();
        assert!(path.join("ue58/Build.ps1").is_file());
        assert!(path.join("magma/magma_material.hlsl").is_file());
        assert!(path.join("eruption/eruption_motion.png").is_file());
        assert!(!path.join("storm").exists());
        assert!(
            fs::read_to_string(path.join("composition.csv"))?
                .contains("eruption,Overlay,0.91,0.36")
        );
        fs::remove_dir_all(folder)?;
        Ok(())
    }
}
