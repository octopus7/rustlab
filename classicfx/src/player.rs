use crate::{
    effect::{Camera, Effect},
    render::Renderer,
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

struct Player {
    renderer: Renderer,
    texture: egui::TextureId,
    camera: Camera,
    home: Camera,
    time: f32,
    paused: bool,
}

impl Player {
    fn new(gpu: &RenderState, effect: Effect, camera: Camera, time: f32, paused: bool) -> Self {
        let renderer = Renderer::new(&gpu.device, &gpu.queue, [32, 32], effect);
        let texture = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &renderer.image().create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Self {
            time: time.rem_euclid(renderer.settings.duration),
            renderer,
            texture,
            camera,
            home: camera,
            paused,
        }
    }

    fn controls(&mut self, ui: &Ui, rect: Rect) {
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
        let p = ui.painter();
        let title = rect.left_top() + vec2(24., 25.);
        p.text(
            title,
            Align2::LEFT_CENTER,
            "ClassicFX",
            FontId::proportional(20.),
            ACCENT,
        );
        p.text(
            title + vec2(106., 0.),
            Align2::LEFT_CENTER,
            &self.renderer.settings.title,
            FontId::proportional(16.),
            TEXT,
        );
        p.text(
            rect.right_top() + vec2(-24., 25.),
            Align2::RIGHT_CENTER,
            "Drag to orbit     Scroll to zoom     C  Reset view",
            FontId::proportional(14.),
            MUTED,
        );

        let y = rect.bottom() - 31.;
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

        let duration = self.renderer.settings.duration;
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
        p.line_segment(
            [bar.left_center(), bar.right_center()],
            (4., Color32::from_rgb(43, 60, 80)),
        );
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

    fn paint(&mut self, ui: &Ui, gpu: &RenderState) {
        let rect = ui.max_rect();
        ui.painter().rect_filled(rect, 0, PANEL);
        if !self.paused {
            let dt = ui.input(|i| i.stable_dt.min(0.1));
            self.time = (self.time + dt).rem_euclid(self.renderer.settings.duration);
        }
        self.controls(ui, rect);
        let area = Rect::from_min_max(rect.min + vec2(0., 50.), rect.max - vec2(0., 62.));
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
        let encoder = self
            .renderer
            .draw(&gpu.device, &gpu.queue, self.camera, self.time);
        gpu.queue.submit([encoder.finish()]);
        egui::Image::new((self.texture, area.size())).paint_at(ui, area);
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

pub fn run(effect: Effect, camera: Camera, time: f32, paused: bool) -> anyhow::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1280., 832.])
            .with_min_inner_size([720., 480.]),
        ..Default::default()
    };
    eframe::run_native(
        "ClassicFX",
        options,
        Box::new(move |cc| {
            cc.egui_ctx.set_theme(egui::Theme::Dark);
            let gpu = cc.wgpu_render_state.as_ref().expect("wgpu renderer");
            Ok(Box::new(Player::new(gpu, effect, camera, time, paused)))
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
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let args = crate::Args::try_parse_from(["classicfx"])?;
        let fx = Effect::load(&args.root.join("starwell"))?;
        let mut player = Player::new(&gpu, fx, args.camera, 0., true);
        let ctx = egui::Context::default();
        let dir = skillbook::capture::reserve(Path::new("captures/viewer"))?;
        println!("{}", dir.display());
        for (i, size) in [[1280, 832], [720, 480]].into_iter().enumerate() {
            let input = egui::RawInput {
                screen_rect: Some(Rect::from_min_size(
                    egui::Pos2::ZERO,
                    vec2(size[0] as f32, size[1] as f32),
                )),
                ..Default::default()
            };
            let output = ctx.run_ui(input, |ui| player.paint(ui, &gpu));
            skillbook::player::screenshot(&gpu, &ctx, output, size, &dir.join(format!("{i}.png")))?;
            assert_eq!(player.time, 0.);
            assert_eq!(player.renderer.image().height(), size[1] - 112);
        }
        Ok(())
    }
}
