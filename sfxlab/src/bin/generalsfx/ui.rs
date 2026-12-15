use crate::{
    Args,
    data::{self, Effect, curve as curve_at},
    engine::{Controls, Engine},
};
use anyhow::{Context, Result};
use eframe::{
    egui::{self, Align2, Color32 as C, FontId, Key, Pos2, Rect, Sense, Stroke, Ui, pos2, vec2},
    egui_wgpu::RenderState,
    wgpu,
};
use skillbook::camera::{Camera, Focus};
use std::sync::mpsc;

const BG: C = C::from_rgb(15, 19, 25);
const BAR: C = C::from_rgb(21, 27, 35);
const RULE: C = C::from_rgb(44, 54, 66);
const TEXT: C = C::from_rgb(229, 236, 244);
const DIM: C = C::from_rgb(150, 165, 182);
const ACCENT: C = C::from_rgb(114, 231, 216);

const LIBRARY: [(&str, &str, [u8; 3]); 16] = [
    ("wetness", "Wetness", [86, 168, 248]),
    ("freezing", "Freezing", [116, 223, 255]),
    ("evaporation", "Evaporation", [194, 210, 224]),
    ("electrify", "Electrify", [155, 148, 255]),
    ("burn", "Burn", [255, 139, 65]),
    ("char", "Char", [225, 101, 70]),
    ("heat", "Heat", [255, 196, 97]),
    ("melt", "Melt", [255, 135, 84]),
    ("petrify", "Petrify", [163, 177, 182]),
    ("fracture", "Fracture", [239, 199, 139]),
    ("crystal", "Crystal growth", [198, 142, 255]),
    ("sand", "Sand", [226, 188, 114]),
    ("corrosion", "Corrosion", [99, 203, 174]),
    ("overgrowth", "Overgrowth", [153, 218, 89]),
    ("dissolve", "Dissolve", [241, 139, 206]),
    ("restore", "Restore", [255, 219, 133]),
];

fn label(ui: &Ui, p: Pos2, anchor: Align2, s: impl ToString, size: f32, color: C) {
    ui.painter()
        .text(p, anchor, s, FontId::proportional(size), color);
}
fn mono(ui: &Ui, p: Pos2, anchor: Align2, s: impl ToString, size: f32, color: C) {
    ui.painter()
        .text(p, anchor, s, FontId::monospace(size), color);
}
fn line(ui: &Ui, a: Pos2, b: Pos2, color: C) {
    ui.painter().line_segment([a, b], Stroke::new(1., color));
}
fn button(ui: &Ui, rect: Rect, id: &str, name: &str, on: bool) -> bool {
    let response = ui
        .interact(rect, ui.id().with(id), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand);
    let bg = if on {
        C::from_rgb(36, 69, 72)
    } else if response.hovered() {
        RULE
    } else {
        C::from_rgb(30, 38, 48)
    };
    ui.painter().rect_filled(rect, 5, bg);
    label(
        ui,
        rect.center(),
        Align2::CENTER_CENTER,
        name,
        13.,
        if on { ACCENT } else { TEXT },
    );
    response.clicked()
}
fn box_at(x: f32, y: f32, w: f32, h: f32) -> Rect {
    Rect::from_min_size(pos2(x, y), vec2(w, h))
}
fn wheel(ui: &Ui) -> f32 {
    ui.input(|i| {
        i.raw
            .events
            .iter()
            .filter_map(|e| match e {
                egui::Event::MouseWheel { delta, .. } => Some(delta.y),
                _ => None,
            })
            .sum()
    })
}
fn title_color(id: &str) -> (&str, C) {
    let Some(&(_, name, [r, g, b])) = LIBRARY.iter().find(|(s, _, _)| *s == id) else {
        return (id, ACCENT);
    };
    (name, C::from_rgb(r, g, b))
}
fn icon(ui: &Ui, center: Pos2, id: &str, c: C) {
    let stroke = Stroke::new(1.45, c);
    let p = ui.painter();
    let at = |x: f32, y: f32| center + vec2(x, y);
    let path = |points: &[(f32, f32)]| {
        p.add(egui::Shape::line(
            points.iter().map(|&(x, y)| at(x, y)).collect(),
            stroke,
        ));
    };
    match id {
        "freezing" | "restore" | "heat" => {
            for i in 0..6 {
                let a = std::f32::consts::TAU * i as f32 / 6.;
                let d = vec2(a.sin(), a.cos());
                let start = if id == "heat" { 4. } else { 0. };
                p.line_segment([center + d * start, center + d * 8.5], stroke);
                if id == "freezing" {
                    for sign in [-1., 1.] {
                        p.line_segment(
                            [center + d * 4., center + d * 6. + d.rot90() * (sign * 2.3)],
                            stroke,
                        );
                    }
                }
            }
            if id == "heat" {
                p.circle_filled(center, 2.5, c);
            }
            if id == "restore" {
                p.circle_stroke(center, 5., stroke);
            }
        }
        "electrify" => path(&[
            (2., -9.),
            (-6., 1.),
            (0., 1.),
            (-2., 9.),
            (7., -2.),
            (1., -2.),
            (2., -9.),
        ]),
        "evaporation" | "melt" => {
            for x in [-5., 0., 5.] {
                path(&[(x, -7.), (x - 1., -4.), (x + 1., 1.), (x, 4.)]);
                if id == "melt" {
                    p.circle_filled(at(x, 7.), 1.4, c);
                }
            }
        }
        "wetness" | "burn" | "char" => {
            path(&[
                (0., -9.),
                (-5., -1.),
                (-6., 3.),
                (-4., 6.),
                (0., 8.),
                (4., 6.),
                (6., 3.),
                (5., -1.),
                (0., -9.),
            ]);
            if id == "burn" {
                path(&[(-3., 5.), (0., -1.), (3., 5.)]);
            }
            if id == "char" {
                path(&[(-4., 5.), (2., -1.), (-2., 0.), (1., -4.)]);
            }
            if id == "wetness" {
                path(&[(-3., 2.), (-2., 4.), (0., 5.)]);
            }
        }
        "crystal" | "petrify" | "fracture" => {
            path(&[
                (0., -8.),
                (7., -4.),
                (7., 4.),
                (0., 8.),
                (-7., 4.),
                (-7., -4.),
                (0., -8.),
            ]);
            if id == "fracture" {
                path(&[(1., -7.), (-2., 0.), (2., 0.), (-1., 7.)]);
            } else {
                path(&[(-7., -4.), (0., 0.), (7., -4.)]);
                path(&[(0., 0.), (0., 8.)]);
            }
            if id == "crystal" {
                path(&[(0., -8.), (3., -2.), (0., 8.), (-3., -2.), (0., -8.)]);
            }
        }
        "overgrowth" => {
            path(&[
                (-5., 5.),
                (-6., 0.),
                (-4., -4.),
                (7., -7.),
                (6., 0.),
                (2., 5.),
                (-5., 5.),
            ]);
            path(&[(-7., 8.), (3., -3.)]);
        }
        _ => {
            for (x, y, r) in [
                (-5., 4., 2.7),
                (2., 3., 2.),
                (-2., -3., 1.7),
                (5., -6., 1.),
                (6., 0., 1.),
            ] {
                if id == "corrosion" {
                    p.circle_stroke(at(x, y), r, stroke);
                } else {
                    p.circle_filled(at(x, y), r, c);
                }
            }
            if id == "sand" {
                path(&[(-8., 8.), (8., 8.)]);
            }
        }
    }
}

struct Viewer {
    args: Args,
    ids: Vec<String>,
    engine: Engine,
    texture: egui::TextureId,
    controls: Controls,
    camera: Camera,
    play: bool,
    time: f32,
    speed: f32,
    pending: Option<mpsc::Receiver<Result<Engine>>>,
    error: Option<String>,
    scroll: usize,
    library_scroll: usize,
    thumbnails: [egui::TextureHandle; 2],
}
fn thumbs(ctx: &egui::Context, effect: &Effect) -> [egui::TextureHandle; 2] {
    [&effect.surface, &effect.sprite].map(|image| {
        let preview = image::imageops::thumbnail(image, 128, 128);
        let img = egui::ColorImage::from_rgba_unmultiplied([128, 128], preview.as_raw());
        ctx.load_texture("asset", img, egui::TextureOptions::LINEAR)
    })
}
impl Viewer {
    fn new(args: Args, gpu: &RenderState, ctx: &egui::Context) -> Result<Self> {
        let mut ids = data::ids(&args.root)?;
        ids.sort_by_key(|id| {
            LIBRARY
                .iter()
                .position(|(s, _, _)| s == id)
                .unwrap_or(usize::MAX)
        });
        let current = args.id.clone().unwrap_or_else(|| {
            if ids.iter().any(|id| id == "freezing") {
                "freezing".to_owned()
            } else {
                ids.first().cloned().unwrap_or_default()
            }
        });
        let effect = Effect::compose(&args.root, &current, args.overlay.as_deref())?;
        let controls = args.controls(&effect)?;
        let camera = args.camera();
        let time = args.time[0].rem_euclid(4.);
        let play = !args.paused;
        let thumbnails = thumbs(ctx, &effect);
        let engine = Engine::new(&gpu.device, &gpu.queue, [800, 800], effect)?;
        let texture = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &engine.image().create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Ok(Self {
            args,
            ids,
            engine,
            texture,
            controls,
            camera,
            play,
            time,
            speed: 1.,
            pending: None,
            error: None,
            scroll: 0,
            library_scroll: 0,
            thumbnails,
        })
    }
    fn load(&mut self, gpu: &RenderState, id: String, overlay: Option<String>) {
        let root = self.args.root.clone();
        let device = gpu.device.clone();
        let queue = gpu.queue.clone();
        let size = [self.engine.image().width(), self.engine.image().height()];
        let (tx, rx) = mpsc::channel();
        self.pending = Some(rx);
        self.error = None;
        std::thread::spawn(move || {
            let r = Effect::compose(&root, &id, overlay.as_deref())
                .and_then(|effect| Engine::new(&device, &queue, size, effect));
            let _ = tx.send(r);
        });
    }
    fn poll(&mut self, ui: &Ui) -> bool {
        let Some(rx) = &self.pending else {
            return false;
        };
        let result = match rx.try_recv() {
            Ok(r) => r,
            Err(mpsc::TryRecvError::Empty) => {
                ui.ctx().request_repaint();
                return false;
            }
            Err(_) => Err(anyhow::anyhow!("Could not load effect")),
        };
        self.pending = None;
        match result {
            Ok(engine) => {
                let effect = engine.effect();
                self.thumbnails = thumbs(ui.ctx(), effect);
                self.scroll = 0;
                if self.engine.effect().id != effect.id
                    || self.engine.effect().overlay.as_ref().map(|e| &e.id)
                        != effect.overlay.as_ref().map(|e| &e.id)
                {
                    self.controls.material = true;
                    self.controls.intensity = None;
                    self.controls.enabled = vec![true; effect.layers().count()];
                } else {
                    self.controls.enabled.resize(effect.layers().count(), true);
                }
                self.engine = engine;
                true
            }
            Err(e) => {
                self.error = Some(format!("{e:#}"));
                false
            }
        }
    }
    fn library(&mut self, ui: &Ui, rect: Rect, active: usize) -> Option<(usize, bool)> {
        let mut next = None;
        let p = ui.painter();
        let x = rect.left();
        let top = rect.top();
        p.rect_filled(rect, 0, BAR);
        mono(
            ui,
            pos2(x + 19., top + 27.),
            Align2::LEFT_CENTER,
            "COMPONENTS",
            12.,
            DIM,
        );
        mono(
            ui,
            pos2(rect.right() - 19., top + 27.),
            Align2::RIGHT_CENTER,
            self.ids.len(),
            12.,
            DIM,
        );
        let n = self.ids.len().max(1);
        let rows = (((rect.height() - 92.) / 26.).floor() as usize).clamp(1, n);
        self.library_scroll = self.library_scroll.min(n - rows);
        if rows < n && ui.rect_contains_pointer(rect) {
            let delta = wheel(ui);
            if delta != 0. {
                self.library_scroll = self
                    .library_scroll
                    .saturating_add_signed(-delta.signum() as isize)
                    .min(n - rows);
            }
        }
        let stride = ((rect.height() - 92.) / rows as f32).min(44.);
        label(
            ui,
            pos2(x + 18., rect.bottom() - 20.),
            Align2::LEFT_CENTER,
            "Right-click to overlay",
            12.,
            DIM,
        );
        for (j, id) in self
            .ids
            .iter()
            .enumerate()
            .skip(self.library_scroll)
            .take(rows)
        {
            let y = top + 52. + stride * (j - self.library_scroll) as f32;
            let area = box_at(x + 9., y, rect.width() - 18., stride - 2.);
            let r = ui
                .interact(area, ui.id().with(("library", id)), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand);
            let (title, color) = title_color(id);
            let current = j == active;
            let extra = self
                .engine
                .effect()
                .overlay
                .as_ref()
                .is_some_and(|e| e.id == *id);
            if r.hovered() || current {
                p.rect_filled(
                    area,
                    6,
                    if current {
                        color.gamma_multiply(0.14)
                    } else {
                        RULE
                    },
                );
            }
            if current {
                p.rect_filled(
                    box_at(area.left(), area.top() + 5., 3., area.height() - 10.),
                    2,
                    color,
                );
            }
            let cy = area.center().y;
            icon(ui, pos2(x + 30., cy), id, color);
            let text = title.chars().take(18).collect::<String>();
            label(
                ui,
                pos2(x + 52., cy),
                Align2::LEFT_CENTER,
                text,
                14.,
                if current { color } else { TEXT },
            );
            if extra {
                mono(
                    ui,
                    pos2(rect.right() - 19., cy),
                    Align2::RIGHT_CENTER,
                    "+",
                    18.,
                    color,
                );
            } else if rect.width() > 196. {
                mono(
                    ui,
                    pos2(rect.right() - 22., cy),
                    Align2::RIGHT_CENTER,
                    format!("{:02}", j + 1),
                    11.,
                    if current { color } else { DIM },
                );
            }
            if r.clicked() || r.secondary_clicked() {
                next = Some((j, r.secondary_clicked()));
            }
        }
        next
    }

    fn layers(&mut self, ui: &Ui, rect: Rect, accent: C) {
        let effect = self.engine.effect();
        let info = &effect.info;
        let p = ui.painter();
        p.rect_filled(rect, 0, BAR);
        let x = rect.left() + 16.;
        let end = rect.right() - 16.;
        let w = end - x;
        let top = rect.top();
        let layers = effect.layers().count();
        mono(
            ui,
            pos2(x, top + 27.),
            Align2::LEFT_CENTER,
            "LAYERS",
            12.,
            DIM,
        );
        let all = self.controls.enabled.iter().all(|v| *v) && self.controls.material;
        if button(
            ui,
            box_at(end - 70., top + 13., 70., 27.),
            "showall",
            if all { "Hide all" } else { "Show all" },
            false,
        ) {
            self.controls.enabled.fill(!all);
            self.controls.material = !all;
        }
        let bottom = rect.bottom();
        let assets = bottom - 127.;
        let list_top = top + 54.;
        let total = layers + 1;
        let visible = (((assets - 34. - list_top) / 27.).floor() as usize).clamp(1, total);
        let stride = ((assets - 34. - list_top) / visible as f32).min(34.);
        self.scroll = self.scroll.min(total - visible);
        let list = box_at(x, list_top, w, visible as f32 * stride);
        if ui.rect_contains_pointer(list) && visible < total {
            let delta = wheel(ui);
            if delta != 0. {
                self.scroll = self
                    .scroll
                    .saturating_add_signed(-delta.signum() as isize)
                    .min(total - visible);
            }
        }
        for i in self.scroll..self.scroll + visible {
            let (enabled, name, count, kind) = if i == 0 {
                (
                    self.controls.material,
                    "Surface material",
                    String::new(),
                    String::from("Material map & contact light"),
                )
            } else {
                let e = effect.layers().nth(i - 1).unwrap();
                (
                    self.controls.enabled[i - 1],
                    e.name.as_str(),
                    format!("{}", e.count),
                    format!(
                        "{:?}  /  {}  /  {:?}  /  {:.2}–{:.2} s",
                        e.kind, e.anchor, e.blend, e.start, e.end
                    ),
                )
            };
            let y = list_top + (i - self.scroll) as f32 * stride;
            let area = box_at(x - 5., y, w + 10., stride - 1.);
            let row = ui
                .interact(area, ui.id().with(("layer", i)), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand)
                .on_hover_text(format!("{name}\n{kind}\nRight-click to solo"));
            if row.hovered() {
                p.rect_filled(area, 4, RULE);
            }
            let cy = area.center().y;
            let c = if i == 0 {
                accent
            } else if i > info.emitter.len() {
                title_color(&effect.overlay.as_ref().unwrap().id).1
            } else {
                ACCENT
            };
            let mark = box_at(x, cy - 6., 12., 12.);
            if enabled {
                p.rect_filled(mark, 3, c);
                p.add(egui::Shape::line(
                    vec![
                        pos2(x + 2.4, cy),
                        pos2(x + 5., cy + 2.6),
                        pos2(x + 9.8, cy - 2.8),
                    ],
                    Stroke::new(1.55, BG),
                ));
            } else {
                p.rect_stroke(mark, 3, Stroke::new(1., DIM), egui::StrokeKind::Inside);
            }
            let width = w - 59.;
            let font = FontId::proportional(13.5);
            let color = if enabled { TEXT } else { DIM };
            let mut text = name.to_owned();
            while p.layout_no_wrap(text.clone(), font.clone(), color).size().x > width
                && !text.is_empty()
            {
                text.pop();
            }
            if text != name {
                text.pop();
                text.push('…');
            }
            label(
                ui,
                pos2(x + 23., cy),
                Align2::LEFT_CENTER,
                text,
                13.5,
                color,
            );
            mono(ui, pos2(end, cy), Align2::RIGHT_CENTER, count, 11.5, DIM);
            if row.clicked() {
                if i == 0 {
                    self.controls.material = !enabled;
                } else {
                    self.controls.enabled[i - 1] = !enabled;
                }
            }
            if row.secondary_clicked() {
                self.controls.material = i == 0;
                for (j, flag) in self.controls.enabled.iter_mut().enumerate() {
                    *flag = j + 1 == i;
                }
            }
        }
        if visible < total {
            let h = list.height() / total as f32;
            p.rect_filled(
                box_at(
                    end + 9.,
                    list_top + h * self.scroll as f32,
                    3.,
                    h * visible as f32,
                ),
                2,
                DIM,
            );
        }
        label(
            ui,
            pos2(x, assets - 20.),
            Align2::LEFT_CENTER,
            "Right-click a layer to solo",
            12.,
            DIM,
        );
        line(ui, pos2(x, assets), pos2(end, assets), RULE);
        let count = effect.mesh.len();
        mono(
            ui,
            pos2(x, assets + 20.),
            Align2::LEFT_CENTER,
            "SOURCE ASSETS",
            11.5,
            DIM,
        );
        if count > 0 {
            mono(
                ui,
                pos2(end, assets + 20.),
                Align2::RIGHT_CENTER,
                format!("OBJ  {count} tris"),
                11.,
                DIM,
            );
        }
        for (i, thumb) in self.thumbnails.iter().enumerate() {
            let xx = x + i as f32 * (w * 0.5 + 4.);
            let r = box_at(xx, assets + 39., 45., 45.);
            let img = if i == 0 {
                &effect.surface
            } else {
                &effect.sprite
            };
            p.rect_filled(r, 4, BG);
            egui::Image::new((thumb.id(), r.size()))
                .corner_radius(4)
                .paint_at(ui, r);
            let text = if i == 0 {
                info.channels.clone()
            } else {
                format!("{} × {} frames", info.atlas[0], info.atlas[1])
            };
            ui.interact(r, ui.id().with(("texture", i)), Sense::hover())
                .on_hover_text(text);
            if w > 207. {
                label(
                    ui,
                    pos2(xx + 51., assets + 51.),
                    Align2::LEFT_CENTER,
                    if i == 0 { "Surface" } else { "Atlas" },
                    12.,
                    TEXT,
                );
                mono(
                    ui,
                    pos2(xx + 51., assets + 71.),
                    Align2::LEFT_CENTER,
                    format!("{} px", img.width()),
                    10.5,
                    DIM,
                );
            }
            mono(
                ui,
                pos2(xx, assets + 102.),
                Align2::LEFT_CENTER,
                if i == 0 { "surface.png" } else { "sprite.png" },
                11.,
                DIM,
            );
        }
    }

    fn timeline(&mut self, ui: &Ui, rect: Rect, accent: C) {
        let p = ui.painter();
        p.rect_filled(rect, 0, BG);
        let y = rect.top() + 28.;
        let x = rect.left() + 20.;
        let end = rect.right() - 20.;
        let play = box_at(x, y - 15., 34., 30.);
        if button(ui, play, "play", "", true) {
            self.play = !self.play;
        }
        let ctr = play.center();
        if self.play {
            for dx in [-5., 2.] {
                p.rect_filled(box_at(ctr.x + dx, ctr.y - 6., 3., 12.), 1, ACCENT);
            }
        } else {
            p.add(egui::Shape::convex_polygon(
                vec![
                    ctr + vec2(-4., -7.),
                    ctr + vec2(-4., 7.),
                    ctr + vec2(7., 0.),
                ],
                ACCENT,
                Stroke::NONE,
            ));
        }
        let stamp = if rect.width() < 480. {
            format!("{:.2} s", self.time)
        } else {
            format!("{:.2} / 4.00 s", self.time)
        };
        mono(ui, pos2(x + 47., y), Align2::LEFT_CENTER, stamp, 13., TEXT);
        if rect.width() > 520.
            && button(
                ui,
                box_at(x + 168., y - 14., 56., 28.),
                "speed",
                &format!("{}x", self.speed),
                false,
            )
        {
            self.speed = if self.speed >= 2. {
                0.25
            } else {
                self.speed * 2.
            };
        }
        let curve = &self.engine.effect().info.curve;
        let value = self
            .controls
            .intensity
            .unwrap_or_else(|| curve_at(curve, self.time));
        let slider = box_at(end - 172., y - 10., 106., 20.);
        let r = ui
            .interact(slider, ui.id().with("intensity"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::ResizeHorizontal);
        if (r.dragged() || r.clicked())
            && let Some(pos) = r.interact_pointer_pos()
        {
            self.controls.intensity =
                Some(((pos.x - slider.left()) / slider.width()).clamp(0., 1.));
        }
        if r.double_clicked() {
            self.controls.intensity = None;
        }
        let track = if self.controls.intensity.is_some() {
            "Auto"
        } else {
            "Curve"
        };
        if button(
            ui,
            box_at(end - 242., y - 14., 57., 28.),
            "curve",
            track,
            self.controls.intensity.is_none(),
        ) {
            self.controls.intensity = if self.controls.intensity.is_none() {
                Some(value)
            } else {
                None
            };
        }
        if rect.width() > 640. {
            label(
                ui,
                pos2(end - 255., y),
                Align2::RIGHT_CENTER,
                "Intensity",
                13.,
                DIM,
            );
        }
        p.rect_filled(box_at(slider.left(), y - 2., slider.width(), 4.), 2, RULE);
        p.rect_filled(
            box_at(slider.left(), y - 2., slider.width() * value, 4.),
            2,
            accent,
        );
        p.circle_filled(pos2(slider.left() + slider.width() * value, y), 5., accent);
        mono(
            ui,
            pos2(end, y),
            Align2::RIGHT_CENTER,
            format!("{:3.0}%", value * 100.),
            13.,
            TEXT,
        );
        let graph = box_at(x, y + 26., end - x, rect.height() - 81.);
        let track = ui
            .interact(
                graph.expand(4.),
                ui.id().with("scrub"),
                Sense::click_and_drag(),
            )
            .on_hover_cursor(egui::CursorIcon::ResizeHorizontal);
        if (track.dragged() || track.clicked())
            && let Some(pt) = track.interact_pointer_pos()
        {
            self.play = false;
            self.time = (4. * (pt.x - x) / graph.width()).clamp(0., 3.999);
        }
        let point = |t: f32, v: f32| {
            pos2(
                x + t * graph.width() * 0.25,
                graph.bottom() - graph.height() * v,
            )
        };
        for index in 0..=16 {
            let t = index as f32 * 0.25;
            line(
                ui,
                point(t, 0.),
                point(t, if index % 4 == 0 { 1. } else { 0.19 }),
                RULE,
            );
            if index % 4 == 0 {
                let align = if index == 0 {
                    Align2::LEFT_CENTER
                } else if index == 16 {
                    Align2::RIGHT_CENTER
                } else {
                    Align2::CENTER_CENTER
                };
                mono(
                    ui,
                    point(t, 0.) + vec2(0., 14.),
                    align,
                    format!("{t:.0}s"),
                    11.,
                    DIM,
                );
            }
        }
        for pair in curve.windows(2) {
            let [a, b] = pair[0];
            let [c, d] = pair[1];
            p.add(egui::Shape::convex_polygon(
                vec![point(a, 0.), point(a, b), point(c, d), point(c, 0.)],
                accent.gamma_multiply(0.10),
                Stroke::NONE,
            ));
            p.line_segment([point(a, b), point(c, d)], Stroke::new(1.7, accent));
        }
        for &[t, v] in curve {
            p.circle_filled(point(t, v), 2.5, accent);
        }
        line(
            ui,
            point(self.time, 0.) + vec2(0., 4.),
            point(self.time, 1.) - vec2(0., 4.),
            TEXT,
        );
        p.circle_filled(point(self.time, curve_at(curve, self.time)), 4., TEXT);
    }
    fn paint(&mut self, ui: &mut Ui, gpu: &RenderState) {
        let swapped = self.poll(ui);
        let current = self
            .ids
            .iter()
            .position(|id| *id == self.engine.effect().id)
            .unwrap_or(0);
        let r = ui.max_rect();
        let wide = r.width() >= 1080.;
        let left = if wide { 219. } else { 168. };
        let right = if wide { 286. } else { 225. };
        let top = 56.;
        let bottom = if r.height() > 665. { 126. } else { 108. };
        let stage = Rect::from_min_max(r.min + vec2(left, top), r.max - vec2(right, bottom));
        let (_, accent) = title_color(&self.engine.effect().id);
        let mut reload = false;
        let mut target = self.library(
            ui,
            box_at(r.left(), r.top() + top, left, r.height() - top),
            current,
        );
        self.layers(
            ui,
            box_at(r.right() - right, r.top() + top, right, r.height() - top),
            accent,
        );
        let p = ui.painter();
        p.rect_filled(box_at(r.left(), r.top(), r.width(), top), 0, BG);
        let mid = r.top() + top / 2.;
        let logo = pos2(r.left() + 29., mid);
        for n in 0..3 {
            let d = vec2(0., n as f32 * 6. - 6.);
            let a = logo + d;
            p.add(egui::Shape::line(
                vec![a + vec2(-10., -4.), a + vec2(0., 1.), a + vec2(10., -4.)],
                Stroke::new(2.3, ACCENT),
            ));
        }
        label(
            ui,
            pos2(r.left() + 53., mid),
            Align2::LEFT_CENTER,
            "General SFX",
            19.,
            TEXT,
        );
        if wide {
            line(
                ui,
                pos2(stage.left(), mid - 10.),
                pos2(stage.left(), mid + 10.),
                RULE,
            );
            label(
                ui,
                pos2(stage.left() + 18., mid),
                Align2::LEFT_CENTER,
                "Elemental states",
                14.,
                DIM,
            );
        }
        let mut xx = stage.center().x - 72.;
        for (mode, name) in [(Focus::Target, "Target"), (Focus::Duel, "Duel")] {
            if button(
                ui,
                box_at(xx, mid - 15., 70., 30.),
                name,
                name,
                self.camera.focus == mode,
            ) {
                self.camera.focus = mode;
            }
            xx += 73.;
        }
        let end = r.right() - 16.;
        let reset = button(
            ui,
            box_at(end - 211., mid - 15., 98., 30.),
            "reset",
            "Reset view",
            false,
        );
        if button(
            ui,
            box_at(end - 106., mid - 15., 106., 30.),
            "reload",
            "Reload   F5",
            false,
        ) {
            reload = true;
        }
        let key = |k| ui.input(|i| i.key_pressed(k));
        if reset || key(Key::R) {
            self.camera = self.args.camera();
        }
        if key(Key::Space) {
            self.play = !self.play;
        }
        if key(Key::F5) {
            reload = true;
        }
        if key(Key::ArrowRight) {
            target = Some(((current + 1) % self.ids.len(), false));
        }
        if key(Key::ArrowLeft) {
            target = Some(((current + self.ids.len() - 1) % self.ids.len(), false));
        }
        if key(Key::Escape) {
            ui.ctx().send_viewport_cmd(egui::ViewportCommand::Close);
        }
        if key(Key::Num1) {
            self.camera.focus = Focus::Target;
        }
        if key(Key::Num2) {
            self.camera.focus = Focus::Duel;
        }
        let overlay = self.engine.effect().overlay.as_ref().map(|e| e.id.clone());
        if let Some((index, add)) = target {
            let id = self.ids[index].clone();
            if add {
                let extra = (current != index && overlay.as_ref() != Some(&id)).then_some(id);
                self.load(gpu, self.ids[current].clone(), extra);
            } else {
                self.load(gpu, id, None);
            }
        } else if reload {
            self.load(gpu, self.engine.effect().id.clone(), overlay);
        }
        let drag = ui
            .interact(stage, ui.id().with("orbit"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::Grab);
        if drag.dragged() {
            let d = drag.drag_delta();
            self.camera.yaw -= d.x * 0.42;
            self.camera.pitch = (self.camera.pitch + d.y * 0.32).clamp(0., 88.);
        }
        if drag.double_clicked() {
            self.camera = self.args.camera();
        }
        if drag.hovered() {
            let wheel = ui.input(|i| i.smooth_scroll_delta.y);
            self.camera.zoom = (self.camera.zoom * (wheel * 0.0025).exp()).clamp(0.42, 3.8);
        }
        if self.play {
            self.time =
                (self.time + ui.input(|i| i.stable_dt).min(0.08) * self.speed).rem_euclid(4.);
            ui.ctx().request_repaint();
        }
        self.timeline(
            ui,
            box_at(stage.left(), stage.bottom(), stage.width(), bottom),
            accent,
        );
        let scaled = stage.size() * ui.ctx().pixels_per_point();
        let size = [
            scaled.x.round().clamp(64., 4096.) as u32,
            scaled.y.round().clamp(64., 4096.) as u32,
        ];
        if self.engine.resize(&gpu.device, size) || swapped {
            gpu.renderer.write().update_egui_texture_from_wgpu_texture(
                &gpu.device,
                &self.engine.image().create_view(&Default::default()),
                wgpu::FilterMode::Linear,
                self.texture,
            );
        }
        let mut encoder = gpu.device.create_command_encoder(&Default::default());
        self.engine.draw(
            &gpu.device,
            &gpu.queue,
            &mut encoder,
            self.time,
            self.camera,
            &self.controls,
        );
        gpu.queue.submit([encoder.finish()]);
        egui::Image::new((self.texture, stage.size())).paint_at(ui, stage);
        let origin = stage.min + vec2(22., 24.);
        if stage.width() < 570. {
            p.rect_filled(
                box_at(origin.x - 9., origin.y - 13., 173., 61.),
                6,
                C::from_black_alpha(140),
            );
        }
        mono(
            ui,
            origin,
            Align2::LEFT_CENTER,
            format!("STATE   /   {:02}", current + 1),
            11.5,
            accent,
        );
        let info = &self.engine.effect().info;
        let title = p.text(
            origin + vec2(0., 27.),
            Align2::LEFT_CENTER,
            &info.title,
            FontId::proportional(25.),
            TEXT,
        );
        if let Some(extra) = &self.engine.effect().overlay {
            let (name, c) = title_color(&extra.id);
            label(
                ui,
                origin + vec2(0., 56.),
                Align2::LEFT_CENTER,
                format!("+ {name} emitters"),
                14.,
                c,
            );
        }
        ui.interact(title, ui.id().with("description"), Sense::hover())
            .on_hover_text(&info.description);
        if self.pending.is_some() {
            label(
                ui,
                stage.right_top() + vec2(-24., 27.),
                Align2::RIGHT_CENTER,
                "Loading…",
                14.,
                TEXT,
            );
        }
        let hint = if wide {
            "Drag to orbit     /     Scroll to zoom     /     Space to play"
        } else {
            "Drag to orbit   /   Scroll to zoom"
        };
        let mid = stage.center_bottom() - vec2(0., 23.);
        let width = if wide { 342. } else { 211. };
        p.rect_filled(
            Rect::from_center_size(mid, vec2(width, 28.)),
            6,
            C::from_black_alpha(153),
        );
        label(ui, mid, Align2::CENTER_CENTER, hint, 12., TEXT);
        if let Some(error) = &self.error {
            let rect = stage.shrink(14.);
            let err = box_at(rect.left(), rect.bottom() - 83., rect.width(), 83.);
            p.rect_filled(err, 6, C::from_rgb(65, 27, 36));
            let short = error.chars().take(165).collect::<String>();
            let galley = p.layout(short, FontId::monospace(12.), TEXT, err.width() - 22.);
            p.with_clip_rect(err)
                .galley(err.min + vec2(10., 9.), galley, TEXT);
            ui.interact(err, ui.id().with("error"), Sense::hover())
                .on_hover_text(error);
        }
    }
}
impl eframe::App for Viewer {
    fn ui(&mut self, ui: &mut Ui, frame: &mut eframe::Frame) {
        self.paint(ui, frame.wgpu_render_state().expect("wgpu renderer"));
    }
}
pub fn run(mut args: Args) -> Result<()> {
    if let Some(out) = args.ui_preview.take() {
        args.paused = true;
        let size = [args.width.max(820), args.height.max(580)];
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let ctx = egui::Context::default();
        let mut viewer = Viewer::new(args, &gpu, &ctx)?;
        let input = egui::RawInput {
            screen_rect: Some(box_at(0., 0., size[0] as f32, size[1] as f32)),
            ..Default::default()
        };
        let output = ctx.run_ui(input, |ui| viewer.paint(ui, &gpu));
        let file = skillbook::capture::reserve(&out)?.join("workspace.png");
        skillbook::player::screenshot(&gpu, &ctx, output, size, &file)?;
        println!("{}", file.display());
        return Ok(());
    }
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1360., 860.])
            .with_min_inner_size([820., 580.]),
        ..Default::default()
    };
    eframe::run_native(
        "General SFX",
        options,
        Box::new(move |cc| {
            let gpu = cc.wgpu_render_state.as_ref().context("wgpu unavailable")?;
            Ok(Box::new(Viewer::new(args, gpu, &cc.egui_ctx)?))
        }),
    )
    .map_err(|e| anyhow::anyhow!("{e}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;
    use egui::{Event, PointerButton};
    use std::time::{Duration, Instant};

    #[test]
    #[ignore = "requires a GPU, no desktop window"]
    fn solo_overlay_and_failed_reload_keep_the_stage_usable() -> Result<()> {
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let ctx = egui::Context::default();
        let args = Args::try_parse_from(["generalsfx", "freezing", "--paused"])?;
        let mut viewer = Viewer::new(args, &gpu, &ctx)?;
        let frame = |v: &mut Viewer, events: Vec<Event>| {
            let input = egui::RawInput {
                screen_rect: Some(box_at(0., 0., 1360., 860.)),
                events,
                ..Default::default()
            };
            ctx.run_ui(input, |ui| v.paint(ui, &gpu))
                .drop_without_applying_deltas();
        };
        let click = |v: &mut Viewer, pos: Pos2, button: PointerButton| {
            for pressed in [true, false] {
                frame(
                    v,
                    vec![
                        Event::PointerMoved(pos),
                        Event::PointerButton {
                            pos,
                            button,
                            pressed,
                            modifiers: Default::default(),
                        },
                    ],
                );
            }
        };
        let settle = |v: &mut Viewer| {
            let start = Instant::now();
            while v.pending.is_some() {
                frame(v, vec![]);
                std::thread::sleep(Duration::from_millis(5));
                assert!(start.elapsed() < Duration::from_secs(30));
            }
        };
        frame(&mut viewer, vec![]);
        click(&mut viewer, pos2(1170., 160.), PointerButton::Secondary);
        assert!(!viewer.controls.material);
        assert!(viewer.controls.enabled[0]);
        assert_eq!(viewer.controls.enabled.iter().filter(|&&on| on).count(), 1);
        click(&mut viewer, pos2(85., 305.), PointerButton::Secondary);
        settle(&mut viewer);
        assert_eq!(viewer.engine.effect().overlay.as_ref().unwrap().id, "burn");
        assert!(viewer.controls.material);
        assert_eq!(
            viewer.controls.enabled.len(),
            viewer.engine.effect().layers().count()
        );
        viewer.load(&gpu, "missing-test-id".into(), None);
        settle(&mut viewer);
        assert!(viewer.error.is_some());
        assert_eq!(viewer.engine.effect().id, "freezing");
        Ok(())
    }
}
