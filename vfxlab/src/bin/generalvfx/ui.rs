mod export_panel;
use export_panel::ExportPanel;

use crate::{
    Args,
    data::{self, Effect, curve as curve_at},
    engine::{Controls, Engine},
    placement::Placement,
};
use anyhow::{Context, Result};
use eframe::{
    egui::{self, Align2, Color32 as C, FontId, Key, Pos2, Rect, Sense, Stroke, Ui, pos2, vec2},
    egui_wgpu::RenderState,
    wgpu,
};
use skillbook::camera::{Camera, Focus};
use std::{collections::BTreeMap, sync::mpsc};

const BG: C = C::from_rgb(15, 19, 25);
const BAR: C = C::from_rgb(21, 27, 35);
const RULE: C = C::from_rgb(44, 54, 66);
const TEXT: C = C::from_rgb(229, 236, 244);
const DIM: C = C::from_rgb(150, 165, 182);
const ACCENT: C = C::from_rgb(114, 231, 216);

const WORLD: [(&str, &str, [u8; 3]); 20] = [
    ("storm", "Storm Formation", [144, 185, 235]),
    ("cloudflash", "Cloud Lightning", [182, 163, 255]),
    ("lightning", "Lightning Strike", [135, 208, 255]),
    ("cloudbreak", "Cloud Break", [255, 222, 147]),
    ("meteor", "Meteor Entry", [255, 156, 85]),
    ("flyer", "Diving Flyer", [107, 215, 228]),
    ("flametail", "Flame Trail", [255, 132, 80]),
    ("contrail", "Vortex Contrail", [169, 210, 242]),
    ("mach", "Mach Cone", [108, 223, 251]),
    ("breakup", "Aerial Breakup", [255, 184, 116]),
    ("fireball", "Fireball Explosion", [255, 132, 75]),
    ("shockwave", "Ground Shockwave", [246, 195, 131]),
    ("ejecta", "Impact Ejecta", [228, 162, 105]),
    ("smoke", "Smoke Screen", [175, 194, 210]),
    ("implosion", "Implosion", [186, 158, 255]),
    ("rupture", "Ground Rupture", [221, 169, 109]),
    ("uplift", "Tectonic Uplift", [211, 187, 161]),
    ("magma", "Magma Melt", [255, 122, 86]),
    ("eruption", "Lava Eruption", [255, 159, 82]),
    ("lavaflow", "Lava Flow", [255, 111, 73]),
];

const STATES: [(&str, &str, [u8; 3]); 16] = [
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

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Category {
    World,
    States,
}
impl Category {
    fn of(effect: &Effect) -> Self {
        if effect.clip.is_some() {
            Self::World
        } else {
            Self::States
        }
    }
    fn camera(self, args: &Args) -> Camera {
        let mut camera = args.camera();
        if self == Self::States {
            camera.pitch = camera.pitch.clamp(0., 89.);
            if args.view.is_some() {
                camera.focus = Focus::Target;
            }
        }
        camera
    }
    fn orbit_pitch(self, pitch: f32) -> f32 {
        match self {
            // World uses an offset from 10 degrees. Lens constrains the final tilt
            // and keeps the eye above the ground as the authored shot moves.
            Self::World => pitch.clamp(-78., 98.),
            Self::States => pitch.clamp(0., 88.),
        }
    }
    fn views(self) -> &'static [(Focus, &'static str)] {
        match self {
            Self::World => &[
                (Focus::Target, "Director"),
                (Focus::Duel, "Wide"),
                (Focus::Quarter, "Overhead"),
                (Focus::Caster, "Low"),
                (Focus::Track, "Sky"),
            ],
            Self::States => &[(Focus::Target, "Target"), (Focus::Duel, "Duel")],
        }
    }
}

#[derive(Default)]
struct Shelf {
    ids: Vec<String>,
    current: usize,
}
impl Shelf {
    fn index(&self, id: &str) -> usize {
        self.ids.iter().position(|s| s == id).unwrap_or(0)
    }
}

fn shelves(args: &Args) -> Result<[Shelf; 2]> {
    let (mut world, mut states) = (Shelf::default(), Shelf::default());
    for id in data::ids(&args.root)? {
        // Keep the catalog usable even when another component's manifest is being edited.
        if args.root.join(&id).join("motion.bin").is_file() {
            world.ids.push(id);
        } else {
            states.ids.push(id);
        }
    }
    for (shelf, index, preferred) in [
        (&mut world, &WORLD[..], "meteor"),
        (&mut states, &STATES[..], "freezing"),
    ] {
        shelf.ids.sort_by_key(|id| {
            index
                .iter()
                .position(|(s, _, _)| s == id)
                .unwrap_or(usize::MAX)
        });
        shelf.current = shelf.index(preferred);
    }
    Ok([world, states])
}

fn label(ui: &Ui, p: Pos2, anchor: Align2, s: impl ToString, size: f32, color: C) {
    ui.painter()
        .text(p, anchor, s, FontId::proportional(size), color);
}
fn fitted(ui: &Ui, pos: Pos2, text: &str, size: f32, color: C, width: f32) {
    let mut job =
        egui::text::LayoutJob::simple(text.into(), FontId::proportional(size), color, width);
    job.wrap = egui::text::TextWrapping::truncate_at_width(width);
    let text = ui.painter().layout_job(job);
    ui.painter()
        .galley(pos - vec2(0., text.size().y / 2.), text, color);
}
fn mono(ui: &Ui, p: Pos2, anchor: Align2, s: impl ToString, size: f32, color: C) {
    ui.painter()
        .text(p, anchor, s, FontId::monospace(size), color);
}
fn line(ui: &Ui, a: Pos2, b: Pos2, color: C) {
    ui.painter().line_segment([a, b], Stroke::new(1., color));
}
fn button(ui: &Ui, rect: Rect, id: &str, name: &str, on: bool) -> egui::Response {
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
    response
}
fn box_at(x: f32, y: f32, w: f32, h: f32) -> Rect {
    Rect::from_min_size(pos2(x, y), vec2(w, h))
}
#[derive(Default)]
struct Rows {
    first: usize,
    visible: usize,
    remainder: f32,
    drag_offset: f32,
}
impl Rows {
    fn reveal(&mut self, selected: usize, visible: usize) {
        self.first = self
            .first
            .clamp((selected + 1).saturating_sub(visible), selected);
        self.remainder = 0.;
    }
    fn scroll(&mut self, ui: &Ui, id: &str, rect: Rect, total: usize, visible: usize) {
        self.visible = visible;
        let max = total - visible;
        self.first = self.first.min(max);
        if max == 0 {
            return;
        }
        if ui.rect_contains_pointer(rect) {
            self.remainder -= ui.input(|i| {
                i.raw
                    .events
                    .iter()
                    .map(|e| match e {
                        egui::Event::MouseWheel { delta, unit, .. } => {
                            delta.y
                                * match unit {
                                    egui::MouseWheelUnit::Point => visible as f32 / rect.height(),
                                    egui::MouseWheelUnit::Line => 1.,
                                    egui::MouseWheelUnit::Page => visible as f32,
                                }
                        }
                        _ => 0.,
                    })
                    .sum::<f32>()
            });
            self.first = self
                .first
                .saturating_add_signed(self.remainder as isize)
                .min(max);
            self.remainder = self.remainder.fract();
        }
        let track = box_at(rect.right() - 10., rect.top(), 10., rect.height());
        let r = ui
            .interact(track, ui.id().with(id), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::PointingHand);
        let grip = (track.height() * visible as f32 / total as f32).max(24.);
        let travel = track.height() - grip;
        if (r.dragged() || r.clicked())
            && let Some(pt) = r.interact_pointer_pos()
        {
            if r.drag_started() || r.clicked() {
                let y = track.top() + travel * self.first as f32 / max as f32;
                let start = pt.y - r.total_drag_delta().unwrap_or_default().y - y;
                self.drag_offset = if (0.0..=grip).contains(&start) {
                    start
                } else {
                    grip * 0.5
                };
            }
            let t = (pt.y - track.top() - self.drag_offset) / travel;
            self.first = (t.clamp(0., 1.) * max as f32).round() as usize;
        }
        let y = track.top() + travel * self.first as f32 / max as f32;
        ui.painter().rect_filled(
            box_at(track.left() + 3., y, 4., grip),
            2,
            if r.hovered() || r.dragged() {
                ACCENT
            } else {
                C::from_rgb(77, 95, 113)
            },
        );
    }
}
fn title_color(id: &str) -> (&str, C) {
    let Some(&(_, name, [r, g, b])) = WORLD.iter().chain(&STATES).find(|(s, _, _)| *s == id) else {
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
    let arc = |x: f32, y: f32, rx: f32, ry: f32, start: f32, end: f32| {
        let points = (0..=18)
            .map(|j| {
                let t = (start + (end - start) * j as f32 / 18.).to_radians();
                at(x + rx * t.cos(), y + ry * t.sin())
            })
            .collect();
        p.add(egui::Shape::line(points, stroke));
    };
    match id {
        "storm" | "cloudflash" | "cloudbreak" => {
            arc(-5., 0., 3.5, 3.5, 90., 275.);
            arc(0., -2.5, 4.8, 4.8, 190., 355.);
            arc(5., 0., 3.5, 3.5, 255., 450.);
            path(&[(-5., 3.5), (-3., 3.5)]);
            path(&[(3., 3.5), (5., 3.5)]);
            if id == "cloudflash" {
                path(&[(1., 0.), (-1.8, 4.), (1.5, 4.), (-1., 8.5)]);
            } else {
                path(&[(-3., 3.5), (3., 3.5)]);
                if id == "storm" {
                    for x in [-4., 0., 4.] {
                        path(&[(x, 6.), (x - 1.5, 8.5)]);
                    }
                } else {
                    path(&[(4., -6.), (6., -8.5)]);
                    path(&[(6., -4.), (9., -5.)]);
                    path(&[(-1., 6.), (-2., 9.)]);
                }
            }
        }
        "lightning" => {
            path(&[
                (2., -9.),
                (-2., -2.),
                (1., -2.),
                (-3., 4.),
                (0., 4.),
                (-3., 9.),
            ]);
            path(&[(0., 0.), (4., -1.), (7., -6.)]);
            path(&[(-1., 1.), (-5., 1.), (-7., 5.)]);
        }
        "meteor" | "flametail" => {
            arc(-3.5, 3.5, 4.6, 4.6, -24., 290.);
            path(&[(-5.1, -0.8), (2., -8.)]);
            path(&[(0.7, 1.6), (8., -5.7)]);
            if id == "meteor" {
                p.circle_filled(at(-3.5, 3.5), 1.7, c);
                path(&[(0., -2.), (6., -8.)]);
            } else {
                path(&[(-6., 6.), (-2., 1.), (-3., 5.), (1., 0.)]);
                path(&[(1., -4.), (5., -8.)]);
            }
        }
        "flyer" => {
            path(&[
                (-8., -6.),
                (-1., -3.),
                (0., 0.),
                (2., -5.),
                (8., -8.),
                (4., 1.),
                (1., 3.),
                (0., 8.),
                (-2., 3.),
                (-5., 1.),
                (-8., -6.),
            ]);
        }
        "contrail" | "smoke" => {
            let h = if id == "smoke" { 3.5 } else { 0. };
            path(&[(-8., -4. + h), (3., -4. + h)]);
            arc(3., -6. + h, 2., 2., -210., 90.);
            path(&[(-8., h), (6., h)]);
            arc(6., -2. + h, 2., 2., -130., 90.);
            if id == "contrail" {
                path(&[(-8., 4.), (2., 4.)]);
                arc(2., 6., 2., 2., -90., 180.);
            } else {
                path(&[(-5., 7.), (4., 7.)]);
                arc(-3., -4., 4., 4., 160., 340.);
            }
        }
        "mach" => {
            path(&[(-6., -7.), (8., 0.), (-6., 7.)]);
            arc(-5., 0., 3., 7., 0., 360.);
            path(&[(-8., 0.), (3., 0.)]);
        }
        "breakup" | "ejecta" => {
            let y = if id == "ejecta" { 7. } else { 2. };
            for (x, h) in [(-7., -2.), (-3., -7.), (3., -6.), (8., -3.)] {
                p.circle_filled(at(x, h), 1.55, c);
                path(&[(x * 0.22, y), (x * 0.65, h + 3.)]);
            }
            if id == "ejecta" {
                path(&[(-8., 7.), (8., 7.)]);
            } else {
                path(&[(-1., 3.), (-4., 6.)]);
                path(&[(2., 2.), (6., 6.)]);
                p.circle_filled(at(0., 7.), 1.1, c);
            }
        }
        "fireball" => {
            path(&[
                (0., -9.),
                (2., -4.),
                (7., -6.),
                (5., -1.),
                (9., 2.),
                (4., 3.),
                (5., 8.),
                (0., 5.),
                (-5., 8.),
                (-4., 3.),
                (-9., 2.),
                (-5., -1.),
                (-7., -6.),
                (-2., -4.),
                (0., -9.),
            ]);
            p.circle_filled(center, 2., c);
        }
        "shockwave" => {
            arc(0., 3., 8.5, 3.6, 0., 360.);
            arc(0., 2., 4.5, 1.6, 0., 360.);
            path(&[(0., -2.), (0., -8.)]);
            for s in [-1., 1.] {
                path(&[(s * 3., -2.), (s * 6., -6.)]);
            }
        }
        "implosion" => {
            for x in [-1., 1.] {
                for y in [-1., 1.] {
                    path(&[(x * 8., y * 8.), (x * 3., y * 3.)]);
                    path(&[(x * 7., y * 3.), (x * 3., y * 3.), (x * 3., y * 7.)]);
                }
            }
            p.circle_filled(center, 1.6, c);
        }
        "rupture" | "uplift" => {
            if id == "rupture" {
                path(&[(-8., -5.), (-1., -5.), (-3., 0.), (0., 0.), (-2., 8.)]);
                path(&[(8., -5.), (3., -5.), (1., -2.), (5., -2.), (-2., 8.)]);
                path(&[(-8., 0.), (-6., 0.)]);
            } else {
                path(&[
                    (-8., 6.),
                    (-4., 6.),
                    (-4., 1.),
                    (4., 1.),
                    (4., 6.),
                    (8., 6.),
                ]);
                path(&[(0., -1.), (0., -8.)]);
                path(&[(-4., -4.), (0., -8.), (4., -4.)]);
            }
        }
        "magma" | "lavaflow" => {
            for y in [0., 5.] {
                path(&[
                    (-8., y),
                    (-5., y - 1.5),
                    (-1., y + 0.5),
                    (3., y - 1.),
                    (8., y + 0.5),
                ]);
            }
            if id == "magma" {
                p.circle_stroke(at(-3., -5.), 2., stroke);
                p.circle_filled(at(4., -6.), 1.45, c);
            } else {
                path(&[(-7., -5.), (-4., -7.), (0., -5.), (4., -6.5), (8., -5.)]);
            }
        }
        "eruption" => {
            path(&[(-9., 7.), (-3., 0.), (3., 0.), (9., 7.)]);
            path(&[(-3., 0.), (-1., 4.), (1., 1.), (3., 5.)]);
            path(&[(0., -3.), (0., -8.)]);
            for s in [-1., 1.] {
                path(&[(s * 3., -3.), (s * 5., -6.), (s * 8., -5.)]);
            }
        }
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

#[derive(Default)]
struct TrackSpans {
    starts: Vec<f32>,
    ends: Vec<f32>,
}

impl TrackSpans {
    fn active(&self, time: f32) -> usize {
        self.starts.partition_point(|&t| t <= time) - self.ends.partition_point(|&t| t < time)
    }
}

struct Layer {
    name: String,
    summary: String,
    detail: String,
    count: String,
    color: C,
    spans: TrackSpans,
    overlay: bool,
}

fn active_tracks(rows: &[Layer], enabled: &[bool], time: f32, delay: f32) -> usize {
    rows[1..]
        .iter()
        .zip(enabled)
        .filter(|(_, on)| **on)
        .map(|(layer, _)| {
            layer
                .spans
                .active(if layer.overlay { time - delay } else { time })
        })
        .sum()
}

// The inspector stays proportional to the number of layers during playback,
// even for clips with thousands of independent animation tracks.
fn layer_rows(effect: &Effect) -> Vec<Layer> {
    let (name, summary) = if effect.clip.is_some() {
        ("Landscape", "Ground and sky")
    } else {
        ("Surface material", "Material map and contact light")
    };
    let mut rows = vec![Layer {
        name: name.into(),
        summary: summary.into(),
        detail: summary.into(),
        count: String::new(),
        color: title_color(&effect.id).1,
        spans: TrackSpans::default(),
        overlay: false,
    }];
    for (index, source) in std::iter::once(effect)
        .chain(effect.overlay.as_deref())
        .enumerate()
    {
        let color = if index == 0 {
            ACCENT
        } else {
            title_color(&source.id).1
        };
        let title = title_color(&source.id).0;
        if let Some(clip) = &source.clip {
            let mut stats = (0..source.info.layers.len())
                .map(|_| (BTreeMap::new(), TrackSpans::default()))
                .collect::<Vec<_>>();
            for t in &clip.tracks {
                let (counts, spans) = &mut stats[t.layer];
                *counts.entry(format!("{:?}", t.kind)).or_insert(0usize) += 1;
                spans.starts.push(t.start);
                spans.ends.push(t.end);
            }
            for (name, (kinds, mut spans)) in source.info.layers.iter().zip(stats) {
                spans.starts.sort_unstable_by(f32::total_cmp);
                spans.ends.sort_unstable_by(f32::total_cmp);
                let tally = kinds
                    .iter()
                    .map(|(kind, n)| format!("{kind} × {n}"))
                    .collect::<Vec<_>>()
                    .join("   ");
                rows.push(Layer {
                    name: name.clone(),
                    summary: kinds.keys().cloned().collect::<Vec<_>>().join("  ·  "),
                    detail: format!("{title}\n{tally}"),
                    count: kinds.values().sum::<usize>().to_string(),
                    color,
                    spans,
                    overlay: index != 0,
                });
            }
        } else {
            for e in &source.info.emitter {
                rows.push(Layer {
                    name: e.name.clone(),
                    summary: String::new(),
                    detail: format!(
                        "{title}\n{:?}  /  {}  /  {:?}  /  {:.2}–{:.2} s",
                        e.kind, e.anchor, e.blend, e.start, e.end
                    ),
                    count: e.count.to_string(),
                    color,
                    spans: TrackSpans::default(),
                    overlay: index != 0,
                });
            }
        }
    }
    rows
}

// The mixer replaces the source thumbnails only when two World clips are open.
fn mixer(ui: &Ui, area: Rect, primary: &str, id: &str, pos: &mut Placement) {
    let x = area.left();
    let y = area.top();
    let w = area.width();
    let (title, color) = title_color(id);
    fitted(ui, pos2(x, y + 21.), title, 13., color, w - 62.);
    if button(
        ui,
        box_at(x + w - 54., y + 9., 54., 24.),
        "zero_overlay",
        "Reset",
        false,
    )
    .on_hover_text("Restore the original timing, scale and position")
    .clicked()
    {
        *pos = Placement::default();
    }
    let [dx, dy, dz] = &mut pos.offset;
    let fields = [
        (
            "Delay",
            &mut pos.delay,
            -3.99..=3.99,
            0.01,
            0.,
            "s",
            "Start time in seconds",
        ),
        (
            "X",
            dx,
            -600.0..=600.,
            0.05,
            0.,
            "m",
            "Horizontal offset in metres",
        ),
        (
            "Size",
            &mut pos.scale,
            0.01..=100.,
            0.01,
            1.,
            "x",
            "Uniform scale around the component origin",
        ),
        (
            "Y",
            dy,
            -600.0..=600.,
            0.05,
            0.,
            "m",
            "Height offset in metres",
        ),
        (
            "Yaw",
            &mut pos.heading,
            -360.0..=360.,
            1.,
            0.,
            "°",
            "Rotation about the vertical Y axis",
        ),
        (
            "Z",
            dz,
            -600.0..=600.,
            0.05,
            0.,
            "m",
            "Depth offset in metres",
        ),
    ];
    let width = (w - 6.) * 0.5;
    for (i, (name, value, range, unit, base, suffix, tip)) in fields.into_iter().enumerate() {
        let rect = box_at(
            x + (i % 2) as f32 * (width + 6.),
            y + 41. + (i / 2) as f32 * 31.,
            width,
            27.,
        );
        let control = ui
            .interact(rect, ui.id().with(("mix", name)), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::ResizeHorizontal)
            .on_hover_text(format!(
                "{tip}\nDrag horizontally. Hold Shift for fine control. Double-click to reset."
            ));
        if control.dragged() {
            let fine = ui.input(|i| i.modifiers.shift);
            *value = (*value + control.drag_delta().x * unit * if fine { 0.1 } else { 1. })
                .clamp(*range.start(), *range.end());
        }
        if control.double_clicked() {
            *value = base;
        }
        let active = control.hovered() || control.dragged();
        ui.painter()
            .rect_filled(rect, 4, if active { RULE } else { BG });
        let cy = rect.center().y;
        let label_size = if width < 100. { 11.5 } else { 12.5 };
        label(
            ui,
            pos2(rect.left() + 6., cy),
            Align2::LEFT_CENTER,
            name,
            label_size,
            DIM,
        );
        let amount = if i == 4 {
            format!("{value:.1}°")
        } else if value.abs() >= 100. && width < 100. {
            format!("{value:.1}{suffix}")
        } else {
            format!("{value:.2}{suffix}")
        };
        mono(
            ui,
            pos2(rect.right() - 6., cy),
            Align2::RIGHT_CENTER,
            amount,
            label_size,
            if *value == base { TEXT } else { color },
        );
    }
    label(
        ui,
        pos2(x, y + 146.),
        Align2::LEFT_CENTER,
        if w > 212. {
            "Drag values to adjust"
        } else {
            "Drag values"
        },
        12.,
        DIM,
    );
    let until = ui.id().with("copied_mix_until");
    let now = ui.input(|i| i.time);
    let copied = ui.data(|data| data.get_temp::<f64>(until).is_some_and(|t| now < t));
    if button(
        ui,
        box_at(x + w - 82., y + 134., 82., 24.),
        "copy_mix",
        if copied { "Copied" } else { "Copy mix" },
        copied,
    )
    .on_hover_text(
        "Copy a command with both IDs and the six mixer values. Run beside generalvfx.exe.",
    )
    .clicked()
    {
        ui.ctx().copy_text(pos.command(primary, id));
        ui.data_mut(|data| data.insert_temp(until, now + 1.4));
        ui.ctx()
            .request_repaint_after(std::time::Duration::from_millis(1450));
    }
}

struct Viewer {
    args: Args,
    export: ExportPanel,
    shelves: [Shelf; 2],
    category: Category,
    engine: Engine,
    texture: egui::TextureId,
    controls: Controls,
    camera: Camera,
    orbit: bool,
    play: bool,
    time: f32,
    speed: f32,
    pending: Option<mpsc::Receiver<Result<Engine>>>,
    queued: Option<(String, Option<String>)>,
    error: Option<String>,
    scroll: Rows,
    library_scroll: Rows,
    layer_rows: Vec<Layer>,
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
        let mut shelves = shelves(&args)?;
        let current = args
            .id
            .as_ref()
            .or_else(|| shelves.iter().find_map(|s| s.ids.get(s.current)))
            .context("No effects found")?;
        let effect = Effect::compose(&args.root, current, args.overlay.as_deref())?;
        let category = Category::of(&effect);
        let shelf = &mut shelves[category as usize];
        shelf.current = shelf.index(&effect.id);
        let controls = args.controls(&effect)?;
        let camera = category.camera(&args);
        let time = args.time[0].rem_euclid(4.);
        let play = !args.paused;
        let thumbnails = thumbs(ctx, &effect);
        let layer_rows = layer_rows(&effect);
        let engine = Engine::new(&gpu.device, &gpu.queue, [800, 800], effect)?;
        let texture = gpu.renderer.write().register_native_texture(
            &gpu.device,
            &engine.image().create_view(&Default::default()),
            wgpu::FilterMode::Linear,
        );
        Ok(Self {
            export: ExportPanel::new(&args.root)?,
            args,
            shelves,
            category,
            engine,
            texture,
            controls,
            camera,
            orbit: false,
            play,
            time,
            speed: 1.,
            pending: None,
            queued: None,
            error: None,
            scroll: Rows::default(),
            library_scroll: Rows::default(),
            layer_rows,
            thumbnails,
        })
    }
    fn load(&mut self, gpu: &RenderState, id: String, overlay: Option<String>) {
        // Holding an arrow key should never start dozens of shader compilations.
        if self.pending.is_some() {
            self.queued = Some((id, overlay));
            return;
        }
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
    fn poll(&mut self, ui: &Ui, gpu: &RenderState) -> bool {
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
        if let Some((id, overlay)) = self.queued.take() {
            self.load(gpu, id, overlay);
            ui.ctx().request_repaint();
            return false;
        }
        match result {
            Ok(engine) => {
                let effect = engine.effect();
                self.thumbnails = thumbs(ui.ctx(), effect);
                self.layer_rows = layer_rows(effect);
                let changed = self.engine.effect().id != effect.id;
                if changed {
                    self.reset_camera(Category::of(effect));
                }
                if changed
                    || self.engine.effect().overlay.as_ref().map(|e| &e.id)
                        != effect.overlay.as_ref().map(|e| &e.id)
                {
                    self.scroll = Rows::default();
                    self.controls.placement = Placement::default();
                    self.controls.material = true;
                    self.controls.intensity = None;
                    self.controls.enabled = vec![true; effect.layer_count()];
                } else {
                    self.controls.enabled.resize(effect.layer_count(), true);
                }
                self.engine = engine;
                true
            }
            Err(e) => {
                self.category = Category::of(self.engine.effect());
                let shelf = &mut self.shelves[self.category as usize];
                shelf.current = shelf.index(&self.engine.effect().id);
                self.library_scroll = Rows::default();
                self.error = Some(format!("{e:#}"));
                false
            }
        }
    }
    fn library(&mut self, ui: &Ui, rect: Rect) -> Option<(String, Option<String>)> {
        let p = ui.painter();
        let x = rect.left();
        let top = rect.top();
        p.rect_filled(rect, 0, BAR);
        let key = |k| ui.input(|i| i.key_pressed(k));
        let mut changed = false;
        let width = (rect.width() - 20.) / 2.;
        let tab_y = top + 26.;
        line(
            ui,
            pos2(x + 10., top + 48.),
            pos2(rect.right() - 10., top + 48.),
            RULE,
        );
        for (category, name, shortcut, letter) in [
            (Category::World, "World", Key::W, "W"),
            (Category::States, "States", Key::S, "S"),
        ] {
            let n = self.shelves[category as usize].ids.len();
            let tab = box_at(
                x + 10. + width * category as usize as f32,
                top + 5.,
                width,
                43.,
            );
            let r = ui.interact(tab, ui.id().with(("category", name)), Sense::click());
            let hovered = r.hovered() && n > 0;
            if n > 0 && (r.clicked() || key(shortcut)) && self.category != category {
                self.category = category;
                self.library_scroll = Rows::default();
                changed = true;
            }
            if n != 0 {
                r.on_hover_cursor(egui::CursorIcon::PointingHand)
                    .on_hover_text(format!("Switch to {name}   [{letter}]"));
            } else {
                r.on_hover_text("No effects installed");
            }
            let active = category == self.category;
            let color = if active {
                ACCENT
            } else if hovered {
                TEXT
            } else {
                DIM
            };
            if active || hovered {
                p.rect_filled(box_at(tab.left(), tab.bottom() - 1.5, width, 2.5), 1, color);
            }
            let mid = tab.center().x;
            label(
                ui,
                pos2(mid - 11., tab_y),
                Align2::CENTER_CENTER,
                name,
                15.,
                color,
            );
            mono(
                ui,
                pos2(mid + 23., tab_y + 0.5),
                Align2::CENTER_CENTER,
                n,
                11.5,
                color,
            );
        }
        let shelf = &mut self.shelves[self.category as usize];
        let n = shelf.ids.len();
        if n == 0 {
            return None;
        }
        let footer = rect.bottom() - 22.;
        let mut previous = key(Key::ArrowLeft) || key(Key::ArrowUp);
        let mut next = key(Key::ArrowRight) || key(Key::ArrowDown);
        let nav_x = rect.right() - 52.;
        for (i, hint) in ["Previous effect   [←]", "Next effect   [→]"]
            .iter()
            .enumerate()
        {
            let area = box_at(nav_x + 23. * i as f32 - 8., footer - 12., 22., 24.);
            let r = ui
                .interact(area, ui.id().with(("step", i)), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand)
                .on_hover_text(*hint);
            let dir = if i == 0 { -1. } else { 1. };
            let d = vec2(dir * 2., 0.);
            p.rect_filled(area, 4, if r.hovered() { RULE } else { BG });
            p.add(egui::Shape::line(
                vec![
                    area.center() - d - vec2(0., 4.),
                    area.center() + d,
                    area.center() - d + vec2(0., 4.),
                ],
                Stroke::new(1.5, TEXT),
            ));
            if i == 0 {
                previous |= r.clicked();
            } else {
                next |= r.clicked();
            }
        }
        let old = shelf.current;
        if previous {
            shelf.current = (old + n - 1) % n;
        }
        if next {
            shelf.current = (old + 1) % n;
        }
        if key(Key::Home) {
            shelf.current = 0;
        }
        if key(Key::End) {
            shelf.current = n - 1;
        }
        changed |= shelf.current != old;
        let list = box_at(x, top + 56., rect.width(), rect.height() - 101.);
        let rows = ((list.height() / 29.).floor() as usize).clamp(1, n);
        let stride = (list.height() / rows as f32).min(45.);
        if changed || self.library_scroll.visible != rows || key(Key::Home) || key(Key::End) {
            self.library_scroll.reveal(shelf.current, rows);
        }
        self.library_scroll
            .scroll(ui, "library_scroll", list, n, rows);
        let first = self.library_scroll.first;
        let show_numbers = rect.width() >= 219.;
        let mut chosen = changed.then_some((shelf.current, false));
        let overlay = self
            .engine
            .effect()
            .overlay
            .as_deref()
            .map(|e| e.id.as_str());
        for (j, id) in shelf.ids.iter().enumerate().skip(first).take(rows) {
            let y = list.top() + stride * (j - first) as f32;
            let area = box_at(x + 9., y, rect.width() - 20., stride - 2.);
            let r = ui
                .interact(area, ui.id().with(("library", id)), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand);
            let (title, color) = title_color(id);
            let current = j == shelf.current;
            let extra = overlay == Some(id.as_str());
            if current || r.hovered() || extra {
                let fill = if current {
                    color.gamma_multiply(0.15)
                } else if r.hovered() {
                    RULE
                } else {
                    color.gamma_multiply(0.065)
                };
                p.rect_filled(area, 5, fill);
            }
            if current {
                p.rect_filled(
                    box_at(area.left(), area.top() + 4., 3., area.height() - 8.),
                    2,
                    color,
                );
            }
            let cy = area.center().y;
            let center = pos2(x + 27., cy);
            icon(ui, center, id, color);
            let tx = x + 45.;
            let mark = if show_numbers {
                28.
            } else if extra {
                20.
            } else {
                5.
            };
            fitted(
                ui,
                pos2(tx, cy),
                title,
                if show_numbers { 14. } else { 13.5 },
                if current || extra { color } else { TEXT },
                area.right() - tx - mark,
            );
            if extra {
                mono(
                    ui,
                    pos2(area.right() - if show_numbers { 9. } else { 4. }, cy),
                    Align2::RIGHT_CENTER,
                    "+",
                    17.,
                    color,
                );
            } else if show_numbers {
                mono(
                    ui,
                    pos2(area.right() - 9., cy),
                    Align2::RIGHT_CENTER,
                    format!("{:02}", j + 1),
                    11.,
                    if current { color } else { DIM },
                );
            }
            if r.clicked() || r.secondary_clicked() {
                chosen = Some((j, r.secondary_clicked()));
            }
            let action = if extra {
                "Right-click to remove"
            } else {
                "Right-click to overlay"
            };
            r.on_hover_text(format!("{title}   /   {id}\n{action}"));
        }
        line(
            ui,
            pos2(x + 14., footer - 20.),
            pos2(rect.right() - 14., footer - 20.),
            RULE,
        );
        label(
            ui,
            pos2(x + 15., footer),
            Align2::LEFT_CENTER,
            "Right-click to overlay",
            12.,
            DIM,
        );
        let (index, add) = chosen?;
        let id = &shelf.ids[index];
        if add {
            let extra = (shelf.current != index && overlay != Some(id)).then(|| id.clone());
            Some((shelf.ids[shelf.current].clone(), extra))
        } else {
            shelf.current = index;
            Some((id.clone(), None))
        }
    }

    fn layers(&mut self, ui: &Ui, rect: Rect) {
        let effect = self.engine.effect();
        let info = &effect.info;
        let p = ui.painter();
        p.rect_filled(rect, 0, BAR);
        let x = rect.left() + 16.;
        let end = rect.right() - 16.;
        let w = end - x;
        let top = rect.top();
        let total = self.layer_rows.len();
        let world = effect.clip.is_some();
        mono(
            ui,
            pos2(x, top + 26.),
            Align2::LEFT_CENTER,
            "LAYERS",
            12.,
            DIM,
        );
        mono(
            ui,
            pos2(x + 58., top + 26.),
            Align2::LEFT_CENTER,
            total,
            12.,
            TEXT,
        );
        let all = self.controls.enabled.iter().all(|v| *v) && self.controls.material;
        if button(
            ui,
            box_at(end - 70., top + 12., 70., 27.),
            "showall",
            if all { "Hide all" } else { "Show all" },
            false,
        )
        .clicked()
        {
            self.controls.enabled.fill(!all);
            self.controls.material = !all;
        }
        line(ui, pos2(x, top + 48.), pos2(end, top + 48.), RULE);
        let mix = effect.overlay.as_ref().filter(|_| world);
        let assets = rect.bottom() - if mix.is_some() { 162. } else { 127. };
        let list_top = top + 54.;
        let available = assets - 38. - list_top;
        let visible = ((available / 27.).floor() as usize).clamp(1, total);
        let stride = (available / visible as f32).min(if world { 48. } else { 34. });
        let list = box_at(rect.left(), list_top, rect.width(), visible as f32 * stride);
        self.scroll.scroll(ui, "layer_scroll", list, total, visible);
        let summaries = world && stride >= 42.;
        for (i, layer) in self
            .layer_rows
            .iter()
            .enumerate()
            .skip(self.scroll.first)
            .take(visible)
        {
            let enabled = if i == 0 {
                self.controls.material
            } else {
                self.controls.enabled[i - 1]
            };
            let y = list_top + (i - self.scroll.first) as f32 * stride;
            let area = box_at(x - 5., y, w + 10., stride - 1.);
            let row = ui
                .interact(area, ui.id().with(("layer", i)), Sense::click())
                .on_hover_cursor(egui::CursorIcon::PointingHand)
                .on_hover_text(format!(
                    "{}\n{}\nRight-click to solo",
                    layer.name, layer.detail
                ));
            if row.hovered() {
                p.rect_filled(area, 4, RULE);
            }
            let cy = area.center().y - if summaries { 7.5 } else { 0. };
            let mark = box_at(x, cy - 6., 12., 12.);
            if enabled {
                p.rect_filled(mark, 3, layer.color);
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
            let color = if enabled { TEXT } else { DIM };
            let count_width = if i == 0 {
                0.
            } else {
                10. + layer.count.len() as f32 * 7.5
            };
            fitted(
                ui,
                pos2(x + 22., cy),
                &layer.name,
                13.5,
                color,
                w - 22. - count_width,
            );
            mono(
                ui,
                pos2(end, cy),
                Align2::RIGHT_CENTER,
                &layer.count,
                11.5,
                DIM,
            );
            if summaries {
                fitted(
                    ui,
                    pos2(x + 22., cy + 16.),
                    &layer.summary,
                    11.5,
                    DIM,
                    w - 22.,
                );
            }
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
        label(
            ui,
            pos2(x, list.bottom() + 16.),
            Align2::LEFT_CENTER,
            "Right-click a layer to solo",
            12.,
            DIM,
        );
        let notes = list.bottom() + 40.;
        if assets - notes > 75. {
            line(ui, pos2(x, notes), pos2(end, notes), RULE);
            mono(
                ui,
                pos2(x, notes + 21.),
                Align2::LEFT_CENTER,
                "ABOUT",
                11.5,
                DIM,
            );
            if let Some(clip) = &effect.clip {
                mono(
                    ui,
                    pos2(end, notes + 21.),
                    Align2::RIGHT_CENTER,
                    format!("{} tracks", clip.tracks.len()),
                    11.5,
                    DIM,
                );
            }
            let mut job = egui::text::LayoutJob::simple(
                info.description.clone(),
                FontId::proportional(13.),
                TEXT,
                w,
            );
            job.wrap.max_rows = ((assets - notes - 43.) / 17.).floor() as usize;
            let text = p.layout_job(job);
            let bounds = box_at(x, notes + 36., w, text.size().y);
            p.galley(bounds.min, text, TEXT);
            ui.interact(bounds, ui.id().with("about"), Sense::hover())
                .on_hover_text(&info.description);
        }
        line(ui, pos2(x, assets), pos2(end, assets), RULE);
        if let Some(extra) = mix {
            mixer(
                ui,
                box_at(x, assets, w, 162.),
                &effect.id,
                &extra.id,
                &mut self.controls.placement,
            );
            return;
        }
        let count = effect
            .clip
            .as_ref()
            .map_or(effect.mesh.len(), |c| c.models.iter().map(Vec::len).sum());
        mono(
            ui,
            pos2(x, assets + 20.),
            Align2::LEFT_CENTER,
            if w > 207. { "SOURCE ASSETS" } else { "ASSETS" },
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
        if button(ui, play, "play", "", true)
            .on_hover_text("Play or pause   [Space]")
            .clicked()
        {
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
        let compact = rect.width() < 528.;
        let stamp = if compact {
            format!("{:.2} s", self.time)
        } else {
            format!("{:.2} / 4.00 s", self.time)
        };
        mono(ui, pos2(x + 47., y), Align2::LEFT_CENTER, stamp, 13., TEXT);
        if button(
            ui,
            box_at(
                x + if compact { 104. } else { 168. },
                y - 14.,
                if compact { 47. } else { 56. },
                28.,
            ),
            "speed",
            &format!("{}x", self.speed),
            false,
        )
        .on_hover_text("Cycle playback speed")
        .clicked()
        {
            self.speed = if self.speed >= 2. {
                0.25
            } else {
                self.speed * 2.
            };
        }
        let curve = &self.engine.effect().info.curve;
        let world = self.engine.effect().clip.is_some();
        let value = self
            .controls
            .intensity
            .unwrap_or_else(|| curve_at(curve, self.time));
        let slider_len = if compact {
            (rect.width() - 354.).clamp(56., 106.)
        } else {
            106.
        };
        let slider = box_at(end - 55. - slider_len, y - 10., slider_len, 20.);
        let r = ui
            .interact(slider, ui.id().with("intensity"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::ResizeHorizontal)
            .on_hover_text("Drag to set intensity. Double-click to follow the curve.");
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
            box_at(slider.left() - 70., y - 14., 57., 28.),
            "curve",
            track,
            self.controls.intensity.is_none(),
        )
        .on_hover_text("Switch between the animation curve and a fixed intensity")
        .clicked()
        {
            self.controls.intensity = if self.controls.intensity.is_none() {
                Some(value)
            } else {
                None
            };
        }
        if rect.width() > 640. {
            label(
                ui,
                pos2(slider.left() - 83., y),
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
            .on_hover_cursor(egui::CursorIcon::ResizeHorizontal)
            .on_hover_text(if world {
                "Drag to scrub. Bars show active tracks in the visible layers. The line shows the base intensity curve."
            } else { "Drag to scrub the intensity curve." });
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
        if world {
            let count = |t| {
                active_tracks(
                    &self.layer_rows,
                    &self.controls.enabled,
                    t,
                    self.controls.placement.delay,
                )
            };
            let samples: [usize; 96] = std::array::from_fn(|i| count((i as f32 + 0.5) / 24.));
            let peak = samples.iter().copied().max().unwrap_or(0).max(1);
            let step = graph.width() / samples.len() as f32;
            let tint = C::from_rgb(127, 191, 212);
            for (i, n) in samples.iter().enumerate() {
                let h = graph.height() * 0.78 * *n as f32 / peak as f32;
                let elapsed = (i as f32 + 0.5) / 24. <= self.time;
                p.rect_filled(
                    box_at(x + step * i as f32, graph.bottom() - h, step - 1., h),
                    1,
                    tint.gamma_multiply(if elapsed { 0.42 } else { 0.22 }),
                );
            }
            if rect.width() >= 752. {
                for i in 0..3 {
                    let h = [5., 12., 8.][i];
                    p.rect_filled(box_at(x + 251. + 5. * i as f32, y + 6. - h, 3., h), 1, tint);
                }
                label(
                    ui,
                    pos2(x + 273., y),
                    Align2::LEFT_CENTER,
                    format!("{} active tracks", count(self.time)),
                    12.5,
                    DIM,
                );
            }
        }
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
    fn reset_camera(&mut self, category: Category) {
        self.camera = category.camera(&self.args);
        self.orbit = false;
        self.controls.fixed_shot = if category == Category::World {
            self.args.fixed_shot
        } else {
            None
        };
    }

    fn toolbar(&mut self, ui: &Ui, stage: Rect, category: Category) -> bool {
        let p = ui.painter();
        let r = ui.max_rect();
        let key = |k| ui.input(|i| i.key_pressed(k));
        let bar = Rect::from_min_max(r.min, pos2(r.right(), stage.top()));
        p.rect_filled(bar, 0, BG);
        let mid = bar.center().y;
        let logo = pos2(r.left() + 29., mid);
        for n in 0..3 {
            let a = logo + vec2(0., n as f32 * 6. - 6.);
            p.add(egui::Shape::line(
                vec![a + vec2(-10., -4.), a + vec2(0., 1.), a + vec2(10., -4.)],
                Stroke::new(2.3, ACCENT),
            ));
        }
        label(
            ui,
            pos2(r.left() + 53., mid),
            Align2::LEFT_CENTER,
            "General VFX",
            19.,
            TEXT,
        );
        for x in [stage.left(), stage.right()] {
            line(ui, pos2(x, mid - 11.), pos2(x, mid + 11.), RULE);
        }
        let views = category.views();
        let numbered = stage.width() >= 508.;
        let width = if numbered { 94. } else { 73. };
        let group = views.len() as f32 * (width + 4.) - 4.;
        let keys = [Key::Num1, Key::Num2, Key::Num3, Key::Num4, Key::Num5];
        let show_label = stage.width() > group + 190.;
        let left = stage.center().x - group * 0.5 + if show_label { 35. } else { 0. };
        if show_label {
            mono(
                ui,
                pos2(left - 16., mid),
                Align2::RIGHT_CENTER,
                "CAMERA",
                11.5,
                DIM,
            );
        }
        for (j, &(mode, name)) in views.iter().enumerate() {
            let title = if numbered {
                format!("{}   {name}", j + 1)
            } else {
                name.to_owned()
            };
            let area = box_at(left + j as f32 * (width + 4.), mid - 15., width, 30.);
            let r = button(ui, area, name, &title, self.camera.focus == mode)
                .on_hover_text(format!("{name} view   [{}]", j + 1));
            if r.clicked() || key(keys[j]) {
                self.camera.focus = mode;
            }
        }
        let full = r.right() - stage.right() > 240.;
        let width = if full { 80. } else { 60. };
        let end = r.right() - if full { 14. } else { 10. };
        let action = |index: f32| box_at(end - width - index * (width + 6.), mid - 15., width, 30.);
        if button(
            ui,
            action(2.),
            "reset",
            if full { "Reset   R" } else { "Reset" },
            false,
        )
        .on_hover_text("Reset camera and zoom   [R]")
        .clicked()
            || key(Key::R)
        {
            self.reset_camera(category);
        }
        if button(
            ui,
            action(0.),
            "export_menu",
            if self.export.busy() {
                "Saving"
            } else {
                "Export"
            },
            true,
        )
        .on_hover_text("Export source assets and Unreal tools   [E]")
        .clicked()
            || key(Key::E)
        {
            self.export.open = !self.export.open;
            ui.ctx().request_repaint();
        }
        button(
            ui,
            action(1.),
            "reload",
            if full { "Reload   F5" } else { "Reload" },
            false,
        )
        .on_hover_text("Reload assets and recompile shaders   [F5]")
        .clicked()
            || key(Key::F5)
    }

    fn paint(&mut self, ui: &mut Ui, gpu: &RenderState) {
        self.export.poll(ui.ctx());
        let swapped = self.poll(ui, gpu);
        // Space is global transport. Consume it before egui can also activate a focused row.
        if ui
            .ctx()
            .input_mut(|i| i.consume_key(egui::Modifiers::NONE, Key::Space))
        {
            self.play = !self.play;
        }
        let category = Category::of(self.engine.effect());
        let current = self.shelves[category as usize].index(&self.engine.effect().id);
        let r = ui.max_rect();
        let wide = r.width() >= 1080.;
        let left = if wide { 226. } else { 202. };
        let right = if wide { 280. } else { 212. };
        let top = 56.;
        let bottom = if r.height() > 665. { 126. } else { 108. };
        let stage = Rect::from_min_max(r.min + vec2(left, top), r.max - vec2(right, bottom));
        let (_, accent) = title_color(&self.engine.effect().id);
        let target = self.library(ui, box_at(r.left(), stage.top(), left, r.height() - top));
        self.layers(
            ui,
            box_at(stage.right(), stage.top(), right, r.height() - top),
        );
        let reload = self.toolbar(ui, stage, category);
        let p = ui.painter();
        if ui.input(|i| i.key_pressed(Key::Escape)) {
            if self.export.open {
                self.export.open = false;
            } else {
                ui.ctx().send_viewport_cmd(egui::ViewportCommand::Close);
            }
        }
        if let Some((id, overlay)) = target {
            self.load(gpu, id, overlay);
        } else if reload && self.pending.is_none() {
            let effect = self.engine.effect();
            self.load(
                gpu,
                effect.id.clone(),
                effect.overlay.as_ref().map(|e| e.id.clone()),
            );
        }
        if self.pending.is_some() {
            ui.ctx().request_repaint();
        }
        let drag = ui
            .interact(stage, ui.id().with("orbit"), Sense::click_and_drag())
            .on_hover_cursor(egui::CursorIcon::Grab);
        if drag.dragged() {
            self.orbit = false;
            let d = drag.drag_delta();
            self.camera.yaw -= d.x * 0.42;
            self.camera.pitch = category.orbit_pitch(self.camera.pitch + d.y * 0.32);
        }
        if drag.double_clicked() {
            self.reset_camera(category);
        }
        if drag.hovered() {
            let wheel = ui.input(|i| i.smooth_scroll_delta.y);
            self.camera.zoom = (self.camera.zoom * (wheel * 0.0025).exp()).clamp(0.42, 3.8);
        }
        let dt = ui.input(|i| i.stable_dt).min(0.08);
        if self.orbit {
            self.camera.yaw = (self.camera.yaw + dt * 30.).rem_euclid(360.);
        }
        if self.play {
            self.time = (self.time + dt * self.speed).rem_euclid(4.);
        }
        if self.play || self.orbit {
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
        let effect = self.engine.effect();
        let origin = stage.min + vec2(21., 23.);
        // Fade under the type so even white flashes leave the shot name legible.
        let mut shade = egui::Mesh::default();
        let mut corner = |x: f32, y: f32, a: u8| {
            shade.colored_vertex(stage.min + vec2(x, y), C::from_black_alpha(a));
        };
        let h = if effect.overlay.is_some() { 130. } else { 100. };
        let w = stage.width().min(405.);
        corner(0., 0., 177);
        corner(w * 0.62, 0., 117);
        corner(w, 0., 0);
        corner(0., h * 0.62, 126);
        corner(w * 0.62, h * 0.62, 78);
        corner(w, h * 0.62, 0);
        corner(0., h, 0);
        corner(w * 0.62, h, 0);
        corner(w, h, 0);
        for i in [0, 1, 3, 4] {
            shade.add_triangle(i, i + 1, i + 3);
            shade.add_triangle(i + 3, i + 1, i + 4);
        }
        p.add(egui::Shape::mesh(shade));
        let category_label = if category == Category::World {
            "WORLD"
        } else {
            "STATE"
        };
        mono(
            ui,
            origin,
            Align2::LEFT_CENTER,
            format!("{category_label}   /   {:02}", current + 1),
            11.5,
            accent,
        );
        let info = &effect.info;
        let size = if stage.width() < 565. { 20. } else { 24. };
        let title = origin + vec2(0., 26.);
        fitted(ui, title, &info.title, size, TEXT, w - 44.);
        if let Some(extra) = &effect.overlay {
            let (name, c) = title_color(&extra.id);
            fitted(
                ui,
                origin + vec2(0., 52.),
                &format!("+ {name}"),
                14.,
                c,
                w - 44.,
            );
        }
        ui.interact(
            box_at(title.x, title.y - size * 0.5, w - 44., size),
            ui.id().with("description"),
            Sense::hover(),
        )
        .on_hover_text(format!("{}\n{}", info.title, info.description));
        if self.pending.is_some() {
            let loading = stage.right_top() + vec2(-60., 26.);
            p.rect_filled(
                Rect::from_center_size(loading, vec2(86., 28.)),
                6,
                C::from_black_alpha(168),
            );
            label(ui, loading, Align2::CENTER_CENTER, "Loading…", 13., TEXT);
        }
        let hint = if wide {
            if self.play {
                "Drag to orbit     /     Scroll to zoom     /     Space to pause"
            } else {
                "Drag to orbit     /     Scroll to zoom     /     Space to play"
            }
        } else {
            "Drag to orbit   /   Scroll to zoom"
        };
        let world = category == Category::World;
        let buttons = if world { 168. } else { 84. };
        let mid = stage.center_bottom() - vec2(buttons * 0.5, 23.);
        let width = if wide { 342. } else { 211. };
        p.rect_filled(
            Rect::from_center_size(mid, vec2(width, 28.)),
            6,
            C::from_black_alpha(153),
        );
        label(ui, mid, Align2::CENTER_CENTER, hint, 12., TEXT);
        let x = mid.x + width * 0.5 + 6.;
        if button(
            ui,
            box_at(x, mid.y - 14., 78., 28.),
            "auto_orbit",
            "Orbit  O",
            self.orbit,
        )
        .on_hover_text("Orbit independently of playback. Drag to stop.   [O]")
        .clicked()
            || ui.input(|i| i.key_pressed(Key::O))
        {
            self.orbit = !self.orbit;
            ui.ctx().request_repaint();
        }
        if world {
            let locked = self.controls.fixed_shot.is_some();
            if button(
                ui,
                box_at(x + 84., mid.y - 14., 78., 28.),
                "pin_shot",
                "Pin  P",
                locked,
            )
            .on_hover_text("Hold the current camera shot while the effect moves.   [P]")
            .clicked()
                || ui.input(|i| i.key_pressed(Key::P))
            {
                self.controls.fixed_shot = (!locked).then_some(self.time);
                ui.ctx().request_repaint();
            }
        }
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
        self.export.show(
            ui.ctx(),
            self.engine.effect(),
            self.controls.placement,
            &self.shelves[category as usize].ids,
            self.pending.is_some(),
        );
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
        "General VFX",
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
    fn world_presets_and_relative_orbit_do_not_carry_over_to_states() -> Result<()> {
        for &(focus, name) in Category::World.views() {
            let args =
                Args::try_parse_from(["generalvfx", "meteor", "--view", &name.to_lowercase()])?;
            assert_eq!(Category::World.camera(&args).focus, focus);
            assert_eq!(Category::States.camera(&args).focus, Focus::Target);
        }
        assert_eq!(Category::World.orbit_pitch(-85.), -78.);
        assert_eq!(Category::World.orbit_pitch(112.), 98.);
        assert_eq!(Category::States.orbit_pitch(-85.), 0.);
        assert_eq!(Category::States.orbit_pitch(112.), 88.);
        let args = Args::try_parse_from(["generalvfx", "meteor", "--pitch", "-25"])?;
        assert_eq!(Category::World.camera(&args).pitch, -25.);
        assert_eq!(Category::States.camera(&args).pitch, 0.);
        Ok(())
    }

    #[test]
    fn selected_row_stays_visible_when_stepping_and_resizing() {
        let mut list = Rows::default();
        for (item, visible, first) in [
            (4, 14, 0),
            (19, 14, 6),
            (19, 10, 10),
            (9, 10, 9),
            (0, 10, 0),
        ] {
            list.reveal(item, visible);
            assert_eq!(list.first, first);
        }
    }

    #[test]
    fn world_layer_counts_include_the_overlay() -> Result<()> {
        let args = Args::try_parse_from(["generalvfx", "meteor", "--overlay", "storm"])?;
        let effect = Effect::compose(&args.root, "meteor", Some("storm"))?;
        let rows = layer_rows(&effect);
        assert_eq!(rows.len(), effect.layer_count() + 1);
        assert_eq!(rows[0].name, "Landscape");
        let tracks: usize = rows[1..]
            .iter()
            .map(|r| r.count.parse::<usize>().unwrap())
            .sum();
        let overlay = effect.overlay.as_ref().unwrap();
        assert_eq!(
            tracks,
            effect.clip.as_ref().unwrap().tracks.len()
                + overlay.clip.as_ref().unwrap().tracks.len()
        );
        assert_eq!(
            rows[effect.info.layers.len() + 1].name,
            overlay.info.layers[0]
        );
        let mut visible = vec![true; effect.layer_count()];
        let primary = &effect.clip.as_ref().unwrap().tracks;
        let extra = &overlay.clip.as_ref().unwrap().tracks;
        for time in [0., 1.7, primary[0].start, primary[0].end, 4.] {
            let expected = primary
                .iter()
                .chain(extra)
                .filter(|track| (track.start..=track.end).contains(&time))
                .count();
            assert_eq!(active_tracks(&rows, &visible, time, 0.), expected);
        }
        let count = primary
            .iter()
            .filter(|track| track.sample(1.7).is_some())
            .count();
        assert_eq!(active_tracks(&rows, &visible, 1.7, 2.), count);
        visible.fill(false);
        assert_eq!(active_tracks(&rows, &visible, 1.7, 0.), 0);
        Ok(())
    }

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
        let args = Args::try_parse_from(["generalvfx", "freezing", "--paused"])?;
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
        let press = |v: &mut Viewer, key: Key| {
            frame(
                v,
                [true, false]
                    .map(|pressed| Event::Key {
                        key,
                        physical_key: Some(key),
                        pressed,
                        repeat: false,
                        modifiers: Default::default(),
                    })
                    .to_vec(),
            );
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
        press(&mut viewer, Key::Space);
        assert!(viewer.play && viewer.controls.enabled[0]);
        press(&mut viewer, Key::Space);
        assert!(!viewer.play && viewer.controls.enabled[0]);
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

        click(&mut viewer, pos2(48., 82.), PointerButton::Primary);
        settle(&mut viewer);
        assert_eq!(viewer.engine.effect().id, "meteor");
        assert!(viewer.engine.effect().overlay.is_none());
        assert!(viewer.error.is_none());
        let frozen = viewer.time;
        let yaw = viewer.camera.yaw;
        press(&mut viewer, Key::O);
        frame(&mut viewer, vec![]);
        assert!(viewer.orbit && viewer.camera.yaw != yaw);
        assert_eq!(viewer.time, frozen);
        press(&mut viewer, Key::P);
        assert_eq!(viewer.controls.fixed_shot, Some(frozen));
        press(&mut viewer, Key::R);
        assert_eq!(viewer.camera.yaw, yaw);
        assert!(!viewer.orbit && viewer.controls.fixed_shot.is_none());
        for (key, focus) in [
            (Key::Num2, Focus::Duel),
            (Key::Num3, Focus::Quarter),
            (Key::Num4, Focus::Caster),
            (Key::Num5, Focus::Track),
            (Key::Num1, Focus::Target),
        ] {
            press(&mut viewer, key);
            assert_eq!(viewer.camera.focus, focus);
        }
        click(&mut viewer, pos2(80., 126.), PointerButton::Secondary);
        settle(&mut viewer);
        assert_eq!(viewer.engine.effect().overlay.as_ref().unwrap().id, "storm");
        assert_eq!(
            viewer.controls.enabled.len(),
            viewer.engine.effect().layer_count()
        );
        press(&mut viewer, Key::Num3);
        press(&mut viewer, Key::F5);
        settle(&mut viewer);
        assert_eq!(viewer.camera.focus, Focus::Quarter);
        viewer.camera.pitch = -45.;
        press(&mut viewer, Key::S);
        settle(&mut viewer);
        assert_eq!(viewer.engine.effect().id, "freezing");
        assert!(viewer.engine.effect().overlay.is_none());
        assert_eq!(viewer.camera.focus, Focus::Target);
        assert_eq!(viewer.camera.pitch, viewer.args.pitch);
        press(&mut viewer, Key::Num3);
        assert_eq!(viewer.camera.focus, Focus::Target);
        Ok(())
    }
}
