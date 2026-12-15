use crate::{
    Shot,
    book::{Book, LIVE, Skill},
    camera::{Camera, Focus},
    capture::{self, Readback},
    language::{Lang, Language},
    page::*,
    render::Renderer,
};
use anyhow::Result;
use eframe::{
    egui::{self, Align2, Color32 as C, FontId, Key, Pos2, Rect, Sense, Stroke, Ui, pos2, vec2},
    egui_wgpu::{RenderState, ScreenDescriptor},
    wgpu,
};
use std::{
    path::{Path, PathBuf},
    sync::{Arc, mpsc},
};
const SPEED: [f32; 4] = [0.25, 0.5, 1., 1.5];
const MODES: [(Focus, Key); 5] = [
    (Focus::Duel, Key::Num1),
    (Focus::Quarter, Key::Num2),
    (Focus::Caster, Key::Num3),
    (Focus::Target, Key::Num4),
    (Focus::Track, Key::Num5),
];
fn mode_names(l: Lang) -> [&'static str; 5] {
    l.pick(
        ["Stage", "Isometric", "Caster", "Target", "Follow"],
        ["전체", "쿼터뷰", "시전자", "대상", "연출"],
        ["全体", "俯瞰", "術者", "対象", "演出"],
    )
}
type Pending = mpsc::Receiver<Result<Renderer>>;

struct Player {
    locale: Language,
    book: Book,
    renderer: Renderer,
    texture: egui::TextureId,
    icon: egui::TextureId,
    home: Camera,
    camera: Camera,
    time: f32,
    paused: bool,
    repeat: bool,
    speed: usize,
    clean: bool,
    last_frame: Option<(Camera, f32)>,
    pending: Option<Pending>,
    error: Option<String>,
}
fn bind(gpu: &RenderState, t: &wgpu::Texture) -> egui::TextureId {
    gpu.renderer.write().register_native_texture(
        &gpu.device,
        &t.create_view(&Default::default()),
        wgpu::FilterMode::Linear,
    )
}
fn rebind(gpu: &RenderState, t: &wgpu::Texture, id: egui::TextureId) {
    gpu.renderer.write().update_egui_texture_from_wgpu_texture(
        &gpu.device,
        &t.create_view(&Default::default()),
        wgpu::FilterMode::Linear,
        id,
    );
}
fn button(ui: &Ui, r: Rect, name: &str, hint: &str, active: bool, k: f32) -> bool {
    let response = ui
        .interact(r, ui.id().with(hint), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_text(hint);
    let p = ui.painter();
    let hovered = response.hovered();
    p.rect_filled(
        r,
        4,
        if active {
            ACTIVE
        } else if hovered {
            RULE
        } else {
            C::from_rgba_unmultiplied(10, 18, 25, 193)
        },
    );
    if active {
        border(p, r, C::from_rgb(60, 126, 127));
    }
    let ink = if active {
        TEAL
    } else if hovered {
        IVORY
    } else {
        TEXT
    };
    if name == "<" || name == ">" {
        let sign = if name == "<" { -1. } else { 1. };
        for y in [-1., 1.] {
            rule(
                p,
                r.center() + vec2(-2.8 * sign, 5.1 * y) * k,
                r.center() + vec2(2.8 * sign, 0.) * k,
                1.55 * k,
                ink,
            );
        }
    } else {
        label(p, r.center(), Align2::CENTER_CENTER, name, k * 14., ink);
    }
    response.clicked()
}
fn pretty(s: &str, l: Lang) -> &str {
    if s == LIVE {
        l.pick("Current", "현재 작업본", "現在の編集版")
    } else {
        s
    }
}

impl Player {
    fn new(
        gpu: &RenderState,
        book: Book,
        skill: Arc<Skill>,
        shot: Shot,
        paused: bool,
        locale: Language,
    ) -> Result<Self> {
        let time = shot.time.rem_euclid(skill.page.duration);
        let renderer = Renderer::new(&gpu.device, &gpu.queue, [32, 32], skill)?;
        let texture = bind(gpu, renderer.image());
        let icon = bind(gpu, &renderer.icon);
        Ok(Self {
            book,
            locale,
            renderer,
            texture,
            icon,
            home: shot.camera,
            camera: shot.camera,
            time,
            paused,
            repeat: true,
            speed: 2,
            clean: false,
            last_frame: None,
            pending: None,
            error: None,
        })
    }

    // Parse and compile away from the UI thread. A bad revision never replaces the last good frame.
    fn request(&mut self, gpu: &RenderState, ctx: &egui::Context, id: String, revision: String) {
        if self.pending.is_some() {
            return;
        }
        self.error = None;
        let (tx, rx) = mpsc::channel();
        let device = gpu.device.clone();
        let queue = gpu.queue.clone();
        let ctx = ctx.clone();
        let book = self.book.clone();
        self.pending = Some(rx);
        std::thread::spawn(move || {
            let result = book
                .load(&id, &revision)
                .and_then(|skill| Renderer::new(&device, &queue, [32, 32], skill));
            let _ = tx.send(result);
            ctx.request_repaint();
        });
    }
    fn poll(&mut self, gpu: &RenderState) {
        let Some(rx) = &self.pending else { return };
        let result = match rx.try_recv() {
            Ok(r) => r,
            Err(mpsc::TryRecvError::Empty) => return,
            Err(_) => Err(anyhow::anyhow!(self.locale.current.pick(
                "Loading interrupted.",
                "스냅샷을 읽지 못했습니다.",
                "読み込みが中断されました。"
            ))),
        };
        self.pending = None;
        match result {
            Ok(renderer) => {
                if self.renderer.skill.id != renderer.skill.id {
                    self.time = 0.;
                }
                self.time = self.time.min(renderer.skill.page.duration);
                self.renderer = renderer;
                rebind(gpu, self.renderer.image(), self.texture);
                rebind(gpu, &self.renderer.icon, self.icon);
                self.last_frame = None;
            }
            Err(e) => self.error = Some(format!("{e:#}")),
        }
    }
    fn delta_revision(&mut self, gpu: &RenderState, ctx: &egui::Context, delta: isize) {
        let skill = &self.renderer.skill;
        if delta == 0 {
            self.request(gpu, ctx, skill.id.clone(), skill.revision.clone());
            return;
        }
        let list = self.book.revisions(&skill.id);
        if let Some(i) = list.iter().position(|s| *s == skill.revision) {
            let j = (i as isize + delta).rem_euclid(list.len() as isize) as usize;
            self.request(gpu, ctx, skill.id.clone(), list[j].clone());
        }
    }
    fn select(&mut self, focus: Focus) {
        // Leave room for upward effects and the pool in the target preset.
        // Explicit camera settings in batch captures are always used verbatim.
        let zoom = if focus == Focus::Target && self.home.focus != Focus::Target {
            (0.835 * self.home.zoom).max(0.4)
        } else {
            self.home.zoom
        };
        self.camera = Camera {
            focus,
            zoom,
            ..self.home
        };
    }
    fn toggle(&mut self) {
        if self.time >= self.renderer.skill.page.duration {
            self.time = 0.;
        }
        self.paused = !self.paused;
    }
    fn step(&mut self, d: f32) {
        self.paused = true;
        self.time = (self.time + d / 60.).clamp(0., self.renderer.skill.page.duration);
    }
    fn keys(&mut self, ui: &Ui, gpu: &RenderState) {
        let key = |k| ui.input(|i| i.key_pressed(k));
        if key(Key::Space) {
            self.toggle()
        }
        if key(Key::R) {
            self.time = 0.;
            self.paused = false;
        }
        if key(Key::L) {
            self.repeat = !self.repeat;
        }
        if key(Key::ArrowLeft) {
            self.step(-1.);
        }
        if key(Key::ArrowRight) {
            self.step(1.);
        }
        if key(Key::Escape) {
            self.clean = false;
        }
        if key(Key::H) {
            self.clean = !self.clean;
        }
        for (mode, k) in MODES {
            if key(k) {
                self.select(mode);
            }
        }
        if key(Key::OpenBracket) {
            self.delta_revision(gpu, ui.ctx(), -1);
        }
        if key(Key::CloseBracket) {
            self.delta_revision(gpu, ui.ctx(), 1);
        }
        if key(Key::F5) {
            self.delta_revision(gpu, ui.ctx(), 0);
        }
    }
    fn header(&mut self, ui: &mut Ui, gpu: &RenderState, r: Rect, k: f32) {
        let p = ui.painter().clone();
        let l = self.locale.current;
        p.rect_filled(r, 0, BASE);
        rule(&p, r.left_bottom(), r.right_bottom(), 1., BRASS);
        let y = r.center().y;
        let x = r.left();
        book_icon(&p, pos2(x + 42. * k, y), k);
        title(
            &p,
            pos2(x + 74. * k, y),
            Align2::LEFT_CENTER,
            l.subtitle(),
            23. * k,
            IVORY,
        );
        if l == Lang::Ko {
            title(
                &p,
                pos2(x + 154. * k, y + 2. * k),
                Align2::LEFT_CENTER,
                "S K I L L B O O K",
                13. * k,
                GOLD,
            );
        }
        let divider = x + 326. * k;
        rule(
            &p,
            pos2(divider, y - 12. * k),
            pos2(divider, y + 12. * k),
            1.,
            RULE,
        );
        let skill = self.renderer.skill.clone();
        label(
            &p,
            pos2(divider + 26. * k, y),
            Align2::LEFT_CENTER,
            &skill.page.text(l).class,
            15. * k,
            MUTED,
        );
        diamond(&p, pos2(divider + 111. * k, y), 3. * k, 3. * k, GOLD, GOLD);
        let dropdown = |ui: &mut Ui,
                        name: &str,
                        loc: Pos2,
                        w: f32,
                        current: &str,
                        list: &dyn Fn() -> Vec<(String, String)>| {
            let r = Rect::from_min_size(loc - vec2(0., 17. * k), vec2(w, 34.) * k);
            let mut picked = None;
            ui.scope_builder(egui::UiBuilder::new().max_rect(r).id_salt(name), |ui| {
                ui.spacing_mut().interact_size.y = 34. * k;
                ui.style_mut().override_font_id = Some(FontId::proportional(14. * k));
                let v = ui.visuals_mut();
                v.widgets.inactive.weak_bg_fill = PAPER;
                v.widgets.inactive.bg_fill = PAPER;
                v.widgets.inactive.fg_stroke.color = IVORY;
                v.selection.bg_fill = ACTIVE;
                v.selection.stroke.color = TEAL;
                v.window_fill = PAPER;
                egui::ComboBox::from_id_salt(name)
                    .width(w * k)
                    .height(355. * k)
                    .selected_text(current)
                    .show_ui(ui, |ui| {
                        for (id, item) in list() {
                            if ui.selectable_label(current == item, item).clicked() {
                                picked = Some(id);
                            }
                        }
                    });
            });
            picked
        };
        let skills = || {
            self.book
                .ids()
                .into_iter()
                .filter_map(|id| {
                    let rev = self.book.revisions(&id).into_iter().next()?;
                    let item = self.book.load(&id, &rev).ok()?;
                    Some((id, item.page.text(l).title.clone()))
                })
                .collect()
        };
        if let Some(id) = dropdown(
            ui,
            "skills",
            pos2(divider + 126. * k, y),
            174.,
            &skill.page.text(l).title,
            &skills,
        ) && id != skill.id
            && let Some(rev) = self.book.revisions(&id).into_iter().next()
        {
            self.request(gpu, ui.ctx(), id, rev);
        }
        let right = r.right() - 122. * k;
        let at = |dx| pos2(right - dx * k, y);
        label(
            &p,
            at(308.),
            Align2::RIGHT_CENTER,
            if self.pending.is_some() {
                l.pick("Loading", "불러오는 중", "読込中")
            } else {
                l.pick("Snapshot", "스냅샷", "スナップショット")
            },
            14. * k,
            GOLD,
        );
        let list = || {
            self.book
                .revisions(&skill.id)
                .into_iter()
                .map(|s| {
                    let name = pretty(&s, l).into();
                    (s, name)
                })
                .collect()
        };
        if let Some(rev) = dropdown(
            ui,
            "revisions",
            at(257.),
            171.,
            pretty(&skill.revision, l),
            &list,
        ) {
            self.request(gpu, ui.ctx(), skill.id.clone(), rev);
        }
        for (dx, name, tip, delta) in [
            (
                278.,
                "<",
                l.pick(
                    "Previous snapshot  [",
                    "이전 스냅샷  [",
                    "前のスナップショット  [",
                ),
                -1,
            ),
            (
                66.,
                ">",
                l.pick(
                    "Next snapshot  ]",
                    "다음 스냅샷  ]",
                    "次のスナップショット  ]",
                ),
                1,
            ),
            (
                31.,
                "↻",
                l.pick("Reload files  F5", "파일 다시 읽기  F5", "再読み込み  F5"),
                0,
            ),
        ] {
            if button(
                ui,
                Rect::from_center_size(at(dx), vec2(30., 34.) * k),
                name,
                tip,
                false,
                k,
            ) {
                self.delta_revision(gpu, ui.ctx(), delta);
            }
        }
        let lang_rect = Rect::from_center_size(pos2(r.right() - 68. * k, y), vec2(98., 33.) * k);
        let name = l.pick("Language", "언어 선택", "言語設定");
        if button(ui, lang_rect, name, name, false, k) {
            self.locale.open();
            ui.ctx().request_repaint();
        }
        border(&p, lang_rect, BRASS);
    }
    fn controls(&mut self, ui: &Ui, r: Rect, k: f32) {
        let p = ui.painter();
        p.rect_filled(r, 0, BASE);
        rule(p, r.left_top(), r.right_top(), 1., BRASS);
        let skill = self.renderer.skill.clone();
        let l = self.locale.current;
        let duration = skill.page.duration;
        let min = r.left() + 29. * k;
        let max = r.right() - 29. * k;
        let x = |t: f32| min + (max - min) * t / duration;
        let y = r.top() + 54. * k;
        let bar = Rect::from_min_max(pos2(min, y - 39. * k), pos2(max, y + 15. * k));
        let drag = ui
            .interact(bar, ui.id().with("seek"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::PointingHand);
        if (drag.clicked() || drag.dragged())
            && let Some(cursor) = drag.interact_pointer_pos()
        {
            self.time = (duration * (cursor.x - min) / (max - min)).clamp(0., duration);
            self.paused = true;
        }
        let pt = x(self.time);
        let current = skill.page.cues.partition_point(|t| *t <= self.time) - 1;
        for (i, (&start, name)) in skill
            .page
            .cues
            .iter()
            .zip(&skill.page.text(l).phases)
            .enumerate()
        {
            let end = skill.page.cues.get(i + 1).copied().unwrap_or(duration);
            let fill = if i == current { ACTIVE } else { PAPER };
            p.rect_filled(
                Rect::from_min_max(
                    pos2(x(start) + k, y - 40. * k),
                    pos2(x(end) - k, y - 10. * k),
                ),
                3,
                fill,
            );
            if x(end) - x(start) > 34. * k {
                label(
                    p,
                    pos2(x((start + end) * 0.5), y - 25. * k),
                    Align2::CENTER_CENTER,
                    name,
                    k * 13.,
                    if i == current { TEAL } else { MUTED },
                );
            }
            if i != 0 {
                rule(
                    p,
                    pos2(x(start), y - 5. * k),
                    pos2(x(start), y + 5. * k),
                    k,
                    BRASS,
                );
            }
        }
        rule(p, pos2(min, y), pos2(max, y), 3. * k, RULE);
        rule(p, pos2(min, y), pos2(pt, y), 3. * k, GOLD);
        diamond(p, pos2(pt, y), 5.6 * k, 8. * k, GOLD, IVORY);
        let cy = r.bottom() - 37. * k;
        let play = pos2(min + 71. * k, cy);
        let response = ui
            .interact(
                Rect::from_center_size(play, vec2(46., 46.) * k),
                ui.id().with("play"),
                Sense::click(),
            )
            .on_hover_cursor(egui::CursorIcon::PointingHand)
            .on_hover_text(l.pick(
                "Play / Pause  Space",
                "재생 / 일시 정지  Space",
                "再生 / 一時停止  Space",
            ));
        if response.clicked() {
            self.toggle();
        }
        p.circle_stroke(play, 22. * k, Stroke::new(k, BRASS));
        p.circle_filled(
            play,
            18.7 * k,
            if response.hovered() { IVORY } else { GOLD },
        );
        if self.paused {
            p.add(egui::Shape::convex_polygon(
                vec![
                    play + vec2(-4., -7.) * k,
                    play + vec2(8., 0.) * k,
                    play + vec2(-4., 7.) * k,
                ],
                BASE,
                Stroke::NONE,
            ));
        } else {
            for dx in [-3.2, 3.2] {
                p.rect_filled(
                    Rect::from_center_size(play + vec2(dx * k, 0.), vec2(3.6, 13.) * k),
                    1,
                    BASE,
                );
            }
        }
        let by = |x, w| Rect::from_center_size(pos2(x, cy), vec2(w, 32.) * k);
        if button(
            ui,
            by(min + 19. * k, 38.),
            "<",
            l.pick("Previous frame  ←", "1프레임 이전  ←", "前のフレーム  ←"),
            false,
            k,
        ) {
            self.step(-1.)
        }
        if button(
            ui,
            by(min + 123. * k, 38.),
            ">",
            l.pick("Next frame  →", "1프레임 이후  →", "次のフレーム  →"),
            false,
            k,
        ) {
            self.step(1.)
        }
        let clock = pos2(min + 166. * k, cy);
        p.text(
            clock,
            Align2::LEFT_CENTER,
            format!("{:04.2} / {:04.2} s", self.time, duration),
            FontId::monospace(15. * k),
            IVORY,
        );
        if button(
            ui,
            by(min + 369. * k, 89.),
            l.pick("Recast", "다시 시전", "再詠唱"),
            l.pick("Cast from start  R", "처음부터 시전  R", "最初から再生  R"),
            false,
            k,
        ) {
            self.time = 0.;
            self.paused = false;
        }
        if button(
            ui,
            by(min + 452. * k, 69.),
            l.pick("Loop", "반복", "ループ"),
            l.pick("Loop playback  L", "반복 재생  L", "繰り返し  L"),
            self.repeat,
            k,
        ) {
            self.repeat = !self.repeat;
        }
        for (i, name) in ["0.25×", "0.5×", "1×", "1.5×"].iter().enumerate() {
            if button(
                ui,
                by(max - (3. - i as f32) * 61. * k - 29. * k, 58.),
                name,
                &format!("{} {name}", l.pick("Speed", "재생 속도", "再生速度")),
                self.speed == i,
                k,
            ) {
                self.speed = i;
            }
        }
    }
    fn paint(&mut self, ui: &mut Ui, gpu: &RenderState) {
        if self.locale.draft.is_some() {
            self.locale.picker(ui);
            return;
        }
        let l = self.locale.current;
        let loading = self.pending.is_some();
        self.poll(gpu);
        self.keys(ui, gpu);
        let dt = ui.input(|i| i.stable_dt.min(0.06));
        let duration = self.renderer.skill.page.duration;
        if !self.paused && !loading && self.pending.is_none() {
            self.time += dt * SPEED[self.speed];
            if self.time >= duration {
                if self.repeat {
                    self.time = self.time.rem_euclid(duration)
                } else {
                    self.time = duration;
                    self.paused = true;
                }
            }
        }
        let r = ui.max_rect();
        let k = (r.width() / 1240.).min(r.height() / 777.).clamp(0.1, 2.2);
        let area = if self.clean {
            r
        } else {
            Rect::from_min_max(r.min + vec2(326., 113.) * k, r.max - vec2(0., 133.) * k)
        };
        ui.painter().rect_filled(r, 0, BASE);
        let drag = ui
            .interact(area, ui.id().with("orbit"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::Grab);
        let hide = drag.secondary_clicked();
        if drag.double_clicked() {
            self.select(self.camera.focus);
        } else if drag.clicked() {
            self.toggle();
        }
        let d = drag.drag_delta();
        self.camera.yaw = (self.camera.yaw - d.x * 0.31).rem_euclid(360.);
        self.camera.pitch = (self.camera.pitch + d.y * 0.24).clamp(0., 89.);
        if drag.hovered() {
            let scroll = ui.input(|i| i.smooth_scroll_delta.y) * 0.0021;
            self.camera.zoom = (self.camera.zoom * scroll.exp()).clamp(0.4, 4.);
        }
        if !self.clean {
            self.header(
                ui,
                gpu,
                Rect::from_min_max(r.min, pos2(r.right(), area.top() - 48. * k)),
                k,
            );
            details(
                ui.painter(),
                Rect::from_min_max(
                    pos2(r.left(), area.top() - 48. * k),
                    pos2(area.left(), r.bottom()),
                ),
                k,
                self.renderer.skill.page.text(l),
                self.icon,
            );
            self.controls(ui, Rect::from_min_max(area.left_bottom(), r.max), k);
        }
        let dimensions = area.size() * ui.ctx().pixels_per_point();
        let scale = (3200. / dimensions.max_elem()).min(1.);
        let size = [
            (dimensions.x * scale).round().max(1.) as u32,
            (dimensions.y * scale).round().max(1.) as u32,
        ];
        let changed = self.renderer.resize(&gpu.device, size);
        if changed {
            rebind(gpu, self.renderer.image(), self.texture);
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
        if !self.clean {
            let page = &self.renderer.skill.page;
            let phase = page.cues.partition_point(|t| *t <= self.time) - 1;
            let pos = area.right_top() - vec2(18., 24.) * k;
            let origin = area.left_top() + vec2(33., -24.) * k;
            diamond(ui.painter(), origin, 4. * k, 5. * k, TEAL, TEAL);
            label(
                ui.painter(),
                origin + vec2(15. * k, 0.),
                Align2::LEFT_CENTER,
                &page.text(l).phases[phase],
                15. * k,
                IVORY,
            );
            let end = page.cues.get(phase + 1).copied().unwrap_or(page.duration);
            let interval = format!("{:.2} – {:.2} s", page.cues[phase], end);
            label(
                ui.painter(),
                origin + vec2(107. * k, 0.),
                Align2::LEFT_CENTER,
                &interval,
                13. * k,
                MUTED,
            );
            rule(ui.painter(), area.left_top(), area.right_top(), 1., RULE);
            let item = |x, w| Rect::from_center_size(pos - vec2(x * k, 0.), vec2(w, 32.) * k);
            for (idx, (mode, _)) in MODES.into_iter().enumerate() {
                let name = mode_names(l)[idx];
                if button(
                    ui,
                    item(410. - idx as f32 * 80., 77.),
                    name,
                    &format!("{name}  {}", idx + 1),
                    self.camera.focus == mode,
                    k,
                ) {
                    self.select(mode);
                }
            }
            if button(
                ui,
                item(20., 38.),
                "⛶",
                l.pick(
                    "Hide UI  H · Right click",
                    "화면만 보기  H · 우클릭",
                    "UIを隠す  H · 右クリック",
                ),
                false,
                k,
            ) {
                self.clean = true;
            }
        }
        if hide {
            self.clean = !self.clean;
        }
        if let Some(message) = self.error.as_ref() {
            let mut open = true;
            egui::Window::new(l.pick(
                "Unable to load snapshot",
                "스냅샷을 불러오지 못했습니다",
                "スナップショットを読み込めません",
            ))
            .open(&mut open)
            .show(ui.ctx(), |ui| {
                ui.label(l.pick(
                    "Keeping the current version.",
                    "기존 버전을 유지합니다.",
                    "現在のバージョンを維持します。",
                ));
                egui::ScrollArea::vertical()
                    .max_height(320.)
                    .show(ui, |ui| ui.monospace(message));
            });
            if !open {
                self.error = None;
            }
        }
        if !self.paused
            || self.last_frame != Some((self.camera, self.time))
            || self.clean != (area == r)
        {
            ui.ctx().request_repaint();
        }
    }
}
impl eframe::App for Player {
    fn ui(&mut self, ui: &mut Ui, frame: &mut eframe::Frame) {
        self.paint(ui, frame.wgpu_render_state().expect("wgpu renderer"));
    }
}
pub fn run(book: Book, skill: Arc<Skill>, shot: Shot, paused: bool) -> Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1440., 864.])
            .with_min_inner_size([972., 610.]),
        ..Default::default()
    };
    eframe::run_native(
        "Skillbook",
        options,
        Box::new(move |cc| {
            fonts(&cc.egui_ctx);
            let gpu = cc.wgpu_render_state.as_ref().expect("wgpu renderer");
            Ok(Box::new(Player::new(
                gpu,
                book,
                skill,
                shot,
                paused,
                Language::startup(),
            )?))
        }),
    )
    .map_err(|e| anyhow::anyhow!("{e}"))
}
pub fn screenshot(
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

    img.save(path)?;
    Ok(())
}

fn offscreen_gpu() -> Result<RenderState> {
    Ok(pollster::block_on(RenderState::create(
        &Default::default(),
        &wgpu::Instance::default(),
        None,
        Default::default(),
    ))?)
}
fn offline_frame(
    player: &mut Player,
    size: [u32; 2],
    gpu: &RenderState,
    ctx: &egui::Context,
    events: Vec<egui::Event>,
) -> egui::FullOutput {
    let input = egui::RawInput {
        screen_rect: Some(Rect::from_min_size(
            Pos2::ZERO,
            vec2(size[0] as f32, size[1] as f32),
        )),
        events,
        ..Default::default()
    };
    ctx.run_ui(input, |ui| player.paint(ui, gpu))
}
pub fn capture_book(
    out: &Path,
    size: [u32; 2],
    shots: &[Shot],
    book: Book,
    skill: Arc<Skill>,
    save: bool,
    locale: Language,
) -> Result<PathBuf> {
    let gpu = offscreen_gpu()?;
    let ctx = egui::Context::default();
    fonts(&ctx);
    let mut player = Player::new(&gpu, book, skill.clone(), shots[0], true, locale)?;
    let dir = capture::reserve(out)?;
    if save {
        skill.export(&dir.join("code"))?;
    }
    for (i, shot) in shots.iter().enumerate() {
        player.camera = shot.camera;
        player.time = shot.time.rem_euclid(skill.page.duration);
        let output = offline_frame(&mut player, size, &gpu, &ctx, vec![]);
        screenshot(
            &gpu,
            &ctx,
            output,
            size,
            &dir.join(format!("{:04}.png", i + 1)),
        )?;
    }
    println!("Saved {} Skillbook PNGs in {}", shots.len(), dir.display());
    Ok(dir)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{Duration, Instant};

    fn frame_bytes(
        p: &mut Player,
        gpu: &RenderState,
        ctx: &egui::Context,
    ) -> Result<image::RgbaImage> {
        offline_frame(p, [932, 581], gpu, ctx, vec![]).drop_without_applying_deltas();
        let texture = p.renderer.image();
        let mut readback = Readback::new(&gpu.device, [texture.width(), texture.height()]);
        let encoder = gpu.device.create_command_encoder(&Default::default());
        Ok(readback
            .read(&gpu.device, &gpu.queue, encoder, texture)?
            .clone())
    }
    fn finish_load(p: &mut Player, gpu: &RenderState) {
        let start = Instant::now();
        while p.pending.is_some() {
            p.poll(gpu);
            assert!(start.elapsed() < Duration::from_secs(60));
            std::thread::sleep(Duration::from_millis(8));
        }
    }
    #[test]
    #[ignore = "headless GPU required"]
    fn runtime_reload_seeking_and_archive_round_trip() -> Result<()> {
        let gpu = offscreen_gpu()?;
        let ctx = egui::Context::default();
        fonts(&ctx);
        let book = Book::locate(None)?;
        let id = "abyssal-bind";
        let skill = book.load(id, LIVE)?;
        let camera = Camera {
            yaw: 21.,
            pitch: 17.,
            zoom: 1.008,
            focus: Focus::Target,
            fixed_camera: false,
        };
        let time = 1.425;
        let shot = Shot { time, camera };
        let mut p = Player::new(
            &gpu,
            book.clone(),
            skill.clone(),
            shot,
            true,
            Language::offline(Lang::Ja, false),
        )?;
        let original = frame_bytes(&mut p, &gpu, &ctx)?;
        // Open the actual header picker, change the language, and keep the live frame.
        let click = |p: &mut Player, x: f32, y: f32| {
            let pos = pos2(x, y);
            let mut events = vec![egui::Event::PointerMoved(pos)];
            for pressed in [true, false] {
                events.push(egui::Event::PointerButton {
                    pos,
                    button: egui::PointerButton::Primary,
                    pressed,
                    modifiers: egui::Modifiers::NONE,
                });
            }
            offline_frame(p, [932, 581], &gpu, &ctx, events).drop_without_applying_deltas();
        };
        let idle = |p: &mut Player| {
            offline_frame(p, [932, 581], &gpu, &ctx, vec![]).drop_without_applying_deltas()
        };
        click(&mut p, 885., 25.);
        assert_eq!(p.locale.draft, Some(Lang::Ja));
        idle(&mut p);
        click(&mut p, 467., 240.);
        assert_eq!(p.locale.draft, Some(Lang::En));
        click(&mut p, 548., 435.);
        assert_eq!(p.locale.current, Lang::En);
        assert!(frame_bytes(&mut p, &gpu, &ctx)? == original);
        p.time = 0.;
        let initial = frame_bytes(&mut p, &gpu, &ctx)?;
        assert!(initial != original);
        p.time = skill.page.duration;
        assert!(frame_bytes(&mut p, &gpu, &ctx)? == initial);
        p.time = time;
        assert!(frame_bytes(&mut p, &gpu, &ctx)? == original);
        for revision in book.revisions(id).into_iter().skip(1) {
            p.request(&gpu, &ctx, id.into(), revision.clone());
            finish_load(&mut p, &gpu);
            assert!(p.error.is_none(), "{:?}", p.error);
            assert_eq!(p.renderer.skill.revision, revision);
            assert_eq!(
                (p.camera, p.time, p.locale.current, p.paused),
                (camera, time, Lang::En, true)
            );
            let frame = frame_bytes(&mut p, &gpu, &ctx)?;
            if revision == "01-blocking" && !p.renderer.skill.same_source(&skill) {
                assert!(frame != original);
            }
            if p.renderer.skill.same_source(&skill) {
                assert!(frame == original);
            }
            println!("Rendered {revision} at {time}");
        }
        p.request(&gpu, &ctx, id.into(), LIVE.into());
        finish_load(&mut p, &gpu);
        assert_eq!(p.renderer.skill.revision, LIVE);
        assert!(frame_bytes(&mut p, &gpu, &ctx)? == original);
        let tmp = Book(capture::reserve(Path::new("captures/tests"))?);
        let dest = tmp.archive(&skill, "01-broken")?;
        std::fs::write(dest.join("code/geometry.wgsl"), "not valid WGSL")?;
        p.book = tmp;
        p.request(&gpu, &ctx, id.into(), "01-broken".into());
        finish_load(&mut p, &gpu);
        assert!(p.error.is_some());
        assert_eq!(p.renderer.skill.revision, LIVE);
        assert!(frame_bytes(&mut p, &gpu, &ctx)? == original);
        Ok(())
    }
}
