use crate::catalog::Effect;
use eframe::egui::{
    self, Align2, Color32, FontFamily, FontId, Painter, Pos2, Rect, Sense, Shape, Stroke,
    StrokeKind, Ui, pos2, vec2,
};

pub const BACKGROUND: Color32 = Color32::from_rgb(17, 18, 22);
const INK: Color32 = Color32::from_rgb(244, 244, 246);
const MUTED: Color32 = Color32::from_rgb(158, 161, 173);
const LINE: Color32 = Color32::from_rgb(53, 55, 64);
const ACCENT: Color32 = Color32::from_rgb(255, 132, 65);
const PANEL: Color32 = Color32::from_rgb(30, 31, 38);
const MARGIN: f32 = 26.0;

pub fn style(ctx: &egui::Context) {
    ctx.set_theme(egui::Theme::Dark);
    let mut fonts = egui::FontDefinitions::default();
    let mut display = fonts.families[&FontFamily::Proportional].clone();
    if let Some(windows) = std::env::var_os("WINDIR") {
        let folder = std::path::PathBuf::from(windows).join("Fonts");
        if let Ok(bytes) = std::fs::read(folder.join("segoeuib.ttf")) {
            fonts
                .font_data
                .insert("bold".into(), egui::FontData::from_owned(bytes).into());
            display.insert(0, "bold".into());
        }
        if let Ok(bytes) = std::fs::read(folder.join("malgun.ttf")) {
            fonts
                .font_data
                .insert("korean".into(), egui::FontData::from_owned(bytes).into());
            display.push("korean".into());
            fonts
                .families
                .get_mut(&FontFamily::Proportional)
                .unwrap()
                .push("korean".into());
        }
    }
    fonts
        .families
        .insert(FontFamily::Name("display".into()), display);
    ctx.set_fonts(fonts);
}

fn display(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("display".into()))
}

fn button(ui: &Ui, center: Pos2, width: f32, label: &str) -> bool {
    let rect = Rect::from_center_size(center, vec2(width, 34.0));
    let response = ui
        .interact(rect, ui.id().with(label), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand);
    let fill = if response.hovered() { LINE } else { PANEL };
    ui.painter().rect_filled(rect, 8, fill);
    ui.painter().text(
        center,
        Align2::CENTER_CENTER,
        label,
        FontId::proportional(15.0),
        INK,
    );
    response.clicked()
}

fn brand(p: &Painter, origin: Pos2) {
    for (i, color) in [
        Color32::from_rgb(241, 74, 29),
        ACCENT,
        Color32::from_rgb(255, 195, 100),
    ]
    .into_iter()
    .enumerate()
    {
        let height = [16.0, 29.0, 21.0][i];
        let b = origin + vec2(i as f32 * 9.0, 13.0);
        let tip = b + vec2(10.0, -height);
        p.add(Shape::convex_polygon(
            vec![b, tip, tip + vec2(1.0, 10.0), b + vec2(6.0, 0.0)],
            color,
            Stroke::NONE,
        ));
    }
    p.text(
        origin + vec2(41.0, -1.0),
        Align2::LEFT_CENTER,
        "SFX LAB",
        display(22.0),
        INK,
    );
    p.line_segment(
        [origin + vec2(145.0, -11.0), origin + vec2(145.0, 11.0)],
        (1.0, LINE),
    );
    p.text(
        origin + vec2(166.0, 0.0),
        Align2::LEFT_CENTER,
        "Showcase",
        FontId::proportional(19.0),
        MUTED,
    );
}

#[derive(Default)]
pub struct Header {
    pub editing: bool,
    pub changed: bool,
    pub reload: bool,
    pub back: bool,
}

pub fn header(
    ui: &mut Ui,
    rect: Rect,
    detail: Option<&Effect>,
    query: &mut String,
    matches: usize,
) -> Header {
    let mut result = Header::default();
    let left = rect.left_top() + vec2(MARGIN, 40.0);
    let right = pos2(rect.right() - MARGIN, left.y);
    result.reload = button(ui, right - vec2(52.0, 0.0), 104.0, "Reload   F5");
    if let Some(effect) = detail {
        result.back = button(ui, left + vec2(60.0, 0.0), 120.0, "←   Showcase");
        let clip = Rect::from_min_max(left + vec2(133.0, -25.0), right - vec2(120.0, -25.0));
        let p = ui.painter_at(clip);
        let title = effect.meta.as_ref().map_or(&effect.id, |m| &m.title);
        let label = p.text(
            left + vec2(142.0, -1.0),
            Align2::LEFT_CENTER,
            title,
            display(22.0),
            INK,
        );
        if let Ok(meta) = &effect.meta {
            p.text(
                label.right_center() + vec2(14.0, 2.0),
                Align2::LEFT_CENTER,
                &meta.scale,
                FontId::monospace(14.0),
                ACCENT,
            );
            if clip.right() - label.right() > 470.0 {
                p.text(
                    label.right_center() + vec2(60.0, 2.0),
                    Align2::LEFT_CENTER,
                    &meta.description,
                    FontId::proportional(15.0),
                    MUTED,
                );
            }
        }
    } else {
        brand(ui.painter(), left);
        let search = Rect::from_center_size(right - vec2(232.0, 0.0), vec2(232.0, 34.0));
        if rect.width() >= 840.0 {
            ui.painter().text(
                search.left_center() - vec2(18.0, 0.0),
                Align2::RIGHT_CENTER,
                format!(
                    "{matches} {}",
                    if matches == 1 { "effect" } else { "effects" }
                ),
                FontId::proportional(15.0),
                MUTED,
            );
        }
        let frame = egui::Frame::NONE
            .fill(PANEL)
            .corner_radius(8)
            .inner_margin(egui::Margin::symmetric(12, 7));
        let field = egui::TextEdit::singleline(query)
            .font(FontId::proportional(15.0))
            .hint_text("Search effects or #size")
            .frame(frame);
        let response = ui.place(search, field).on_hover_text(
            "Match names, IDs and descriptions. Combine words with #XS, #S, #M, #L or #XL.\nTry  fire #L",
        );
        if ui.input(|i| i.modifiers.command && i.key_pressed(egui::Key::F)) {
            response.request_focus();
        }
        result.editing = response.has_focus() || response.lost_focus();
        result.changed = response.changed();
    }
    result
}

pub fn tile(rect: Rect, slot: usize, detail: bool, clean: bool) -> Rect {
    if clean {
        return rect;
    }
    let body = Rect::from_min_max(rect.min + vec2(MARGIN, 80.0), rect.max - vec2(MARGIN, 70.0));
    if detail {
        return body;
    }
    let gap = vec2(16.0, 16.0);
    let size = (body.size() - gap) * 0.5;
    let cell = vec2((slot % 2) as f32, (slot / 2) as f32);
    Rect::from_min_size(body.min + (size + gap) * cell, size)
}

pub fn card(ui: &Ui, rect: Rect, effect: &Effect, slot: usize) -> bool {
    let response = ui
        .interact(rect, ui.id().with(&effect.id), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_ui(|ui| {
            ui.monospace(&effect.id);
            if let Ok(meta) = &effect.meta {
                ui.label(&meta.description);
            }
        });
    let active = response.hovered() || response.has_focus();
    let p = ui.painter_at(rect);
    p.rect_stroke(
        rect,
        12,
        if active { (1.5, ACCENT) } else { (1.0, LINE) },
        StrokeKind::Inside,
    );
    let corner = rect.left_top() + vec2(22.0, 24.0);
    p.text(
        corner,
        Align2::LEFT_CENTER,
        format!("{:02}", slot + 1),
        FontId::monospace(14.0),
        ACCENT,
    );
    p.line_segment(
        [corner + vec2(27.0, 0.0), corner + vec2(46.0, 0.0)],
        (1.0, LINE),
    );
    let (title, scale) = effect.meta.as_ref().map_or((effect.id.as_str(), "!"), |m| {
        (m.title.as_str(), m.scale.as_str())
    });
    p.text(
        corner + vec2(56.0, 0.0),
        Align2::LEFT_CENTER,
        scale,
        FontId::monospace(14.0),
        MUTED,
    );
    let arrow = rect.right_bottom() - vec2(36.0, 36.0);
    let color = if active { ACCENT } else { MUTED };
    p.circle_stroke(arrow, 16.0, (1.0, if active { ACCENT } else { LINE }));
    let head = arrow + vec2(5.0, -5.0);
    p.line_segment([arrow + vec2(-5.0, 5.0), head], (1.6, color));
    p.line_segment([head, head - vec2(9.0, 0.0)], (1.6, color));
    p.line_segment([head, head + vec2(0.0, 9.0)], (1.6, color));
    let title_area = Rect::from_min_max(rect.min, rect.max - vec2(60.0, 0.0));
    p.with_clip_rect(title_area).text(
        rect.left_bottom() + vec2(21.0, -34.0),
        Align2::LEFT_CENTER,
        title,
        display(24.0),
        INK,
    );
    response.clicked()
}

#[derive(Default)]
pub struct Footer {
    pub toggle: bool,
    pub restart: bool,
    pub hide: bool,
    pub step: isize,
}

pub fn footer(
    ui: &Ui,
    rect: Rect,
    index: usize,
    count: usize,
    detail: bool,
    paused: bool,
    time: f32,
) -> Footer {
    let mut controls = Footer::default();
    let p = ui.painter();
    let left = rect.left_bottom() + vec2(MARGIN, -35.0);
    let right = rect.right_bottom() - vec2(MARGIN, 35.0);
    let label = if paused {
        "Play   Space"
    } else {
        "Pause   Space"
    };
    controls.toggle = button(ui, left + vec2(65.0, 0.0), 130.0, label);
    controls.restart = button(ui, left + vec2(194.0, 0.0), 105.0, "Restart   R");
    let dot = left + vec2(268.0, 0.0);
    p.circle_filled(dot, 3.5, if paused { MUTED } else { ACCENT });
    p.text(
        dot + vec2(12.0, 0.0),
        Align2::LEFT_CENTER,
        format!("{time:05.1} s"),
        FontId::monospace(14.0),
        MUTED,
    );
    if detail {
        if rect.width() >= 970.0 {
            p.text(
                left + vec2(370.0, 0.0),
                Align2::LEFT_CENTER,
                "Drag to orbit    Wheel to zoom    O  Spin    C  Reset",
                FontId::proportional(14.0),
                MUTED,
            );
        }
        controls.hide = button(ui, right - vec2(227.0, 0.0), 104.0, "Hide UI   H");
    }
    if count > 1 {
        if button(ui, right - vec2(145.0, 0.0), 38.0, "←") {
            controls.step = -1;
        }
        if button(ui, right - vec2(19.0, 0.0), 38.0, "→") {
            controls.step = 1;
        }
        let position = format!("{} / {count}", index + 1);
        p.text(
            right - vec2(82.0, 0.0),
            Align2::CENTER_CENTER,
            position,
            FontId::monospace(14.0),
            INK,
        );
    } else if !detail && count > 0 {
        p.text(
            right,
            Align2::RIGHT_CENTER,
            "Click or press 1 – 4 to open",
            FontId::proportional(15.0),
            MUTED,
        );
    }
    controls
}

pub fn message(ui: &Ui, rect: Rect, text: &str, description: &str) {
    let p = ui.painter_at(rect.shrink(12.0));
    let center = rect.center();
    p.text(
        center - vec2(0.0, 16.0),
        Align2::CENTER_CENTER,
        text,
        display(19.0),
        ACCENT,
    );
    let desc = description
        .lines()
        .filter(|s| !s.trim().is_empty())
        .take(3)
        .collect::<Vec<_>>()
        .join(" ");
    p.text(
        center + vec2(0.0, 16.0),
        Align2::CENTER_CENTER,
        desc,
        FontId::monospace(13.0),
        MUTED,
    );
}
