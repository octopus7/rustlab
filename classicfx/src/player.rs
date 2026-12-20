mod grid;

use crate::{
    effect::{Camera, Effect, Settings},
    render::{Renderer, Scene},
};
use eframe::{
    egui::{self, Align2, Color32, FontId, Key, Rect, Sense, Ui, pos2, vec2},
    egui_wgpu::RenderState,
    wgpu,
};

const PANEL: Color32 = Color32::from_rgb(12, 18, 29);
const TEXT: Color32 = Color32::from_rgb(229, 241, 249);
const MUTED: Color32 = Color32::from_rgb(152, 175, 199);
const ACCENT: Color32 = Color32::from_rgb(110, 226, 233);
const TRACK: Color32 = Color32::from_rgb(43, 60, 80);

// Windows drivers may tear down shared adapter handles when two offscreen
// tests create and destroy separate devices concurrently.
#[cfg(test)]
static GPU_TEST: std::sync::Mutex<()> = std::sync::Mutex::new(());

struct Player {
    renderer: Renderer,
    scenes: Vec<Scene>,
    grid: Option<grid::Grid>,
    selected: usize,
    show_controls: Option<bool>,
    texture: egui::TextureId,
    camera: Camera,
    home: Camera,
    time: f32,
    paused: bool,
}

fn parameters(ui: &mut Ui, rect: Rect, fx: &mut Settings, compact: bool) {
    let mut panel = ui.new_child(
        egui::UiBuilder::new()
            .id_salt(fx.title.as_str())
            .max_rect(rect),
    );
    let p = panel.painter().clone();
    p.rect_filled(rect, 0, Color32::from_rgb(16, 24, 38));
    let area = rect.shrink2(vec2(22., 0.));
    p.text(
        area.left_top() + vec2(0., 26.),
        Align2::LEFT_CENTER,
        "Parameters",
        FontId::proportional(17.),
        TEXT,
    );
    let reset = Rect::from_center_size(area.right_top() + vec2(-26., 26.), vec2(52., 26.));
    if panel
        .place(
            reset,
            egui::Button::new(egui::RichText::new("Reset").color(TEXT)).fill(TRACK),
        )
        .on_hover_text("Restore values from effect.toml")
        .clicked()
    {
        fx.params.clone_from(&fx.defaults);
    }

    let controls = fx.kind.controls();
    let row = ((area.height() - 56.) / controls.len() as f32).min(64.);
    let mut rail = area;
    let font_size = if compact {
        rail.min.x += 117.;
        rail.max.x -= 46.;
        12.
    } else {
        14.
    };
    panel.spacing_mut().slider_width = rail.width();
    panel.visuals_mut().selection.bg_fill = ACCENT;
    panel.visuals_mut().widgets.inactive.bg_fill = TRACK;
    panel.visuals_mut().widgets.inactive.fg_stroke.color = TEXT;
    for (i, c) in controls.iter().enumerate() {
        let top = area.top() + row * i as f32;
        let y = if compact {
            top + 50. + row * 0.5
        } else {
            top + 59.
        };
        let slider_y = if compact { y } else { y + row * 0.47 };
        let value = fx.params.get_mut(c.key).expect("validated control");
        // Integer ticks preserve fractional increments and loop-safe rotation steps.
        let mut tick = ((*value - c.min) / c.step).round() as i32;
        let last = ((c.max - c.min) / c.step).round() as i32;
        let slider = egui::Slider::new(&mut tick, 0..=last)
            .show_value(false)
            .trailing_fill(true);
        let bounds =
            Rect::from_center_size(pos2(rail.center().x, slider_y), vec2(rail.width(), 18.));
        let edit = panel.place(bounds, slider).on_hover_text(format!(
            "{}   ·   {} to {}   ·   Double-click to reset",
            c.key, c.min, c.max
        ));
        if edit.hovered()
            && panel.input(|input| {
                input
                    .pointer
                    .button_double_clicked(egui::PointerButton::Primary)
            })
        {
            *value = fx.defaults[c.key];
            panel.ctx().request_repaint();
        } else if edit.changed() {
            *value = (c.min + c.step * tick as f32).clamp(c.min, c.max);
        }
        let precision = if c.step >= 1. { 0 } else { 2 };
        p.text(
            pos2(area.left(), y),
            Align2::LEFT_CENTER,
            c.label,
            FontId::proportional(font_size),
            TEXT,
        );
        p.text(
            pos2(area.right(), y),
            Align2::RIGHT_CENTER,
            format!("{value:.precision$}"),
            FontId::monospace(font_size),
            ACCENT,
        );
    }
}

impl Player {
    fn new(
        gpu: &RenderState,
        effects: Vec<Effect>,
        selected: usize,
        camera: Camera,
        time: f32,
        paused: bool,
    ) -> Self {
        let renderer = Renderer::new(&gpu.device, &gpu.queue, [32, 32]);
        let scenes: Vec<_> = effects
            .into_iter()
            .map(|effect| renderer.prepare(&gpu.device, &gpu.queue, effect))
            .collect();
        let texture = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &renderer.image().create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Self {
            time: time.rem_euclid(scenes[selected].settings.duration),
            renderer,
            grid: grid::Grid::new(&scenes),
            scenes,
            selected,
            show_controls: None,
            texture,
            camera,
            home: camera,
            paused,
        }
    }

    fn controls_visible(&self) -> bool {
        self.show_controls
            .unwrap_or(self.scenes[self.selected].settings.params.len() > 1)
    }

    fn navigation(&mut self, ui: &mut Ui, rect: Rect) {
        let pressed = |key| ui.input(|i| i.key_pressed(key));
        if pressed(Key::Space) {
            self.paused = !self.paused;
        }
        if pressed(Key::C) {
            self.camera = self.home;
        }
        if pressed(Key::R) {
            self.time = 0.;
        }
        if pressed(Key::H) {
            self.show_controls = Some(!self.controls_visible());
        }
        let count = self.scenes.len();
        let mut select = self.selected;
        if !ui.ctx().egui_wants_keyboard_input() {
            if pressed(Key::ArrowLeft) {
                select = (select + count - 1) % count;
            }
            if pressed(Key::ArrowRight) {
                select = (select + 1) % count;
            }
        }
        let p = ui.painter().clone();
        let y = rect.top() + 28.;
        p.text(
            pos2(rect.left() + 22., y),
            Align2::LEFT_CENTER,
            "ClassicFX",
            FontId::proportional(20.),
            ACCENT,
        );
        let toggle = Rect::from_center_size(pos2(rect.right() - 68., y), vec2(96., 30.));
        let button = egui::Button::new(egui::RichText::new("Controls").color(TEXT)).fill(
            if self.controls_visible() {
                Color32::from_rgb(24, 60, 72)
            } else {
                TRACK
            },
        );
        if ui
            .place(toggle, button)
            .on_hover_text("H   Show or hide parameters")
            .clicked()
        {
            self.show_controls = Some(!self.controls_visible());
        }
        let left = rect.left() + 145.;
        let mut right = toggle.left();
        if let Some(grid) = &mut self.grid {
            for side in 2..=if grid.has_nine() { 3 } else { 2 } {
                let button = Rect::from_center_size(pos2(right - 42., y), vec2(64., 30.));
                if ui
                    .place(
                        button,
                        egui::Button::new(format!("{side} × {side}")).fill(TRACK),
                    )
                    .on_hover_text("Compare effects    G to switch back")
                    .clicked()
                {
                    grid.active = true;
                    grid.side = side;
                    self.time = 0.;
                    ui.ctx().request_repaint();
                }
                right = button.left();
            }
        }
        let width = right - left - 22.;
        if width >= count as f32 * 148. {
            let tab_width = (width / count as f32).min(155.);
            for (i, scene) in self.scenes.iter().enumerate() {
                let tab = Rect::from_center_size(
                    pos2(left + tab_width * (i as f32 + 0.5), y),
                    vec2(tab_width - 4., 36.),
                );
                let response = ui
                    .interact(tab, ui.id().with(("effect", i)), Sense::click())
                    .on_hover_cursor(egui::CursorIcon::PointingHand);
                if response.clicked() {
                    select = i;
                }
                let active = i == select;
                if active || response.hovered() {
                    p.rect_filled(
                        tab,
                        6,
                        if active {
                            Color32::from_rgb(24, 60, 72)
                        } else {
                            TRACK
                        },
                    );
                }
                p.with_clip_rect(tab).text(
                    tab.center(),
                    Align2::CENTER_CENTER,
                    &scene.settings.title,
                    FontId::proportional(15.),
                    if active { ACCENT } else { TEXT },
                );
            }
        } else {
            for (x, text, offset) in [(left, "Prev", count - 1), (left + width - 54., "Next", 1)] {
                let rect = Rect::from_min_size(pos2(x, y - 15.), vec2(54., 30.));
                if ui
                    .place(
                        rect,
                        egui::Button::new(egui::RichText::new(text).color(TEXT)).fill(TRACK),
                    )
                    .clicked()
                {
                    select = (select + offset) % count;
                }
            }
            p.text(
                pos2(left + width * 0.5, y),
                Align2::CENTER_CENTER,
                &self.scenes[select].settings.title,
                FontId::proportional(16.),
                TEXT,
            );
        }
        if self.selected != select {
            self.selected = select;
            self.time = 0.;
            self.camera = self.home;
            ui.ctx().request_repaint();
        }
    }

    fn transport(&mut self, ui: &Ui, rect: Rect) {
        let p = ui.painter();
        let y = rect.bottom() - 28.;
        let button = Rect::from_center_size(pos2(rect.left() + 60., y), vec2(76., 32.));
        let toggle = ui
            .interact(button, ui.id().with("play"), Sense::click())
            .on_hover_cursor(egui::CursorIcon::PointingHand)
            .on_hover_text("Space to play or pause, R to restart");
        if toggle.clicked() {
            self.paused = !self.paused;
        }
        p.rect_filled(button, 6, if toggle.hovered() { TEXT } else { ACCENT });
        p.text(
            button.center(),
            Align2::CENTER_CENTER,
            if self.paused { "Play" } else { "Pause" },
            FontId::proportional(15.),
            PANEL,
        );

        let duration = self.scenes[self.selected].settings.duration;
        let bar = Rect::from_min_max(
            pos2(button.right() + 24., y - 13.),
            pos2(rect.right() - 160., y + 13.),
        );
        let seek = ui
            .interact(bar, ui.id().with("seek"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::PointingHand);
        if (seek.dragged() || seek.clicked())
            && let Some(pos) = seek.interact_pointer_pos()
        {
            self.time = ((pos.x - bar.left()) / bar.width()).clamp(0., 1.) * duration;
            self.paused = true;
        }
        let head = pos2(bar.left() + bar.width() * self.time / duration, y);
        p.line_segment([bar.left_center(), bar.right_center()], (4., TRACK));
        p.line_segment([bar.left_center(), head], (4., ACCENT));
        p.circle_filled(head, if seek.hovered() { 7. } else { 5. }, TEXT);
        p.text(
            pos2(rect.right() - 24., y),
            Align2::RIGHT_CENTER,
            format!("{:.2} / {:.2} s", self.time, duration),
            FontId::monospace(14.),
            TEXT,
        );
    }

    fn paint(&mut self, ui: &mut Ui, gpu: &RenderState) {
        let rect = ui.max_rect();
        ui.painter().rect_filled(rect, 0, PANEL);
        if let Some(grid) = &mut self.grid {
            if ui.input(|i| i.key_pressed(Key::G) || (grid.active && i.key_pressed(Key::Escape))) {
                grid.active = !grid.active;
                self.time = 0.;
            }
            if grid.active {
                if ui.input(|i| i.key_pressed(Key::Space)) {
                    self.paused = !self.paused;
                }
                if !self.paused {
                    self.time += ui.input(|i| i.stable_dt.min(0.1));
                    ui.ctx().request_repaint();
                }
                if ui.input(|i| i.key_pressed(Key::R)) {
                    self.time = 0.;
                }
                if let Some(index) = grid.draw(
                    ui,
                    gpu,
                    &mut self.renderer,
                    &mut self.scenes,
                    self.home,
                    self.time,
                ) {
                    self.selected = index;
                    self.time = self.time.rem_euclid(self.scenes[index].settings.duration);
                    self.camera = self.home;
                    grid.active = false;
                    ui.ctx().request_repaint();
                }
                return;
            }
        }
        if !self.paused {
            let dt = ui.input(|i| i.stable_dt.min(0.1));
            self.time = (self.time + dt).rem_euclid(self.scenes[self.selected].settings.duration);
        }
        self.navigation(ui, rect);
        self.transport(ui, rect);
        let mut area = rect.shrink2(vec2(0., 56.));
        if self.controls_visible() {
            // Use the same panel width across tabs, even on a short screen.
            let compact = self
                .scenes
                .iter()
                .any(|s| area.height() - 56. < 44. * s.settings.kind.controls().len() as f32);
            let width = if compact {
                304.
            } else {
                (rect.width() * 0.23).clamp(232., 304.)
            };
            let mut panel = area;
            area.max.x -= width;
            panel.min.x = area.right();
            let fx = &mut self.scenes[self.selected].settings;
            let previous = fx.params.get("spin").copied().unwrap_or_default();
            parameters(ui, panel, fx, compact);
            fx.anchor_spin(previous, self.time);
        }
        let drag = ui
            .interact(area, ui.id().with("orbit"), Sense::drag())
            .on_hover_cursor(egui::CursorIcon::Grab);
        let delta = drag.drag_delta();
        self.camera.yaw = (self.camera.yaw - delta.x * 0.32).rem_euclid(360.);
        self.camera.pitch = (self.camera.pitch + delta.y * 0.25).clamp(0., 89.);
        if drag.hovered() {
            let scroll = ui.input(|i| i.smooth_scroll_delta.y);
            self.camera.zoom = (self.camera.zoom * (scroll * 0.002).exp()).clamp(0.4, 4.);
        }
        let pixels = area.size() * ui.ctx().pixels_per_point();
        let scale = (2560. / pixels.max_elem()).min(1.);
        let size = [pixels.x, pixels.y].map(|v| (v * scale).round().max(1.) as u32);
        if self.renderer.resize(&gpu.device, size) {
            gpu.renderer.write().update_egui_texture_from_wgpu_texture(
                &gpu.device,
                &self.renderer.image().create_view(&Default::default()),
                wgpu::FilterMode::Linear,
                self.texture,
            );
        }
        let encoder = self.renderer.draw(
            &gpu.device,
            &gpu.queue,
            &self.scenes[self.selected],
            self.camera,
            self.time,
        );
        gpu.queue.submit([encoder.finish()]);
        egui::Image::new((self.texture, area.size())).paint_at(ui, area);
        if self.show_controls != Some(false) {
            ui.painter().text(
                area.left_bottom() + vec2(22., -20.),
                Align2::LEFT_CENTER,
                "Drag to orbit     Scroll to zoom     C  Reset view",
                FontId::proportional(13.),
                MUTED,
            );
        }
        if !self.paused {
            ui.ctx().request_repaint();
        }
    }
}

impl eframe::App for Player {
    fn ui(&mut self, ui: &mut Ui, frame: &mut eframe::Frame) {
        self.paint(ui, frame.wgpu_render_state().expect("wgpu renderer"));
    }
}

pub fn run(effects: Vec<Effect>, selected: usize, args: crate::Args) -> anyhow::Result<()> {
    if let Some(side) = args.grid {
        grid::validate(&effects, side.into())?;
    }
    if let Some(out) = &args.capture {
        return grid::capture(
            out,
            [args.width, args.height],
            effects,
            args.camera,
            &args.time,
            args.demo,
            args.grid.expect("grid capture").into(),
        );
    }
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size(if args.grid.is_some() {
                [1440., 810.]
            } else {
                [1280., 832.]
            })
            .with_min_inner_size([720., 480.]),
        ..Default::default()
    };
    eframe::run_native(
        "ClassicFX",
        options,
        Box::new(move |cc| {
            cc.egui_ctx.set_theme(egui::Theme::Dark);
            grid::fonts(&cc.egui_ctx);
            let gpu = cc.wgpu_render_state.as_ref().expect("wgpu renderer");
            let mut player = Player::new(
                gpu,
                effects,
                selected,
                args.camera,
                args.time[0],
                args.paused,
            );
            if let (Some(grid), Some(side)) = (&mut player.grid, args.grid) {
                grid.active = true;
                grid.side = side.into();
                player.time = args.time[0];
            }
            Ok(Box::new(player))
        }),
    )
    .map_err(|err| anyhow::anyhow!("{err}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;
    use std::path::Path;

    #[test]
    #[ignore = "requires a graphics adapter, no window"]
    fn offscreen_player() -> anyhow::Result<()> {
        let _guard = GPU_TEST.lock().unwrap();
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let args = crate::Args::try_parse_from(["classicfx"])?;
        let effects = crate::effect::discover(&args.root)?
            .iter()
            .map(|id| Effect::load(&args.root.join(id)))
            .collect::<anyhow::Result<_>>()?;
        let mut player = Player::new(&gpu, effects, 0, args.camera, 0., true);
        let ctx = egui::Context::default();
        let dir = skillbook::capture::reserve(Path::new("captures/viewer"))?;
        println!("{}", dir.display());
        let frame = |player: &mut Player, size: [u32; 2], events| {
            let input = egui::RawInput {
                screen_rect: Some(Rect::from_min_size(
                    egui::Pos2::ZERO,
                    vec2(size[0] as f32, size[1] as f32),
                )),
                events,
                ..Default::default()
            };
            ctx.run_ui(input, |ui| player.paint(ui, &gpu))
        };
        for i in 0..player.scenes.len() {
            let size = if i == 1 { [720, 480] } else { [1280, 832] };
            player.selected = i;
            let output = frame(&mut player, size, vec![]);
            skillbook::player::screenshot(&gpu, &ctx, output, size, &dir.join(format!("{i}.png")))?;
            assert_eq!(player.time, 0.);
            assert_eq!(player.renderer.image().height(), size[1] - 112);
        }

        // Exercise the live view, including growing the GPU buffer, while paused.
        let click_at = |player: &mut Player, size, x, y| {
            let pos = pos2(x, y);
            frame(player, size, vec![]).drop_without_applying_deltas();
            for pressed in [true, false] {
                let events = vec![
                    egui::Event::PointerMoved(pos),
                    egui::Event::PointerButton {
                        pos,
                        button: egui::PointerButton::Primary,
                        pressed,
                        modifiers: Default::default(),
                    },
                ];
                frame(player, size, events).drop_without_applying_deltas();
            }
            frame(player, size, vec![]).drop_without_applying_deltas();
        };
        let click = |player: &mut Player, x, y| click_at(player, [1280, 832], x, y);
        let navigate = |player: &mut Player, key| {
            for pressed in [true, false] {
                frame(
                    player,
                    [1280, 832],
                    vec![egui::Event::Key {
                        key,
                        physical_key: None,
                        pressed,
                        repeat: false,
                        modifiers: Default::default(),
                    }],
                )
                .drop_without_applying_deltas();
            }
        };
        player.selected = 0;
        navigate(&mut player, Key::ArrowRight);
        assert_eq!(
            player.scenes[player.selected].settings.kind,
            crate::effects::Kind::ChainLightning
        );
        let index = player.selected;
        let initial = player.scenes[index].settings.param("jumps");
        click(&mut player, 1255., 145.);
        assert_eq!(player.scenes[index].settings.param("jumps"), 6.);
        navigate(&mut player, Key::ArrowRight);
        assert_ne!(player.selected, index);
        navigate(&mut player, Key::ArrowLeft);
        assert_eq!(player.scenes[player.selected].settings.param("jumps"), 6.);
        // The last slider must stay accessible above the playback bar.
        click_at(&mut player, [720, 480], 649., 406.);
        assert_eq!(player.scenes[index].settings.param("sparks"), 40.);
        click(&mut player, 1232., 82.);
        assert_eq!(player.scenes[index].settings.param("jumps"), initial);
        click(&mut player, 1210., 28.);
        assert_eq!(player.renderer.image().width(), 1280);
        Ok(())
    }
}
