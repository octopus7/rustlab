pub mod film;
use crate::{
    catalog::{self, Effect},
    render, ui,
};
use eframe::{
    egui::{self, Key, TextureId},
    egui_wgpu::RenderState,
    wgpu,
};
use std::{
    collections::{HashMap, HashSet},
    fs, io,
    path::{Path, PathBuf},
};

// Independent markers avoid overwriting other windows' selections.
const FAVORITES: &str = ".vfxlab-favorites";

fn read_favorites(root: &Path) -> io::Result<HashSet<String>> {
    let mut ids = HashSet::new();
    let entries = match fs::read_dir(root.join(FAVORITES)) {
        Err(e) if e.kind() == io::ErrorKind::NotFound => return Ok(ids),
        other => other?,
    };
    for entry in entries {
        let entry = entry?;
        if let Some(id) = entry.file_name().to_str().filter(|s| catalog::valid_id(s))
            && entry.file_type()?.is_file()
        {
            ids.insert(id.to_owned());
        }
    }
    Ok(ids)
}

struct Browser {
    film: bool,
    side: usize,
    favorites: HashSet<String>,
    filters: ui::Filters,
    recommended: HashSet<&'static str>,
    matches: Vec<usize>,
    cursor: usize,
    detail: bool,
}

impl Browser {
    fn new(len: usize, selected: Option<usize>) -> Self {
        Self {
            film: false,
            side: 2,
            favorites: HashSet::new(),
            filters: ui::Filters::default(),
            recommended: include_str!("recommended.txt").lines().collect(),
            matches: (0..len).collect(),
            cursor: selected.unwrap_or(0),
            detail: selected.is_some(),
        }
    }

    fn load_favorites(&mut self, root: &Path) -> Option<String> {
        match read_favorites(root) {
            Ok(ids) => {
                self.favorites = ids;
                None
            }
            Err(e) => Some(format!("Could not load favorites. {e}")),
        }
    }

    fn toggle_favorite(&mut self, root: &Path, id: &str) -> io::Result<()> {
        debug_assert!(catalog::valid_id(id));
        let dir = root.join(FAVORITES);
        let path = dir.join(id);
        if self.favorites.contains(id) {
            match fs::remove_file(path) {
                Err(e) if e.kind() != io::ErrorKind::NotFound => return Err(e),
                _ => {}
            }
            self.favorites.remove(id);
        } else {
            fs::create_dir_all(dir)?;
            fs::OpenOptions::new()
                .create(true)
                .truncate(false)
                .write(true)
                .open(path)?;
            self.favorites.insert(id.to_owned());
        }
        Ok(())
    }

    fn filter(&mut self, effects: &[Effect], query: &str, keep_id: Option<&str>) {
        let query = query.trim().to_lowercase();
        // Keep the original size ordering within a rank. Typing an exact
        // ID still selects that scene even if a different description matches.
        let mut ranked: Vec<_> = effects
            .iter()
            .enumerate()
            .filter_map(|(i, e)| {
                if (self.filters.favorites && !self.favorites.contains(&e.id))
                    || (self.filters.recommended && !self.recommended.contains(e.id.as_str()))
                {
                    return None;
                }
                if query.is_empty() || e.id == query {
                    return Some((0, i));
                }
                let meta = e.meta.as_ref().ok();
                let title = meta.map(|m| m.title.to_lowercase()).unwrap_or_default();
                if title == query {
                    return Some((0, i));
                }
                let description = meta
                    .map(|m| m.description.to_lowercase())
                    .unwrap_or_default();
                let mut rank = 1;
                for word in query.split_whitespace() {
                    if let Some(scale) = word.strip_prefix('#') {
                        if !meta.is_some_and(|m| m.scale.eq_ignore_ascii_case(scale)) {
                            return None;
                        }
                    } else if !e.id.contains(word) && !title.contains(word) {
                        if !description.contains(word) {
                            return None;
                        }
                        rank = 2;
                    }
                }
                Some((rank, i))
            })
            .collect();
        ranked.sort_unstable();
        self.matches = ranked.into_iter().map(|(_, i)| i).collect();
        let keep = self
            .matches
            .iter()
            .position(|&i| Some(effects[i].id.as_str()) == keep_id);
        self.cursor = keep.unwrap_or(0);
        self.detail &= keep.is_some();
    }

    fn stride(&self) -> usize {
        if self.film {
            film::PAGE
        } else if self.detail {
            1
        } else {
            self.side * self.side
        }
    }

    fn visible(&self) -> &[usize] {
        let start = self.cursor / self.stride() * self.stride();
        &self.matches[start..(start + self.stride()).min(self.matches.len())]
    }

    fn step(&mut self, direction: isize) {
        let stride = self.stride();
        let pages = self.matches.len().div_ceil(stride);
        if pages > 0 {
            let page = (self.cursor / stride) as isize;
            self.cursor = (page + direction).rem_euclid(pages as isize) as usize * stride;
        }
    }

    fn open(&mut self, slot: usize) {
        if slot < self.visible().len() {
            self.cursor = self.cursor / self.stride() * self.stride() + slot;
            self.detail = true;
        }
    }
}

struct Preview {
    scene: render::Scene,
    image: wgpu::Texture,
    id: TextureId,
}

impl Preview {
    fn new(
        gpu: &RenderState,
        noise: &render::Noise,
        effect: &Effect,
        [w, h]: [u32; 2],
    ) -> anyhow::Result<Self> {
        let scene = render::Scene::compile(&gpu.device, noise, effect)?;
        let image = render::texture(&gpu.device, w, h);
        let id = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &image.create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Ok(Self { scene, image, id })
    }

    fn resize(&mut self, gpu: &RenderState, [w, h]: [u32; 2]) {
        if self.image.width() != w || self.image.height() != h {
            self.image = render::texture(&gpu.device, w, h);
            gpu.renderer.write().update_egui_texture_from_wgpu_texture(
                &gpu.device,
                &self.image.create_view(&Default::default()),
                wgpu::FilterMode::Linear,
                self.id,
            );
        }
    }
}

struct Lab {
    noise: render::Noise,
    camera: render::Camera,
    home: render::Camera,
    orbit: bool,
    root: PathBuf,
    effects: Vec<Effect>,
    view: Browser,
    previews: HashMap<usize, Result<Preview, String>>,
    search: String,
    time: f32,
    paused: bool,
    clean: bool,
    error: Option<String>,
}

impl Lab {
    fn new(
        gpu: &RenderState,
        root: PathBuf,
        effects: Vec<Effect>,
        selected: Option<usize>,
        camera: render::Camera,
    ) -> Self {
        let mut view = Browser::new(effects.len(), selected);
        let error = view.load_favorites(&root);
        Self {
            noise: render::Noise::new(&gpu.device, &gpu.queue),
            camera,
            home: camera,
            orbit: false,
            root,
            view,
            effects,
            previews: HashMap::new(),
            search: String::new(),
            time: 0.0,
            paused: false,
            clean: false,
            error,
        }
    }
    fn release_hidden(&mut self, gpu: &RenderState, all: bool) {
        self.previews.retain(|i, preview| {
            let keep = !all && self.view.visible().contains(i);
            if !keep && let Ok(preview) = preview {
                gpu.renderer.write().free_texture(&preview.id);
            }
            keep
        });
    }

    fn reload(&mut self, gpu: &RenderState) {
        match catalog::discover(&self.root) {
            Ok(effects) => {
                self.release_hidden(gpu, true);
                let keep = self
                    .view
                    .visible()
                    .first()
                    .map(|&i| self.effects[i].id.as_str());
                self.error = self.view.load_favorites(&self.root);
                self.view.filter(&effects, &self.search, keep);
                self.effects = effects;
            }
            Err(e) => self.error = Some(format!("{e:#}")),
        }
    }

    fn controls(&mut self, ui: &mut egui::Ui, gpu: &RenderState, rect: egui::Rect) {
        let effect = self
            .view
            .detail
            .then(|| &self.effects[self.view.visible()[0]]);
        let header = if self.clean {
            ui::Header::default()
        } else {
            ui::header(
                ui,
                rect,
                effect,
                &mut self.search,
                self.view.matches.len(),
                self.view.side,
                self.view.filters,
            )
        };
        let pressed = |key| ui.input(|i| i.key_pressed(key));
        if header.cycle {
            self.view.side = if self.view.side == 4 {
                2
            } else {
                self.view.side + 1
            };
            ui.ctx().request_repaint();
        }
        if header.favorites {
            self.view.filters.favorites ^= true;
        }
        if header.recommended {
            self.view.filters.recommended ^= true;
        }
        if header.changed || header.favorites || header.recommended {
            self.view.filter(&self.effects, &self.search, None);
            ui.ctx().request_repaint();
        }
        if header.reload || pressed(Key::F5) {
            self.reload(gpu);
        }
        let stride = self.view.stride();
        let footer = if self.clean {
            ui::Footer::default()
        } else {
            ui::footer(
                ui,
                rect,
                self.view.cursor / stride,
                self.view.matches.len().div_ceil(stride),
                self.view.detail,
                self.paused,
                self.time,
            )
        };
        if header.editing {
            if pressed(Key::Enter) {
                self.view.open(0);
            }
            return;
        }
        if header.back || pressed(Key::Escape) {
            self.clean = false;
            self.view.detail = false;
        }
        if footer.toggle || pressed(Key::Space) {
            self.paused = !self.paused;
        }
        if footer.restart || pressed(Key::R) {
            self.time = 0.0;
        }
        if self.view.detail && pressed(Key::O) {
            self.orbit = !self.orbit;
        }
        if pressed(Key::C) {
            self.orbit = false;
            self.camera = self.home;
        }
        if self.view.detail && (pressed(Key::H) || footer.hide) {
            self.clean = !self.clean;
        }
        let direction = footer.step + (pressed(Key::ArrowRight) || pressed(Key::PageDown)) as isize
            - (pressed(Key::ArrowLeft) || pressed(Key::PageUp)) as isize;
        if pressed(Key::Home) {
            self.view.cursor = 0;
        } else if pressed(Key::End) {
            self.view.cursor = self.view.matches.len().saturating_sub(1) / stride * stride;
        } else if direction != 0 {
            self.view.step(direction);
        }
        if !self.view.detail {
            self.clean = false;
            self.orbit = false;
            if let Some(slot) = [Key::Num1, Key::Num2, Key::Num3, Key::Num4]
                .into_iter()
                .position(pressed)
            {
                self.view.open(slot);
            }
        }
    }
}

impl eframe::App for Lab {
    fn ui(&mut self, ui: &mut egui::Ui, frame: &mut eframe::Frame) {
        self.paint(ui, frame.wgpu_render_state().expect("wgpu renderer"));
    }
}

impl Lab {
    fn paint(&mut self, ui: &mut egui::Ui, gpu: &RenderState) {
        let rect = ui.max_rect();
        ui.painter().rect_filled(rect, 0, ui::BACKGROUND);
        let dt = ui.input(|i| i.stable_dt.min(0.1));
        let previous = (self.view.detail, self.view.cursor, self.clean, self.paused);
        if self.view.film {
            self.film_controls(ui);
        } else {
            self.controls(ui, gpu, rect);
        }
        if !self.paused {
            self.time += dt;
        }
        if !self.paused || previous != (self.view.detail, self.view.cursor, self.clean, self.paused)
        {
            ui.ctx().request_repaint();
        }
        if self.view.detail {
            let area = ui::tile(rect, 0, 1, self.clean);
            let drag = ui
                .interact(area, ui.id().with("orbit"), egui::Sense::drag())
                .on_hover_cursor(egui::CursorIcon::Grab);
            if drag.dragged() {
                self.orbit = false;
                ui.ctx().set_cursor_icon(egui::CursorIcon::Grabbing);
            }
            if self.orbit {
                self.camera.yaw += 22.5 * dt;
                ui.ctx().request_repaint();
            }
            let delta = drag.drag_delta();
            self.camera.yaw = (self.camera.yaw - delta.x * 0.35).rem_euclid(360.0);
            self.camera.pitch = (self.camera.pitch + delta.y * 0.25).clamp(0.0, 80.0);
            if drag.hovered() {
                let zoom = ui.input(|i| i.smooth_scroll_delta.y * 0.002);
                self.camera.zoom = (self.camera.zoom * zoom.exp()).clamp(0.5, 2.0);
            }
        }
        self.release_hidden(gpu, false);
        let mut encoder = gpu.device.create_command_encoder(&Default::default());
        let mut action = None;
        for (slot, &i) in self.view.visible().iter().enumerate() {
            let effect = &self.effects[i];
            let tile = if self.view.film {
                film::tile(rect, slot, self.view.visible().len())
            } else {
                ui::tile(
                    rect,
                    slot,
                    if self.view.detail { 1 } else { self.view.side },
                    self.clean,
                )
            };
            let size = tile.size() * ui.ctx().pixels_per_point();
            let px = [
                size.x.round().max(1.0) as u32,
                size.y.round().max(1.0) as u32,
            ];
            let preview = self.previews.entry(i).or_insert_with(|| {
                Preview::new(gpu, &self.noise, effect, px).map_err(|e| {
                    eprintln!("{}: {e:#}", effect.id);
                    format!("{e:#}")
                })
            });
            match preview {
                Ok(p) => {
                    p.resize(gpu, px);
                    let camera = if self.view.detail {
                        self.camera
                    } else {
                        self.home
                    };
                    p.scene
                        .draw(&gpu.queue, &mut encoder, &p.image, self.time, camera);
                    egui::Image::new((p.id, tile.size()))
                        .corner_radius(if self.clean { 0 } else { 12 })
                        .paint_at(ui, tile);
                }
                Err(e) => ui::message(ui, tile, "Shader error   /   F5 to retry", e),
            }
            if self.view.film {
                ui::film_card(
                    ui,
                    tile,
                    effect,
                    self.view.recommended.contains(effect.id.as_str()),
                );
            } else if !self.view.detail
                && let Some(clicked) = ui::card(
                    ui,
                    tile,
                    effect,
                    slot,
                    self.view.favorites.contains(&effect.id),
                    self.view.recommended.contains(effect.id.as_str()),
                )
            {
                action = Some((clicked, slot, i));
            }
        }
        gpu.queue.submit([encoder.finish()]);
        if let Some((clicked, slot, i)) = action {
            match clicked {
                ui::CardAction::Open => self.view.open(slot),
                ui::CardAction::Favorite => {
                    match self.view.toggle_favorite(&self.root, &self.effects[i].id) {
                        Ok(()) => {
                            self.error = None;
                            if self.view.filters.favorites {
                                let cursor = self.view.cursor;
                                self.view.filter(&self.effects, &self.search, None);
                                self.view.cursor =
                                    cursor.min(self.view.matches.len().saturating_sub(1));
                            }
                        }
                        Err(e) => self.error = Some(format!("Could not update favorites. {e}")),
                    }
                }
            }
            ui.ctx().request_repaint();
        }
        if let Some(err) = &self.error {
            ui::message(ui, rect, "Showcase error   /   F5 to retry", err);
        } else if self.view.visible().is_empty()
            && (self.view.filters.favorites || self.view.filters.recommended)
        {
            ui::message(
                ui,
                rect,
                "No matching effects",
                "Clear your search or turn off the active filters.",
            );
        } else if self.view.visible().is_empty() {
            ui::message(
                ui,
                rect,
                "No effects found",
                "Clear the search or press F5 to refresh.",
            );
        }
    }
}

pub fn run(
    root: PathBuf,
    effects: Vec<Effect>,
    selected: Option<usize>,
    camera: render::Camera,
    film: bool,
) -> anyhow::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_fullscreen(film)
            .with_inner_size([1160.0, 800.0])
            .with_min_inner_size([720.0, 510.0]),
        ..Default::default()
    };
    eframe::run_native(
        "VFX Lab",
        options,
        Box::new(move |ctx| {
            ui::style(&ctx.egui_ctx);
            let gpu = ctx.wgpu_render_state.as_ref().expect("wgpu renderer");
            let mut lab = Lab::new(gpu, root, effects, selected, camera);
            if film {
                lab.start_film();
            }
            Ok(Box::new(lab))
        }),
    )
    .map_err(|e| anyhow::anyhow!("{e}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::Path;

    // Other authors may have unfinished scenes in the same checkout.
    fn fire_scenes() -> Vec<Effect> {
        ["candle", "torch", "campfire", "inferno"]
            .map(|id| Effect::load(Path::new("effects"), id))
            .into()
    }

    #[test]
    #[ignore = "needs a graphics adapter, no window"]
    fn paused_scene_can_orbit_reset_and_return_to_the_gallery_offline() {
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))
        .unwrap();
        let root = PathBuf::from("effects");
        let effects = fire_scenes();
        let camera = render::Camera {
            yaw: 33.0,
            pitch: 12.0,
            zoom: 1.0,
        };
        let mut lab = Lab::new(&gpu, root, effects, None, camera);
        let ctx = egui::Context::default();
        ui::style(&ctx);
        let tick = |app: &mut Lab, key| {
            let input = egui::RawInput {
                screen_rect: Some(egui::Rect::from_min_size(
                    egui::Pos2::ZERO,
                    egui::vec2(720.0, 510.0),
                )),
                events: [true, false]
                    .map(|pressed| egui::Event::Key {
                        key,
                        physical_key: None,
                        pressed,
                        repeat: false,
                        modifiers: Default::default(),
                    })
                    .into(),
                ..Default::default()
            };
            let mut output = ctx.run_ui(input, |ui| app.paint(ui, &gpu));
            // The test renders the 3D targets without presenting a window.
            output.textures_delta.clear();
        };
        tick(&mut lab, Key::Space);
        assert!(lab.paused);
        assert_eq!(lab.previews.len(), 4);
        assert!(lab.previews.values().all(Result::is_ok));
        let time = lab.time;
        tick(&mut lab, Key::Num3);
        assert!(lab.view.detail);
        assert_eq!(lab.previews.len(), 1);
        assert_eq!(lab.effects[lab.view.visible()[0]].id, "campfire");
        tick(&mut lab, Key::O);
        tick(&mut lab, Key::H);
        assert!(lab.clean && lab.camera.yaw != camera.yaw);
        assert_eq!(lab.time, time);
        tick(&mut lab, Key::C);
        assert_eq!(lab.camera.yaw, camera.yaw);
        tick(&mut lab, Key::Escape);
        assert_eq!(lab.previews.len(), 4);
        assert!(!lab.view.detail && !lab.clean);
        tick(&mut lab, Key::Space);
        assert!(!lab.paused);
        assert!(lab.time > time);
    }

    #[test]
    fn larger_grids_keep_the_selected_card_and_wrap_the_last_page() {
        let mut view = Browser::new(717, None);
        for side in [2, 3, 4] {
            view.side = side;
            view.cursor = 0;
            view.step(-1);
            assert_eq!(view.visible().last(), Some(&716));
            view.open(view.visible().len() - 1);
            assert_eq!(view.visible(), &[716]);
            view.detail = false;
            view.step(1);
            assert_eq!(view.visible().len(), side * side);
            assert_eq!(view.visible()[0], 0);
        }
    }

    #[test]
    #[ignore = "needs a graphics adapter, no window"]
    fn grid_and_heart_clicks_are_independent_and_persist_offline() {
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))
        .unwrap();
        let root = std::env::temp_dir().join(format!("vfxlab-hearts-{}", std::process::id()));
        fs::create_dir(&root).unwrap();
        let camera = render::Camera {
            yaw: 0.,
            pitch: 12.,
            zoom: 1.,
        };
        let mut lab = Lab::new(&gpu, root.clone(), fire_scenes(), None, camera);
        let ctx = egui::Context::default();
        ui::style(&ctx);
        let rect = egui::Rect::from_min_size(egui::Pos2::ZERO, egui::vec2(1160., 800.));
        let click = |app: &mut Lab, pos| {
            for pressed in [None, Some(true), Some(false), None] {
                let mut events = vec![egui::Event::PointerMoved(pos)];
                if let Some(pressed) = pressed {
                    events.push(egui::Event::PointerButton {
                        pos,
                        button: egui::PointerButton::Primary,
                        pressed,
                        modifiers: Default::default(),
                    });
                }
                let input = egui::RawInput {
                    screen_rect: Some(rect),
                    events,
                    ..Default::default()
                };
                let mut output = ctx.run_ui(input, |ui| app.paint(ui, &gpu));
                output.textures_delta.clear();
            }
        };
        let grid = egui::pos2(669., 40.);
        let filter = egui::pos2(757., 40.);
        for side in [3, 4, 2] {
            click(&mut lab, grid);
            assert_eq!(lab.view.side, side);
            let tile = ui::tile(rect, 0, side, false);
            let heart = tile.right_top() + egui::vec2(-25., 25.);
            click(&mut lab, heart);
            assert!(!lab.view.detail);
            assert!(read_favorites(&root).unwrap().contains("candle"));
            lab.view = Browser::new(4, None);
            lab.view.side = side;
            assert!(lab.view.load_favorites(&root).is_none());
            click(&mut lab, filter);
            assert_eq!(lab.view.visible(), &[0]);
            lab.view.filter(&lab.effects, "#s", None);
            assert!(lab.view.visible().is_empty());
            lab.view.filter(&lab.effects, "", None);
            click(&mut lab, heart);
            assert!(lab.view.visible().is_empty());
            assert!(read_favorites(&root).unwrap().is_empty());
            click(&mut lab, filter);
            assert_eq!(lab.view.visible().len(), 4);
        }
        lab.effects.extend(
            [
                "absolution",
                "abyssal-grasp",
                "acorn-burst",
                "aether-pump",
                "agate-shell",
                "airburst",
                "aurora",
                "avalanche",
                "bamboo-ward",
                "bell-tortoise",
                "comet-barrage",
                "zephyr-carpet",
            ]
            .map(|id| Effect::load(Path::new("effects"), id)),
        );
        lab.view = Browser::new(lab.effects.len(), None);
        click(&mut lab, grid);
        assert_eq!(lab.previews.len(), 9);
        click(&mut lab, grid);
        assert_eq!(lab.previews.len(), 16);
        assert!(lab.previews.values().all(Result::is_ok));
        click(&mut lab, ui::tile(rect, 15, 4, false).center());
        assert!(lab.view.detail);
        assert_eq!(lab.view.visible(), &[15]);
        lab.view.detail = false;
        let star = egui::pos2(713., 40.);
        click(&mut lab, star);
        assert!(lab.view.filters.recommended);
        assert!(!lab.view.visible().is_empty());
        assert!(
            lab.view
                .visible()
                .iter()
                .all(|&i| lab.view.recommended.contains(lab.effects[i].id.as_str()))
        );
        click(&mut lab, filter);
        assert!(lab.view.visible().is_empty());
        click(&mut lab, star);
        assert!(lab.view.filters.favorites && !lab.view.filters.recommended);
        fs::remove_dir(root.join(FAVORITES)).unwrap();
        fs::remove_dir(root).unwrap();
    }

    #[test]
    fn partial_last_page_wraps_and_returns_to_the_page_of_the_open_effect() {
        let mut view = Browser::new(6, None);
        view.step(-1);
        assert_eq!(view.visible(), &[4, 5]);
        view.open(1);
        assert_eq!(view.visible(), &[5]);
        view.step(1);
        assert_eq!(view.visible(), &[0]);
        view.step(-1);
        view.detail = false;
        assert_eq!(view.visible(), &[4, 5]);
        view.open(3);
        assert!(!view.detail);
    }

    #[test]
    fn filter_recovers_from_no_results_and_preserves_direct_selection_on_reload() {
        let effects = fire_scenes();
        let i = effects.iter().position(|e| e.id == "campfire").unwrap();
        let mut view = Browser::new(effects.len(), Some(i));
        assert_eq!(view.visible(), &[i]);
        view.filter(&effects, "FIRE", Some("campfire"));
        assert_eq!(view.visible(), &[i]);
        view.filter(&effects, "none-such", Some("campfire"));
        view.step(1);
        assert!(view.visible().is_empty());
        assert!(!view.detail);
        view.filter(&effects, "", None);
        assert_eq!(view.visible().len(), 4);
    }

    #[test]
    fn search_combines_scale_and_description_but_favors_an_exact_title() {
        let mut effects = fire_scenes();
        effects[0].meta.as_mut().unwrap().description = "A campfire in brass".to_owned();
        let mut view = Browser::new(effects.len(), None);
        view.filter(&effects, "Campfire", None);
        assert_eq!(view.visible(), &[2, 0]);
        view.filter(&effects, "brass   #xs   CANDLE", None);
        assert_eq!(view.visible(), &[0]);
        view.filter(&effects, "#s", None);
        assert_eq!(view.visible(), &[1]);
        view.filter(&effects, "  ", None);
        assert_eq!(view.visible(), &[0, 1, 2, 3]);
    }
}
