use crate::book::Text as Page;
use eframe::egui::{
    self, Align2, Color32 as C, FontFamily, FontId, Painter, Pos2, Rect, Stroke, StrokeKind,
    TextureId, pos2, vec2,
};
use std::f32::consts::TAU;

pub const BASE: C = C::from_rgb(10, 18, 25);
pub const PAPER: C = C::from_rgb(14, 25, 34);
pub const RULE: C = C::from_rgb(51, 65, 71);
pub const GOLD: C = C::from_rgb(222, 189, 127);
pub const BRASS: C = C::from_rgb(124, 103, 70);
pub const IVORY: C = C::from_rgb(246, 236, 210);
pub const MUTED: C = C::from_rgb(148, 165, 177);
pub const TEXT: C = C::from_rgb(216, 225, 226);
pub const TEAL: C = C::from_rgb(102, 223, 210);
pub const ACTIVE: C = C::from_rgb(27, 57, 63);

pub fn fonts(ctx: &egui::Context) {
    ctx.set_theme(egui::Theme::Dark);
    let mut defs = egui::FontDefinitions::default();
    let mut serif = vec![];
    for (name, candidates) in [
        (
            "geo",
            &[
                "C:/Windows/Fonts/georgia.ttf",
                "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
            ][..],
        ),
        (
            "classic",
            &[
                "C:/Windows/Fonts/batang.ttc",
                "/System/Library/Fonts/AppleMyungjo.ttf",
            ][..],
        ),
        (
            "japanese",
            &[
                "C:/Windows/Fonts/YuGothM.ttc",
                "C:/Windows/Fonts/msgothic.ttc",
                "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
                "/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc",
            ][..],
        ),
        (
            "korean",
            &[
                "C:/Windows/Fonts/malgun.ttf",
                "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
                "/System/Library/Fonts/AppleSDGothicNeo.ttc",
            ][..],
        ),
    ] {
        if let Some(data) = candidates.iter().find_map(|p| std::fs::read(p).ok()) {
            defs.font_data
                .insert(name.into(), egui::FontData::from_owned(data).into());
            if name == "korean" || name == "japanese" {
                defs.families
                    .entry(FontFamily::Proportional)
                    .or_default()
                    .push(name.into());
                defs.families
                    .entry(FontFamily::Monospace)
                    .or_default()
                    .push(name.into());
            } else {
                serif.push(name.into());
            }
        }
    }
    serif.extend(defs.families[&FontFamily::Proportional].iter().cloned());
    defs.families
        .insert(FontFamily::Name("title".into()), serif);
    ctx.set_fonts(defs);
}
pub fn label(p: &Painter, c: Pos2, align: Align2, s: &str, sz: f32, ink: C) {
    p.text(c, align, s, FontId::proportional(sz), ink);
}
pub fn title(p: &Painter, c: Pos2, align: Align2, s: &str, sz: f32, ink: C) {
    p.text(
        c,
        align,
        s,
        FontId::new(sz, FontFamily::Name("title".into())),
        ink,
    );
}
pub fn rule(p: &Painter, a: Pos2, b: Pos2, width: f32, c: C) {
    p.line_segment([a, b], Stroke::new(width, c));
}
pub fn diamond(p: &Painter, c: Pos2, x: f32, y: f32, fill: C, edge: C) {
    p.add(egui::Shape::convex_polygon(
        vec![
            c - vec2(x, 0.),
            c - vec2(0., y),
            c + vec2(x, 0.),
            c + vec2(0., y),
        ],
        fill,
        Stroke::new(1., edge),
    ));
}
pub fn border(p: &Painter, r: Rect, c: C) {
    p.rect_stroke(r, 4, Stroke::new(1., c), StrokeKind::Inside);
}
pub fn book_icon(p: &Painter, c: Pos2, k: f32) {
    for s in [-1., 1.] {
        let pen = |x, y| c + vec2(x * k * s, y * k);
        for y in [0., 3.] {
            let path = vec![
                pen(0., 11. + y),
                pen(6., 8. + y),
                pen(15. + y * 0.8, 7. + y),
                pen(15. + y * 0.8, -10. + y),
            ];
            p.add(egui::Shape::line(path, Stroke::new(1.3 * k, GOLD)));
        }
        p.add(egui::Shape::line(
            vec![pen(15., -10.), pen(6., -9.), pen(0., -6.), pen(0., 11.)],
            Stroke::new(1.4 * k, GOLD),
        ));
        rule(p, pen(4., 0.), pen(11., -2.), k, BRASS);
        rule(p, pen(4., 4.), pen(11., 2.), k, BRASS);
    }
    diamond(p, c - vec2(0., 10. * k), 2.6 * k, 4. * k, GOLD, GOLD);
}
fn medallion(p: &Painter, c: Pos2, icon: TextureId, k: f32) {
    for i in (0..48).rev() {
        let a = i as f32 / 48.;
        let tint = C::from_rgb(
            (15. - a) as u8,
            (55. - a * 30.) as u8,
            (65. - a * 31.) as u8,
        );
        p.circle_filled(c, (91. + a * 72.) * k, tint);
    }
    for (r, style) in [
        (116., RULE),
        (105., BRASS),
        (95., BRASS),
        (89., GOLD),
        (85., BRASS),
    ] {
        p.circle_stroke(
            c,
            r * k,
            Stroke::new(if r == 89. { 1.55 * k } else { 0.85 * k }, style),
        );
    }
    for i in 0..96 {
        let a = i as f32 * TAU / 96.;
        let d = vec2(a.cos(), a.sin()) * k;
        let big = i % 12 == 0;
        rule(
            p,
            c + d * 96.,
            c + d * if big {
                114.
            } else if i % 3 == 0 {
                104.
            } else {
                99.
            },
            if big { 1.5 * k } else { k },
            if big { GOLD } else { BRASS },
        );
        if big {
            diamond(p, c + d * 108., 3.8 * k, 5.6 * k, PAPER, GOLD);
        }
    }
    for dy in [-1., 1.] {
        diamond(
            p,
            c + vec2(0., dy * 106. * k),
            5.4 * k,
            12. * k,
            PAPER,
            GOLD,
        );
        diamond(p, c + vec2(0., dy * 106. * k), 1.7 * k, 4. * k, TEAL, TEAL);
    }
    p.image(
        icon,
        Rect::from_center_size(c, vec2(169., 169.) * k),
        Rect::from_min_max(Pos2::ZERO, pos2(1., 1.)),
        C::WHITE,
    );
}
pub fn details(p: &Painter, area: Rect, k: f32, page: &Page, icon: TextureId) {
    p.rect_filled(area, 0, PAPER);
    let p = &p.with_clip_rect(area);
    let x = area.center().x;
    let y = area.top() + (area.height() - 704. * k) * 0.42;
    let at = |dy| pos2(x, y + dy * k);
    let left = area.left() + 30. * k;
    let right = area.right() - 30. * k;
    let horizontal = |dy| rule(p, pos2(left, at(dy).y), pos2(right, at(dy).y), 1., RULE);
    medallion(p, at(149.), icon, k);
    title(
        p,
        at(304.),
        Align2::CENTER_CENTER,
        &page.title,
        (33_f32.min(435. / page.title.chars().count().max(1) as f32)) * k,
        IVORY,
    );
    title(
        p,
        at(340.),
        Align2::CENTER_CENTER,
        &page.english,
        17. * k,
        GOLD,
    );
    let mut w = 0.;
    let tags = page
        .tags
        .iter()
        .map(|s| {
            let width = p
                .layout_no_wrap(s.clone(), FontId::proportional(13. * k), TEAL)
                .size()
                .x
                + 21. * k;
            w += width + 7. * k;
            (s, width)
        })
        .collect::<Vec<_>>();
    let mut start = x - 0.5 * (w - 7. * k);
    for (i, (tag, width)) in tags.into_iter().enumerate() {
        let center = pos2(start + width * 0.5, at(391.).y);
        let r = Rect::from_center_size(center, vec2(width, 26. * k));
        p.rect_filled(
            r,
            4,
            if i == 0 {
                ACTIVE
            } else {
                C::from_rgb(28, 41, 52)
            },
        );
        label(
            p,
            center,
            Align2::CENTER_CENTER,
            tag,
            13. * k,
            if i == 0 { TEAL } else { TEXT },
        );
        start += width + 7. * k;
    }
    horizontal(436.);
    diamond(p, at(436.), 10. * k, 4. * k, PAPER, BRASS);
    diamond(p, at(436.), 3. * k, 2. * k, GOLD, GOLD);
    for (i, line) in page.description.lines().enumerate() {
        label(
            p,
            pos2(left, at(470. + i as f32 * 26.).y),
            Align2::LEFT_CENTER,
            line,
            15. * k,
            TEXT,
        );
    }
    horizontal(556.);
    for (i, (label_text, value)) in page.stat_labels.iter().zip(&page.stats).enumerate() {
        let h = at(590. + i as f32 * 37.).y;
        label(
            p,
            pos2(left, h),
            Align2::LEFT_CENTER,
            label_text,
            14. * k,
            MUTED,
        );
        label(
            p,
            pos2(right, h),
            Align2::RIGHT_CENTER,
            value,
            15. * k,
            if i == 1 { TEAL } else { IVORY },
        );
    }
    rule(p, area.right_top(), area.right_bottom(), 1., BRASS);
}
