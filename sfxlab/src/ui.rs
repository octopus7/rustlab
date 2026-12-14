use crate::{catalog::Effect, render::SHARED_BYTES};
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

const RED: Color32 = Color32::from_rgb(255, 65, 85);

fn icon_button(ui: &Ui, center: Pos2, id: egui::Id, label: &str, active: bool) -> egui::Response {
    let rect = Rect::from_center_size(center, vec2(34., 34.));
    let response = ui
        .interact(rect, id, Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_text(label);
    let fill = if response.hovered() {
        LINE
    } else if active {
        Color32::from_rgb(62, 27, 36)
    } else {
        PANEL
    };
    ui.painter().rect_filled(rect, 8, fill);
    response
}

fn heart(p: &Painter, center: Pos2, filled: bool, hovered: bool) {
    let color = if filled || hovered { RED } else { INK };
    let points: Vec<_> = (0..48)
        .map(|i| {
            let t = i as f32 * std::f32::consts::TAU / 48.;
            let y = 13. * t.cos() - 5. * (2. * t).cos() - 2. * (3. * t).cos() - (4. * t).cos();
            center + vec2(16. * t.sin().powi(3), -y - 2.) * 0.55
        })
        .collect();
    if filled {
        // Triangle fan keeps the notch between the two lobes.
        let mut mesh = egui::Mesh::default();
        mesh.colored_vertex(center, color);
        for (i, &point) in points.iter().enumerate() {
            mesh.colored_vertex(point, color);
            mesh.add_triangle(0, i as u32 + 1, ((i + 1) % points.len()) as u32 + 1);
        }
        p.add(mesh);
    }
    p.add(Shape::closed_line(points, (1.6, color)));
}

// Round both the tips and the valleys with quadratic arcs.
fn star(p: &Painter, center: Pos2, filled: bool, hovered: bool) {
    let corners: [_; 10] = std::array::from_fn(|i| {
        let angle = i as f32 * std::f32::consts::PI / 5.;
        let radius = if i % 2 == 0 { 13. } else { 6.7 };
        vec2(angle.sin(), -angle.cos()) * radius
    });
    let mut points = Vec::with_capacity(60);
    for (i, &corner) in corners.iter().enumerate() {
        let cut = if i % 2 == 0 { 0.39 } else { 0.20 };
        let a = (corners[(i + 9) % 10] - corner) * cut;
        let b = (corners[(i + 1) % 10] - corner) * cut;
        for step in 0..=5 {
            let t = step as f32 / 5.;
            points.push(center + corner + a * (1. - t).powi(2) + b * t * t);
        }
    }
    let gold = Color32::from_rgb(255, 205, 42);
    if !filled {
        p.add(Shape::closed_line(
            points,
            (1.7, if hovered { gold } else { INK }),
        ));
        return;
    }
    let mut mesh = egui::Mesh::default();
    let light = center - vec2(1.6, 2.5);
    mesh.colored_vertex(light, Color32::from_rgb(255, 249, 145));
    let n = points.len() as u32;
    for (ring, scale) in [0.74, 1.0].into_iter().enumerate() {
        for (i, &pt) in points.iter().enumerate() {
            let shade = ((pt.y - center.y + 0.35 * (pt.x - center.x) + 11.) / 22.).clamp(0., 1.);
            let color = if ring == 0 {
                Color32::from_rgb(255, (247. - 66. * shade) as u8, (92. - 90. * shade) as u8)
            } else {
                Color32::from_rgb((255. - 45. * shade) as u8, (228. - 116. * shade) as u8, 12)
            };
            mesh.colored_vertex(light + (pt - light) * scale, color);
            let a = i as u32 + 1;
            let b = (i as u32 + 1) % n + 1;
            if ring == 0 {
                mesh.add_triangle(0, a, b);
            } else {
                mesh.add_triangle(a, a + n, b + n);
                mesh.add_triangle(a, b + n, b);
            }
        }
    }
    p.add(mesh);
    p.add(Shape::closed_line(points, (0.9, gold)));
    p.line_segment(
        [center + vec2(-2.4, -4.6), center + vec2(-0.6, -7.5)],
        (1.5, Color32::from_rgb(255, 255, 218)),
    );
}

fn brand(p: &Painter, origin: Pos2, compact: bool) {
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
    if compact {
        return;
    }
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

#[derive(Default, Clone, Copy)]
pub struct Filters {
    pub favorites: bool,
    pub recommended: bool,
}

#[derive(Default)]
pub struct Header {
    pub editing: bool,
    pub changed: bool,
    pub reload: bool,
    pub back: bool,
    pub cycle: bool,
    pub recommended: bool,
    pub favorites: bool,
}

pub fn header(
    ui: &mut Ui,
    rect: Rect,
    detail: Option<&Effect>,
    query: &mut String,
    matches: usize,
    side: usize,
    filters: Filters,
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
        brand(ui.painter(), left, rect.width() < 840.);
        let search = Rect::from_center_size(right - vec2(232.0, 0.0), vec2(232.0, 34.0));
        let filter = search.left_center() - vec2(29., 0.);
        let toggle = icon_button(
            ui,
            filter,
            ui.id().with("favorites-only"),
            if filters.favorites {
                "Turn off favorites filter"
            } else {
                "Show favorites only"
            },
            filters.favorites,
        );
        heart(ui.painter(), filter, filters.favorites, toggle.hovered());
        result.favorites = toggle.clicked();
        let picks = filter - vec2(44., 0.);
        let pick = icon_button(
            ui,
            picks,
            ui.id().with("recommended-only"),
            if filters.recommended {
                "Turn off developer picks filter"
            } else {
                "Show developer picks only"
            },
            false,
        );
        star(ui.painter(), picks, filters.recommended, pick.hovered());
        result.recommended = pick.clicked();
        let grid = picks - vec2(44., 0.);
        let next = if side == 4 { 2 } else { side + 1 };
        result.cycle = icon_button(
            ui,
            grid,
            ui.id().with("grid-size"),
            &format!("Switch to {next} × {next}"),
            false,
        )
        .clicked();
        let cell = 20. / side as f32;
        for row in 0..side {
            for col in 0..side {
                let offset = vec2(col as f32 + 0.5, row as f32 + 0.5) * cell - vec2(10., 10.);
                ui.painter().rect_filled(
                    Rect::from_center_size(grid + offset, vec2(cell - 1.6, cell - 1.6)),
                    1,
                    INK,
                );
            }
        }
        if rect.width() >= 960.0 {
            ui.painter().text(
                grid - vec2(34.0, 0.0),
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

pub fn tile(rect: Rect, slot: usize, side: usize, clean: bool) -> Rect {
    if clean {
        return rect;
    }
    let body = Rect::from_min_max(rect.min + vec2(MARGIN, 80.0), rect.max - vec2(MARGIN, 70.0));
    let n = side as f32;
    let gap = vec2(32., 32.) / n;
    let size = (body.size() - gap * (n - 1.)) / n;
    let cell = vec2((slot % side) as f32, (slot / side) as f32);
    Rect::from_min_size(body.min + (size + gap) * cell, size)
}

fn byte_label(bytes: u64) -> String {
    if bytes < 1000 {
        format!("{bytes} B")
    } else {
        format!("{:.2} KB", bytes as f64 / 1000.)
    }
}

#[test]
fn standalone_card_counts_source_files_once() {
    use std::{fs, path::Path};
    let candle = Effect::load(Path::new("effects"), "candle");
    let total: u64 = [
        "effects/candle/effect.wgsl",
        "effects/candle/effect.toml",
        "src/common.wgsl",
        "src/light.wgsl",
        "src/screen.wgsl",
    ]
    .iter()
    .map(|path| fs::metadata(path).unwrap().len())
    .sum();
    assert_eq!(candle.local_bytes().unwrap() + SHARED_BYTES, total);
    assert_eq!(byte_label(0), "0 B");
    assert_eq!(byte_label(999), "999 B");
    assert_eq!(byte_label(16753), "16.75 KB");
}

fn file_icon(p: &Painter, center: Pos2, side: f32) {
    let pt = |x: f32, y: f32| center + vec2(x, y) * side / 14.;
    let stroke = Stroke::new((side / 11.).max(1.), Color32::WHITE);
    p.add(Shape::closed_line(
        vec![
            pt(-5., -6.5),
            pt(1., -6.5),
            pt(5., -2.5),
            pt(5., 6.5),
            pt(-5., 6.5),
        ],
        stroke,
    ));
    p.add(Shape::line(
        vec![pt(1., -6.5), pt(1., -2.5), pt(5., -2.5)],
        stroke,
    ));
    for y in [1., 3.5] {
        p.line_segment([pt(-2.6, y), pt(2.6, y)], stroke);
    }
}

fn asset_row(p: &Painter, rect: Rect, inset: f32, effect: &Effect) {
    let label = effect
        .local_bytes()
        .map_or_else(|| "—".to_owned(), |bytes| byte_label(bytes + SHARED_BYTES));
    let font_size = (rect.width() / 20.).clamp(9., 13.);
    let side = font_size * 1.08;
    let text = p.layout_no_wrap(label, FontId::monospace(font_size), Color32::WHITE);
    let width = side + 4. + text.size().x;
    let start = rect.left_bottom() + vec2(inset, -font_size - 4.);
    let pad = vec2(5., font_size * 0.74);
    p.rect_filled(
        Rect::from_min_max(start - pad, start + vec2(width, 0.) + pad),
        5,
        Color32::from_black_alpha(166),
    );
    file_icon(p, start + vec2(side / 2., 0.), side);
    p.galley(
        start + vec2(side + 4., -text.size().y / 2.),
        text,
        Color32::WHITE,
    );
}

pub fn film_card(ui: &Ui, rect: Rect, effect: &Effect, recommended: bool) {
    let p = ui.painter_at(rect);
    p.rect_stroke(rect, 12, (1., LINE), StrokeKind::Inside);
    let title = effect.meta.as_ref().map_or(&effect.id, |m| &m.title);
    let size = (rect.width() / 21.).clamp(11., 20.);
    let mut job = egui::text::LayoutJob::simple_singleline(title.clone(), display(size), INK);
    job.wrap = egui::text::TextWrapping::truncate_at_width(rect.width() - 26.);
    let label = p.layout_job(job);
    asset_row(&p, rect, 13., effect);
    let pos = rect.left_bottom() + vec2(13., -label.size().y - 30.);
    p.galley_with_override_text_color(pos + vec2(1., 1.), label.clone(), Color32::BLACK);
    p.galley(pos, label, INK);
    if recommended {
        let badge = rect.right_top() + vec2(-22., 22.);
        p.circle_filled(badge, 14., Color32::from_black_alpha(135));
        star(&p, badge, true, false);
    }
}

pub enum CardAction {
    Open,
    Favorite,
}

pub fn card(
    ui: &Ui,
    rect: Rect,
    effect: &Effect,
    slot: usize,
    favorite: bool,
    recommended: bool,
) -> Option<CardAction> {
    let response = ui
        .interact(rect, ui.id().with(&effect.id), Sense::click())
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_ui(|ui| {
            ui.monospace(&effect.id);
            if recommended {
                ui.colored_label(Color32::from_rgb(255, 205, 42), "Developer pick");
            }
            if let Ok(meta) = &effect.meta {
                ui.label(&meta.description);
            }
            ui.separator();
            ui.strong("Standalone source files");
            if let Some(local) = effect.local_bytes() {
                ui.monospace(format!("Total  {} B\n  Effect WGSL + TOML  {local} B\n  Shared WGSL         {SHARED_BYTES} B",local+SHARED_BYTES));
            } else {
                ui.label("Source size unavailable");
            }
            ui.small("1 KB = 1,000 B. Excludes the host renderer and GPU memory.");
            ui.small("The renderer generates one shared 256 KiB noise texture.");

        });
    let active = response.hovered() || response.has_focus();
    let p = ui.painter_at(rect);
    p.rect_stroke(
        rect,
        12,
        if active { (1.5, ACCENT) } else { (1.0, LINE) },
        StrokeKind::Inside,
    );
    let compact = rect.width() < 360. || rect.height() < 170.;
    let inset = if compact { 12. } else { 22. };
    let top = if compact { 22. } else { 28. };
    let center = rect.right_top() + vec2(-top, top);
    let toggle = icon_button(
        ui,
        center,
        ui.id().with(("favorite", &effect.id)),
        if favorite {
            "Remove from favorites"
        } else {
            "Add to favorites"
        },
        false,
    );
    heart(&p, center, favorite, toggle.hovered());
    if recommended {
        let badge = center - vec2(34., 0.);
        p.circle_filled(badge, 14., Color32::from_black_alpha(135));
        star(&p, badge, true, false);
    }
    let corner = rect.left_top() + vec2(inset, top);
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
    let show_arrow = rect.width() >= 235. && rect.height() >= 115.;
    asset_row(&p, rect, inset, effect);
    let bottom = if compact { 24. } else { 34. };
    if show_arrow {
        let arrow = rect.right_bottom() - vec2(bottom, bottom);
        let color = if active { ACCENT } else { MUTED };
        p.circle_stroke(arrow, 16.0, (1.0, if active { ACCENT } else { LINE }));
        let head = arrow + vec2(5.0, -5.0);
        p.line_segment([arrow + vec2(-5.0, 5.0), head], (1.6, color));
        p.line_segment([head, head - vec2(9.0, 0.0)], (1.6, color));
        p.line_segment([head, head + vec2(0.0, 9.0)], (1.6, color));
    }
    let width = rect.width() - inset - if show_arrow { bottom + 24. } else { inset };
    let font = display(if compact {
        (rect.width() / 15.).clamp(13., 17.)
    } else {
        24.
    });
    let mut job = egui::text::LayoutJob::simple_singleline(title.to_owned(), font, INK);
    job.wrap = egui::text::TextWrapping::truncate_at_width(width);
    let galley = p.layout_job(job);
    let title_bottom = (rect.width() / 20.).clamp(9., 13.) * 2. + 5.;
    let pos = rect.left_bottom() + vec2(inset, -title_bottom - galley.size().y);
    p.galley(pos, galley, INK);
    if toggle.clicked() {
        Some(CardAction::Favorite)
    } else if response.clicked() {
        Some(CardAction::Open)
    } else {
        None
    }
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
