use crate::{
    Shot,
    camera::{Camera, Focus},
    render::Renderer,
    timeline::{CUES, DURATION},
};
use eframe::{
    egui::{
        self, Align2, Color32, FontId, Key, Painter, Pos2, Rect, Response, Sense, Shape, Stroke,
        Ui, pos2, vec2,
    },
    egui_wgpu::RenderState,
    wgpu,
};

const PANEL: Color32 = Color32::from_rgb(12, 18, 29);
const TILE: Color32 = Color32::from_rgb(24, 34, 49);
const HOVER: Color32 = Color32::from_rgb(39, 53, 73);
const TEXT: Color32 = Color32::from_rgb(232, 240, 243);
const MUTED: Color32 = Color32::from_rgb(145, 167, 188);
const MINT: Color32 = Color32::from_rgb(114, 231, 222);
const GOLD: Color32 = Color32::from_rgb(248, 195, 115);
const SPEED: [f32; 4] = [0.25, 0.5, 1., 1.5];
const MODES: [(&str, Focus, Key); 5] = [
    ("Stage", Focus::Duel, Key::Num1),
    ("Caster", Focus::Caster, Key::Num2),
    ("Target", Focus::Target, Key::Num3),
    ("Spell", Focus::Spell, Key::Num4),
    ("Track", Focus::Track, Key::Num5),
];

struct Player {
    renderer: Renderer,
    texture: egui::TextureId,
    home: Camera,
    camera: Camera,
    time: f32,
    paused: bool,
    speed: usize,
    orbit: bool,
    clean: bool,
    last_frame: Option<(Camera, f32)>,
}

fn button(ui: &Ui, center: Pos2, width: f32, label: &str, active: bool, hint: &str) -> bool {
    let rect = Rect::from_center_size(center, vec2(width, 32.));
    let response = ui
        .interact(rect, ui.id().with(label), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_text(hint);
    let hover = response.hovered();
    ui.painter().rect_filled(
        rect,
        7,
        if active {
            Color32::from_rgb(25, 66, 72)
        } else if hover {
            HOVER
        } else {
            TILE
        },
    );
    let color = if active {
        MINT
    } else if hover {
        TEXT
    } else {
        Color32::from_rgb(198, 210, 221)
    };
    if label == "Previous" || label == "Next" {
        let direction = if label == "Previous" { -1. } else { 1. };
        let tip = center + vec2(3.7 * direction, 0.);
        let base = center - vec2(5.5 * direction, 0.);
        ui.painter().add(Shape::convex_polygon(
            vec![base + vec2(0., -5.8), base + vec2(0., 5.8), tip],
            color,
            Stroke::NONE,
        ));
        ui.painter().rect_filled(
            Rect::from_center_size(center + vec2(5.9 * direction, 0.), vec2(1.7, 11.6)),
            1,
            color,
        );
    } else {
        ui.painter().text(
            center,
            Align2::CENTER_CENTER,
            label,
            FontId::proportional(14.),
            color,
        );
    }
    response.clicked()
}

fn play_icon(p: &Painter, center: Pos2, paused: bool, hover: bool) {
    p.circle_filled(center, 19., if hover { TEXT } else { MINT });
    if paused {
        p.add(Shape::convex_polygon(
            vec![
                center + vec2(-4.8, -7.4),
                center + vec2(7.1, 0.),
                center + vec2(-4.8, 7.4),
            ],
            PANEL,
            Stroke::NONE,
        ));
    } else {
        for s in [-1., 1.] {
            p.rect_filled(
                Rect::from_center_size(center + vec2(s * 3.5, 0.), vec2(3.7, 13.)),
                1,
                PANEL,
            );
        }
    }
}

impl Player {
    fn new(gpu: &RenderState, shot: Shot, paused: bool) -> anyhow::Result<Self> {
        let renderer = Renderer::new(&gpu.device, &gpu.queue, [32, 32])?;
        let texture = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &renderer.image().create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Ok(Self {
            renderer,
            texture,
            home: shot.camera,
            camera: shot.camera,
            time: shot.time.rem_euclid(DURATION),
            paused,
            speed: 2,
            orbit: false,
            clean: false,
            last_frame: None,
        })
    }

    fn step(&mut self, frames: f32) {
        self.paused = true;
        self.time = (self.time + frames / 30.).rem_euclid(DURATION);
    }
    fn reset(&mut self) {
        self.camera = self.home;
        self.orbit = false;
    }
    fn select_focus(&mut self, mode: Focus) {
        self.camera.focus = mode;
        self.camera.zoom = 1.;
    }

    fn keys(&mut self, ui: &Ui) {
        let pressed = |key| ui.input(|i| i.key_pressed(key));
        if pressed(Key::Space) {
            self.paused = !self.paused;
        }
        if pressed(Key::ArrowLeft) {
            self.step(-1.);
        }
        if pressed(Key::ArrowRight) {
            self.step(1.);
        }
        if pressed(Key::R) {
            self.time = 0.;
        }
        if pressed(Key::H) {
            self.clean = !self.clean;
        }
        if pressed(Key::O) {
            self.orbit = !self.orbit;
        }
        if pressed(Key::C) {
            self.reset();
        }
        if pressed(Key::S) {
            self.speed = (self.speed + 1) % SPEED.len();
        }
        for (_, mode, key) in MODES {
            if pressed(key) {
                self.select_focus(mode);
            }
        }
        if pressed(Key::F) || pressed(Key::Escape) {
            let fullscreen = ui.input(|i| i.viewport().fullscreen.unwrap_or(false));
            let next = !fullscreen && pressed(Key::F);
            ui.ctx()
                .send_viewport_cmd(egui::ViewportCommand::Fullscreen(next));
            if pressed(Key::Escape) {
                self.clean = false;
            }
        }
    }

    fn timeline(&mut self, ui: &Ui, bar: Rect) {
        let p = ui.painter();
        let x = |t: f32| bar.left() + bar.width() * (t / DURATION);
        let y = bar.top() + 15.;
        let region = Rect::from_min_max(pos2(bar.left(), bar.top()), pos2(bar.right(), y + 14.));
        let scrub = ui
            .interact(region, ui.id().with("Timeline"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::PointingHand);
        if (scrub.dragged() || scrub.clicked())
            && let Some(cursor) = scrub.interact_pointer_pos()
        {
            self.time =
                ((cursor.x - bar.left()) / bar.width() * DURATION).clamp(0., DURATION - 0.001);
            self.paused = true;
        }
        let playhead = x(self.time);
        for (i, (title, start)) in CUES.iter().copied().enumerate() {
            let end = CUES.get(i + 1).map_or(DURATION, |c| c.1);
            let color = if i < 3 { MINT } else { GOLD };
            let active = start <= self.time && self.time < end;
            let left = x(start) + 1.5;
            let right = x(end) - 1.5;
            let chapter = Rect::from_min_max(pos2(left, y + 13.), pos2(right, y + 36.));
            let cue = ui
                .interact(chapter, ui.id().with(title), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand);
            if cue.clicked() {
                self.time = start;
            }
            p.line_segment(
                [pos2(left, y), pos2(right, y)],
                (3., if cue.hovered() { MUTED } else { HOVER }),
            );
            if playhead > left {
                p.line_segment([pos2(left, y), pos2(playhead.min(right), y)], (3., color));
            }
            p.text(
                chapter.center(),
                Align2::CENTER_CENTER,
                title,
                FontId::proportional(13.),
                if active {
                    color
                } else if cue.hovered() {
                    TEXT
                } else {
                    MUTED
                },
            );
        }
        p.circle_filled(pos2(playhead, y), 6.8, PANEL);
        p.circle_filled(pos2(playhead, y), 4.8, TEXT);
        if let Some(cursor) = scrub.hover_pos() {
            p.circle_filled(pos2(cursor.x, y), 3.3, MUTED);
        }
    }

    fn transport(&mut self, ui: &Ui, bar: Rect) {
        let p = ui.painter();
        let y = bar.top() + 83.;
        let left = |x: f32| pos2(bar.left() + x, y);
        let right = |x: f32| pos2(bar.right() - x, y);
        let play = ui
            .interact(
                Rect::from_center_size(left(20.), vec2(42., 42.)),
                ui.id().with("Play"),
                Sense::click(),
            )
            .on_hover_cursor(egui::CursorIcon::PointingHand)
            .on_hover_text("Space    Play or pause");
        if play.clicked() {
            self.paused = !self.paused;
        }
        play_icon(p, left(20.), self.paused, play.hovered());
        p.text(
            left(57.),
            Align2::LEFT_CENTER,
            format!("{:05.2}", self.time),
            FontId::monospace(16.),
            TEXT,
        );
        p.text(
            left(111.),
            Align2::LEFT_CENTER,
            "/ 08.00",
            FontId::monospace(14.),
            MUTED,
        );
        if button(
            ui,
            left(211.),
            58.,
            &format!("{}×", SPEED[self.speed]),
            false,
            "S    Playback speed",
        ) {
            self.speed = (self.speed + 1) % SPEED.len();
        }
        if button(
            ui,
            left(286.),
            72.,
            "Restart",
            false,
            "R    Return to the first frame",
        ) {
            self.time = 0.;
        }
        if bar.width() >= 952. {
            if button(
                ui,
                left(352.),
                40.,
                "Previous",
                false,
                "Step back one frame at 30 fps",
            ) {
                self.step(-1.);
            }
            if button(
                ui,
                left(398.),
                40.,
                "Next",
                false,
                "Step forward one frame at 30 fps",
            ) {
                self.step(1.);
            }
        }
        if bar.width() >= 1134. {
            p.text(
                pos2((left(418.).x + right(502.).x) * 0.5, y),
                Align2::CENTER_CENTER,
                "Drag to orbit    Scroll to zoom",
                FontId::proportional(13.),
                MUTED,
            );
        }
        for (i, (label, mode, _)) in MODES.iter().enumerate() {
            let hint = if *mode == Focus::Track {
                "5    Follow the cast and impact in one continuous take".to_owned()
            } else {
                format!("{}    Focus on {}", i + 1, label.to_ascii_lowercase())
            };
            if button(
                ui,
                right(469. - i as f32 * 58.),
                55.,
                label,
                self.camera.focus == *mode,
                &hint,
            ) {
                self.select_focus(*mode);
            }
        }
        if button(
            ui,
            right(165.),
            62.,
            "Orbit",
            self.orbit,
            "O    Toggle automatic orbit",
        ) {
            self.orbit = !self.orbit;
        }
        if button(
            ui,
            right(98.),
            62.,
            "Reset",
            false,
            "C    Restore the starting view",
        ) {
            self.reset();
        }
        if button(
            ui,
            right(31.),
            62.,
            "Hide",
            false,
            "H or right click    Show or hide controls    F    Fullscreen",
        ) {
            self.clean = true;
        }
    }

    fn camera_input(&mut self, ui: &Ui, drag: Response) {
        if drag.clicked() {
            self.paused = !self.paused;
        }
        if drag.dragged() {
            self.orbit = false;
            ui.ctx().set_cursor_icon(egui::CursorIcon::Grabbing);
        }
        let delta = drag.drag_delta();
        self.camera.yaw = (self.camera.yaw - delta.x * 0.31).rem_euclid(360.);
        self.camera.pitch = (self.camera.pitch + delta.y * 0.24).clamp(0., 89.);
        if drag.hovered() {
            let amount = ui.input(|i| i.smooth_scroll_delta.y) * 0.0021;
            self.camera.zoom = (self.camera.zoom * amount.exp()).clamp(0.4, 4.);
        }
    }

    fn paint(&mut self, ui: &mut Ui, gpu: &RenderState) {
        self.keys(ui);
        let rect = ui.max_rect();
        let bottom = if self.clean { 0. } else { 117. };
        let area = Rect::from_min_max(
            rect.min,
            pos2(rect.right(), (rect.bottom() - bottom).max(rect.top() + 1.)),
        );
        ui.painter().rect_filled(rect, 0, PANEL);
        let dt = ui.input(|i| i.stable_dt.min(0.1));
        if !self.paused {
            self.time = (self.time + dt * SPEED[self.speed]).rem_euclid(DURATION);
        }
        if self.orbit {
            self.camera.yaw += dt * 16.2;
        }
        let drag = ui
            .interact(area, ui.id().with("Camera"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::Grab);
        let toggle_controls = drag.secondary_clicked();
        self.camera_input(ui, drag);
        if !self.clean {
            let bar =
                Rect::from_min_max(area.left_bottom() + vec2(25., 0.), rect.max - vec2(25., 0.));
            self.timeline(ui, bar);
            self.transport(ui, bar);
        }
        let dimensions = area.size() * ui.ctx().pixels_per_point();
        let scale = (2560. / dimensions.max_elem()).min(1.);
        let size = [
            (dimensions.x * scale).round().max(1.) as u32,
            (dimensions.y * scale).round().max(1.) as u32,
        ];
        let changed = self.renderer.resize(&gpu.device, size);
        if changed {
            gpu.renderer.write().update_egui_texture_from_wgpu_texture(
                &gpu.device,
                &self.renderer.image().create_view(&Default::default()),
                wgpu::FilterMode::Linear,
                self.texture,
            );
        }
        let key = (self.camera, self.time);
        if changed || self.last_frame != Some(key) {
            let mut encoder = gpu.device.create_command_encoder(&Default::default());
            self.renderer.draw(
                &gpu.device,
                &gpu.queue,
                &mut encoder,
                self.time,
                self.camera,
            );
            gpu.queue.submit([encoder.finish()]);
            self.last_frame = Some(key);
        }
        egui::Image::new((self.texture, area.size())).paint_at(ui, area);
        if toggle_controls {
            self.clean = !self.clean;
        }
        if !self.paused || self.orbit || self.clean != (bottom == 0.) {
            ui.ctx().request_repaint();
        }
    }
}

impl eframe::App for Player {
    fn ui(&mut self, ui: &mut Ui, frame: &mut eframe::Frame) {
        self.paint(ui, frame.wgpu_render_state().expect("wgpu renderer"))
    }
}

pub fn run(shot: Shot, paused: bool) -> anyhow::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1344., 873.])
            .with_min_inner_size([882., 540.]),
        ..Default::default()
    };
    eframe::run_native(
        "Spellstage · Astral Swift",
        options,
        Box::new(move |cc| {
            cc.egui_ctx.set_theme(egui::Theme::Dark);
            let gpu = cc.wgpu_render_state.as_ref().expect("wgpu renderer");
            Ok(Box::new(Player::new(gpu, shot, paused)?))
        }),
    )
    .map_err(|e| anyhow::anyhow!("{e}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::capture::{self, Readback};
    use eframe::egui_wgpu::ScreenDescriptor;
    use std::path::Path;

    fn screenshot(
        gpu: &RenderState,
        ctx: &egui::Context,
        output: egui::FullOutput,
        [width, height]: [u32; 2],
        path: &Path,
    ) -> anyhow::Result<()> {
        let screen = ScreenDescriptor {
            size_in_pixels: [width, height],
            pixels_per_point: output.pixels_per_point,
        };
        let jobs = ctx.tessellate(output.shapes, output.pixels_per_point);
        let device = &gpu.device;
        let queue = &gpu.queue;
        let target = device.create_texture(&wgpu::TextureDescriptor {
            label: None,
            size: wgpu::Extent3d {
                width,
                height,
                depth_or_array_layers: 1,
            },
            format: gpu.target_format,
            dimension: wgpu::TextureDimension::D2,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
            mip_level_count: 1,
            sample_count: 1,
            view_formats: &[],
        });
        let mut encoder = device.create_command_encoder(&Default::default());
        let mut painter = gpu.renderer.write();
        let mut delta = output.textures_delta;
        for (id, images) in &delta.set {
            for image in images {
                painter.update_texture(device, queue, *id, image);
            }
        }
        let commands = painter.update_buffers(device, queue, &mut encoder, &jobs, &screen);
        queue.submit(commands);
        {
            let view = target.create_view(&Default::default());
            let mut pass = encoder
                .begin_render_pass(&wgpu::RenderPassDescriptor {
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &view,
                        resolve_target: None,
                        depth_slice: None,
                        ops: wgpu::Operations::default(),
                    })],
                    ..Default::default()
                })
                .forget_lifetime();
            painter.render(&mut pass, &jobs, &screen);
        }
        for id in &delta.free {
            painter.free_texture(id);
        }
        delta.clear();
        let mut readback = Readback::new(device, [width, height]);
        let img = readback.read(device, queue, encoder, &target)?;
        assert!(img.pixels().any(|p| p[0] > 210));
        img.save(path)?;
        Ok(())
    }

    #[test]
    #[ignore = "requires a graphics adapter, no window"]
    fn offscreen_player_controls_and_layout() -> anyhow::Result<()> {
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let camera = Camera {
            yaw: -5.,
            pitch: 11.,
            zoom: 1.,
            focus: Focus::Duel,
            fixed_camera: false,
        };
        let mut player = Player::new(&gpu, Shot { time: 2.98, camera }, true)?;
        let ctx = egui::Context::default();
        ctx.set_theme(egui::Theme::Dark);
        let dir = capture::reserve(Path::new("captures/progression/viewer"))?;
        capture::snapshot(&dir)?;
        let frame = |player: &mut Player, size: [u32; 2], events| {
            let input = egui::RawInput {
                screen_rect: Some(Rect::from_min_size(
                    Pos2::ZERO,
                    vec2(size[0] as f32, size[1] as f32),
                )),
                events,
                ..Default::default()
            };
            ctx.run_ui(input, |ui| player.paint(ui, &gpu))
        };
        for (i, size) in [[1344, 873], [882, 540]].into_iter().enumerate() {
            let output = frame(&mut player, size, vec![]);
            screenshot(
                &gpu,
                &ctx,
                output,
                size,
                &dir.join(format!("{:04}.png", i + 1)),
            )?;
        }
        println!("{}", dir.display());
        let interact =
            |p: &mut Player, events| frame(p, [882, 540], events).drop_without_applying_deltas();
        let key = |p: &mut Player, key| {
            let events = [true, false].map(|pressed| egui::Event::Key {
                key,
                physical_key: None,
                pressed,
                repeat: false,
                modifiers: Default::default(),
            });
            interact(p, events.to_vec());
        };
        let click = |p: &mut Player, pos, button| {
            interact(p, vec![egui::Event::PointerMoved(pos)]);
            for pressed in [true, false] {
                interact(
                    p,
                    vec![egui::Event::PointerButton {
                        pos,
                        button,
                        pressed,
                        modifiers: Default::default(),
                    }],
                );
            }
        };
        key(&mut player, Key::ArrowRight);
        assert!(player.paused && (player.time - 2.98 - 1. / 30.).abs() < 0.0001);
        key(&mut player, Key::Num4);
        assert_eq!(player.camera.focus, Focus::Spell);
        key(&mut player, Key::Num5);
        assert_eq!(player.camera.focus, Focus::Track);
        key(&mut player, Key::H);
        assert!(player.clean);
        let instant = player.time;
        key(&mut player, Key::O);
        assert!(player.orbit && player.time == instant);
        key(&mut player, Key::C);
        assert!(!player.orbit && player.camera.focus == Focus::Duel);
        key(&mut player, Key::R);
        assert_eq!(player.time, 0.);
        key(&mut player, Key::Space);
        assert!(!player.paused && player.time > 0.);
        use egui::PointerButton::{Primary, Secondary};
        click(&mut player, pos2(441., 220.), Secondary);
        assert!(!player.clean);
        click(&mut player, pos2(441., 438.), Primary);
        assert!(player.paused && (player.time - 4.).abs() < 0.001);
        click(&mut player, pos2(619., 506.), Primary);
        assert_eq!(player.camera.focus, Focus::Track);
        click(&mut player, pos2(285., 461.), Primary);
        assert_eq!(player.time, crate::timeline::CAST);
        click(&mut player, pos2(441., 220.), Primary);
        assert!(!player.paused);
        click(&mut player, pos2(825., 506.), Primary);
        assert!(player.clean);
        Ok(())
    }
}
