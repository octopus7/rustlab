mod demo;

use super::{Player, RenderState};
use crate::{
    effect::{Camera, Effect, Settings},
    effects::Kind,
    render::{Renderer, Scene},
};
use anyhow::{Result, ensure};
use eframe::{
    egui::{self, Align2, Color32 as Color, FontFamily, FontId, Rect, Sense, Ui, vec2},
    wgpu,
};
use std::{
    fs::File,
    io::{BufWriter, Write},
    path::Path,
};

struct Panel {
    kind: Kind,
    accent: Color,
    sliders: [(&'static str, &'static str); 3],
}

const PANELS: [Panel; 9] = [
    Panel {
        kind: Kind::CrescentSlash,
        accent: Color::from_rgb(198, 145, 255),
        sliders: [
            ("arc", "Sweep"),
            ("width", "Blade width"),
            ("sparks", "Sparks"),
        ],
    },
    Panel {
        kind: Kind::ChainLightning,
        accent: Color::from_rgb(111, 196, 255),
        sliders: [
            ("strands", "Main bolts"),
            ("branches", "Branches"),
            ("arc_width", "Thickness"),
        ],
    },
    Panel {
        kind: Kind::HealingLight,
        accent: Color::from_rgb(85, 224, 169),
        sliders: [
            ("leaves", "Leaves"),
            ("leaf_size", "Leaf size"),
            ("gold_share", "Gold leaves"),
        ],
    },
    Panel {
        kind: Kind::Fireball,
        accent: Color::from_rgb(255, 147, 79),
        sliders: [
            ("core_heat", "Core heat"),
            ("radius", "Radius"),
            ("trail_length", "Trail length"),
        ],
    },
    Panel {
        kind: Kind::ImpactFlash,
        accent: Color::from_rgb(255, 210, 102),
        sliders: [
            ("sparks", "Sparks"),
            ("spread_angle", "Spread"),
            ("launch_speed", "Speed"),
        ],
    },
    Panel {
        kind: Kind::GroundSlam,
        accent: Color::from_rgb(255, 142, 112),
        sliders: [
            ("wave_speed", "Wave speed"),
            ("cracks", "Cracks"),
            ("rock_height", "Rock height"),
        ],
    },
    Panel {
        kind: Kind::Whirlwind,
        accent: Color::from_rgb(121, 227, 224),
        sliders: [
            ("spin", "Spin"),
            ("top_ratio", "Top / base"),
            ("spirals", "Spirals"),
        ],
    },
    Panel {
        kind: Kind::IceSpikes,
        accent: Color::from_rgb(152, 205, 255),
        sliders: [
            ("crystals", "Crystals"),
            ("spacing", "Spacing"),
            ("spawn_delay", "Delay"),
        ],
    },
    Panel {
        kind: Kind::PoisonMist,
        accent: Color::from_rgb(196, 232, 95),
        sliders: [
            ("spread_speed", "Spread"),
            ("smoke_height", "Height"),
            ("wind_speed", "Wind"),
        ],
    },
];

// Keep the original four panels together at the top left of the larger view.
const QUAD: [usize; 4] = [0, 1, 2, 3];
const NINE: [usize; 9] = [0, 1, 4, 2, 3, 5, 6, 7, 8];

pub(super) fn validate(effects: &[Effect], side: usize) -> Result<()> {
    for panel in &PANELS[..side * side] {
        ensure!(
            effects.iter().any(|fx| fx.settings.kind == panel.kind),
            "grid requires the {:?} effect",
            panel.kind
        );
    }
    Ok(())
}

pub(super) fn fonts(ctx: &egui::Context) {
    let mut fonts = egui::FontDefinitions::default();
    let mut family = fonts.families[&FontFamily::Proportional].clone();
    if let Ok(data) = std::fs::read("C:/Windows/Fonts/seguisb.ttf") {
        fonts
            .font_data
            .insert("semibold".into(), egui::FontData::from_owned(data).into());
        family.insert(0, "semibold".into());
    }
    fonts
        .families
        .insert(FontFamily::Name("grid".into()), family);
    ctx.set_fonts(fonts);
}

fn font(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("grid".into()))
}

fn display(key: &str, value: f32) -> String {
    match key {
        "arc" | "spread_angle" => format!("{value:.0}°"),
        "core_heat" => format!("{:.0}%", 100. * value),
        "gold_share" => format!("{value:.0}%"),
        "arc_width" => format!("{value:.2}×"),
        "top_ratio" => format!("{value:.1}×"),
        "spin" => format!("{value:.0}°/s"),
        "spawn_delay" => format!("{:.0} ms", 1000. * value),
        "launch_speed" => format!("{value:.1} m/s"),
        "wave_speed" | "spread_speed" | "wind_speed" => format!("{value:.2} m/s"),
        "width" | "radius" | "leaf_size" | "trail_length" | "spacing" | "rock_height"
        | "smoke_height" => format!("{value:.2} m"),
        _ => format!("{value:.0}"),
    }
}

impl Panel {
    fn controls(&self, ui: &Ui, rect: Rect, fx: &mut Settings, scale: f32, demo_time: Option<f32>) {
        let p = ui.painter().with_clip_rect(rect);
        p.rect_filled(rect, 0, Color::from_rgb(13, 19, 30));
        p.line_segment(
            [rect.left_top(), rect.right_top()],
            (scale, Color::from_rgb(37, 48, 65)),
        );
        let gap = 48. * scale;
        let width = (rect.width() - 64. * scale - 2. * gap) / 3.;
        for (i, (key, label)) in self.sliders.into_iter().enumerate() {
            let c = fx
                .kind
                .controls()
                .iter()
                .find(|c| c.key == key)
                .expect("known control");
            let start = rect.left_top() + vec2(32. * scale + (width + gap) * i as f32, 34. * scale);
            let rail = Rect::from_min_size(start + vec2(0., 34. * scale), vec2(width, 6. * scale));
            let hit = ui
                .interact(
                    rail.expand2(vec2(8., 17.) * scale),
                    ui.id().with((fx.title.as_str(), key)),
                    Sense::click_and_drag(),
                )
                .on_hover_cursor(egui::CursorIcon::PointingHand);
            let value = fx.params.get_mut(key).expect("validated control");
            if let Some(t) = demo_time {
                *value = demo::value(fx.kind, c, fx.defaults[key], t);
            } else if hit.double_clicked() {
                *value = fx.defaults[key];
            } else if hit.is_pointer_button_down_on()
                && let Some(pos) = hit.interact_pointer_pos()
            {
                let t = ((pos.x - rail.left()) / width).clamp(0., 1.);
                *value = c.snap(c.min + t * (c.max - c.min));
            }
            let t = (*value - c.min) / (c.max - c.min);
            let knob = rail.left_center() + vec2(t * width, 0.);
            let size = (22. * scale).max(8.);
            p.text(
                start,
                Align2::LEFT_CENTER,
                label,
                font(size),
                Color::from_rgb(212, 222, 237),
            );
            p.text(
                start + vec2(width, 0.),
                Align2::RIGHT_CENTER,
                display(key, *value),
                font(size),
                self.accent,
            );
            let stroke = 6. * scale;
            p.line_segment(
                [rail.left_center(), rail.right_center()],
                (stroke, Color::from_rgb(44, 56, 75)),
            );
            p.line_segment([rail.left_center(), knob], (stroke, self.accent));
            if hit.hovered()
                || hit.dragged()
                || demo_time.is_some_and(|t| t > 0. && t < demo::SECONDS)
            {
                p.circle_filled(knob, 18. * scale, self.accent.gamma_multiply(0.22));
            }
            p.circle_filled(knob, 10. * scale, self.accent);
            p.circle_filled(knob, 5.5 * scale, Color::WHITE);
        }
    }

    fn header(&self, ui: &Ui, rect: Rect, title: &str, enabled: &mut bool, scale: f32) -> bool {
        let p = ui.painter().with_clip_rect(rect);
        let center = rect.right_top() + vec2(-52., 44.) * scale;
        let button = Rect::from_center_size(center, vec2(52., 44.) * scale);
        let toggle = ui
            .interact(button, ui.id().with(("floor", title)), Sense::click())
            .on_hover_cursor(egui::CursorIcon::PointingHand)
            .on_hover_text("Toggle ground grid");
        if toggle.clicked() {
            *enabled = !*enabled;
        }
        let ink = if *enabled {
            self.accent
        } else {
            Color::from_rgb(141, 154, 175)
        };
        p.rect_filled(
            button,
            7.,
            ink.gamma_multiply(if toggle.hovered() { 0.27 } else { 0.13 }),
        );
        let point = |x, y| center + vec2(x, y) * scale;
        for sign in [-1., 1.] {
            let y = sign * 4.;
            let span = 13. + sign * 1.5;
            p.line_segment([point(-span, y), point(span, y)], (2.3 * scale, ink));
            p.line_segment(
                [point(3. * sign, -10.), point(7. * sign, 10.)],
                (2.3 * scale, ink),
            );
        }
        let pos = rect.left_top() + vec2(32., 44.) * scale;
        p.rect_filled(
            Rect::from_center_size(pos, vec2(5., 27.) * scale),
            2.,
            self.accent,
        );
        let title_rect = p.text(
            pos + vec2(17., -1.) * scale,
            Align2::LEFT_CENTER,
            title,
            font(29. * scale),
            Color::from_rgb(240, 245, 255),
        );
        ui.interact(
            title_rect.expand(5.),
            ui.id().with(("open", title)),
            Sense::click(),
        )
        .on_hover_cursor(egui::CursorIcon::PointingHand)
        .on_hover_text("Open full viewport")
        .clicked()
    }
}

pub(super) struct Grid {
    pub active: bool,
    pub side: usize,
    demo: bool,
    indices: Vec<usize>,
    floors: [bool; 9],
    output: Option<(wgpu::Texture, egui::TextureId)>,
}

impl Grid {
    fn order(&self) -> &'static [usize] {
        if self.side == 3 { &NINE } else { &QUAD }
    }

    pub fn has_nine(&self) -> bool {
        self.indices.len() == NINE.len()
    }

    pub fn new(scenes: &[Scene]) -> Option<Self> {
        let indices: Vec<_> = PANELS
            .iter()
            .map_while(|panel| scenes.iter().position(|s| s.settings.kind == panel.kind))
            .collect();
        if indices.len() < QUAD.len() {
            return None;
        }
        Some(Self {
            active: false,
            side: 2,
            demo: false,
            indices,
            floors: [true; 9],
            output: None,
        })
    }

    // Only the resolved colour images need to coexist. Reuse the HDR, depth,
    // multisampling and bloom targets for each view in turn.
    fn output(&mut self, gpu: &RenderState, image: &wgpu::Texture) {
        let size = wgpu::Extent3d {
            width: image.width() * self.side as u32,
            height: image.height() * self.side as u32,
            depth_or_array_layers: 1,
        };
        if self
            .output
            .as_ref()
            .is_some_and(|(texture, _)| texture.size() == size)
        {
            return;
        }
        let texture = gpu.device.create_texture(&wgpu::TextureDescriptor {
            label: Some("ClassicFX comparison"),
            size,
            format: image.format(),
            dimension: wgpu::TextureDimension::D2,
            usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
            mip_level_count: 1,
            sample_count: 1,
            view_formats: &[],
        });
        let view = texture.create_view(&Default::default());
        let mut painter = gpu.renderer.write();
        let id = if let Some((_, id)) = self.output.take() {
            painter.update_egui_texture_from_wgpu_texture(
                &gpu.device,
                &view,
                wgpu::FilterMode::Linear,
                id,
            );
            id
        } else {
            painter.register_native_texture(&gpu.device, &view, wgpu::FilterMode::Linear)
        };
        self.output = Some((texture, id));
    }

    pub fn draw(
        &mut self,
        ui: &Ui,
        gpu: &RenderState,
        renderer: &mut Renderer,
        scenes: &mut [Scene],
        camera: Camera,
        time: f32,
    ) -> Option<usize> {
        let full = ui.max_rect();
        let side = self.side;
        let order = self.order();
        let fraction = 1. / side as f32;
        let tile = full.size() * fraction;
        let scale = (tile.x / 960.).min(tile.y / 540.);
        let stage = tile - vec2(0., 102. * scale);
        let pixels = stage * ui.ctx().pixels_per_point();
        renderer.resize(
            &gpu.device,
            [pixels.x, pixels.y].map(|v| v.round().max(1.) as u32),
        );
        self.output(gpu, renderer.image());
        let (output, id) = self.output.as_ref().unwrap();
        let mut selected = None;
        for (slot, &i) in order.iter().enumerate() {
            let panel = &PANELS[i];
            let corner = vec2((slot % side) as f32, (slot / side) as f32);
            let rect = Rect::from_min_size(full.min + tile * corner, tile);
            let area = Rect::from_min_size(rect.min, stage);
            let uv = Rect::from_min_size((corner * fraction).to_pos2(), vec2(fraction, fraction));
            ui.painter().image(*id, area, uv, Color::WHITE);
            let index = self.indices[i];
            let scene = &mut scenes[index];
            if panel.header(ui, area, &scene.settings.title, &mut self.floors[i], scale) {
                selected = Some(index);
            }
            let previous = scene
                .settings
                .params
                .get("spin")
                .copied()
                .unwrap_or_default();
            panel.controls(
                ui,
                Rect::from_min_max(area.left_bottom(), rect.max),
                &mut scene.settings,
                scale,
                self.demo.then_some(time),
            );
            let camera = Camera {
                floor: self.floors[i],
                ..camera
            };
            let sample = if self.demo {
                demo::sample(panel.kind, time)
            } else {
                time
            };
            scene.settings.anchor_spin(previous, sample);
            let mut encoder = renderer.draw(&gpu.device, &gpu.queue, scene, camera, sample);
            let image = renderer.image();
            let mut dest = output.as_image_copy();
            dest.origin.x = image.width() * (slot % side) as u32;
            dest.origin.y = image.height() * (slot / side) as u32;
            encoder.copy_texture_to_texture(image.as_image_copy(), dest, image.size());
            gpu.queue.submit([encoder.finish()]);
        }
        let line = (2. * scale, Color::from_rgb(36, 47, 65));
        for i in 1..side {
            let x = vec2(i as f32 * tile.x, 0.);
            let y = vec2(0., i as f32 * tile.y);
            ui.painter()
                .line_segment([full.left_top() + x, full.left_bottom() + x], line);
            ui.painter()
                .line_segment([full.left_top() + y, full.right_top() + y], line);
        }
        selected
    }
}

pub(super) fn capture(
    out: &Path,
    size: [u32; 2],
    effects: Vec<Effect>,
    camera: Camera,
    times: &[f32],
    demo: bool,
    side: usize,
) -> Result<()> {
    let gpu = pollster::block_on(RenderState::create(
        &Default::default(),
        &wgpu::Instance::default(),
        None,
        Default::default(),
    ))?;
    let ctx = egui::Context::default();
    fonts(&ctx);
    let mut player = Player::new(&gpu, effects, 0, camera, 0., true);
    let grid = player.grid.as_mut().expect("validated grid");
    grid.active = true;
    grid.side = side;
    grid.demo = demo;
    let demo_times;
    let times = if demo {
        demo_times = (0..demo::FRAMES)
            .map(|frame| frame as f32 / demo::FPS)
            .collect::<Vec<_>>();
        demo_times.as_slice()
    } else {
        times
    };
    let dir = skillbook::capture::reserve(out)?;
    let mut manifest = BufWriter::new(File::create(dir.join("frames.csv"))?);
    write!(manifest, "frame,time")?;
    for &i in grid.order() {
        let panel = &PANELS[i];
        write!(manifest, ",{:?}.time", panel.kind)?;
        for (key, _) in panel.sliders {
            write!(manifest, ",{:?}.{key}", panel.kind)?;
        }
    }
    writeln!(manifest)?;
    for (i, &time) in times.iter().enumerate() {
        player.time = time;
        let input = egui::RawInput {
            screen_rect: Some(Rect::from_min_size(
                egui::Pos2::ZERO,
                vec2(size[0] as f32, size[1] as f32),
            )),
            ..Default::default()
        };
        let output = ctx.run_ui(input, |ui| player.paint(ui, &gpu));
        let name = format!("{:04}.png", i + 1);
        skillbook::player::screenshot(&gpu, &ctx, output, size, &dir.join(&name))?;
        write!(manifest, "{name},{time}")?;
        let grid = player.grid.as_ref().unwrap();
        for &panel in grid.order() {
            let fx = &player.scenes[grid.indices[panel]].settings;
            let sample = if demo {
                demo::sample(fx.kind, time)
            } else {
                time
            };
            write!(manifest, ",{}", sample.rem_euclid(fx.duration))?;
            for (key, _) in PANELS[panel].sliders {
                write!(manifest, ",{:.2}", fx.param(key))?;
            }
        }
        writeln!(manifest)?;
        if demo && (i + 1) % 180 == 0 {
            println!("{} / {} frames", i + 1, times.len());
        }
    }
    manifest.flush()?;
    println!("{} frames | {}", times.len(), dir.display());
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;
    use egui::{Event, pos2};

    #[test]
    #[ignore = "requires a graphics adapter, no window"]
    fn independent_controls_and_floor() -> Result<()> {
        let _guard = crate::player::GPU_TEST.lock().unwrap();
        let gpu = pollster::block_on(RenderState::create(
            &Default::default(),
            &wgpu::Instance::default(),
            None,
            Default::default(),
        ))?;
        let args = crate::Args::try_parse_from(["classicfx", "--grid"])?;
        let effects = crate::effect::discover(&args.root)?
            .iter()
            .map(|id| Effect::load(&args.root.join(id)))
            .collect::<Result<Vec<_>>>()?;
        validate(&effects, 3)?;
        let ctx = egui::Context::default();
        fonts(&ctx);
        let mut player = Player::new(&gpu, effects, 0, args.camera, 0., true);
        let frame = |player: &mut Player, events| {
            ctx.run_ui(
                egui::RawInput {
                    screen_rect: Some(Rect::from_min_size(egui::Pos2::ZERO, vec2(1920., 1080.))),
                    events,
                    ..Default::default()
                },
                |ui| player.paint(ui, &gpu),
            )
            .drop_without_applying_deltas();
        };
        let click = |player: &mut Player, x, y| {
            let pos = pos2(x, y);
            for pressed in [true, false] {
                frame(
                    player,
                    vec![
                        Event::PointerMoved(pos),
                        Event::PointerButton {
                            pos,
                            pressed,
                            button: egui::PointerButton::Primary,
                            modifiers: Default::default(),
                        },
                    ],
                );
            }
            frame(player, vec![]);
        };
        frame(&mut player, vec![]);
        click(&mut player, 1762., 28.);
        assert_eq!(player.grid.as_ref().unwrap().side, 2);
        click(&mut player, 100., 44.);
        click(&mut player, 1688., 28.);
        let grid = player.grid.as_ref().unwrap();
        assert!(grid.active);
        assert_eq!(grid.side, 3);
        let indices = grid.indices.clone();
        let snapshot = |player: &Player| {
            indices
                .iter()
                .map(|&i| player.scenes[i].settings.params.clone())
                .collect::<Vec<_>>()
        };
        let mut expected = snapshot(&player);
        let mut floors = [true; 9];
        for (slot, i) in NINE.into_iter().enumerate() {
            let panel = &PANELS[i];
            let x = (slot % 3) as f32 * 640.;
            let y = (slot / 3) as f32 * 360.;
            click(&mut player, x + 605., y + 29.);
            floors[i] = false;
            assert_eq!(player.grid.as_ref().unwrap().floors, floors);
            for (j, (key, _)) in panel.sliders.iter().enumerate() {
                let c = panel
                    .kind
                    .controls()
                    .iter()
                    .find(|c| c.key == *key)
                    .unwrap();
                click(&mut player, x + 20. + j as f32 * (1888. / 9.), y + 339.);
                expected[i].insert(key.to_string(), c.min);
                assert_eq!(snapshot(&player), expected);
            }
        }
        click(&mut player, 700., 389.);
        assert!(!player.grid.as_ref().unwrap().active);
        assert_eq!(player.selected, indices[3]);
        assert_eq!(player.time, 0.);
        assert_eq!(snapshot(&player), expected);
        Ok(())
    }
}
