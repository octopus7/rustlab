use super::*;
use anyhow::{Context, Result, ensure};
use eframe::egui_wgpu::ScreenDescriptor;
use std::{
    io::Write,
    process::{Command, Stdio},
    sync::mpsc,
};

const COLS: usize = 5;
const ROWS: usize = 4;
pub(super) const PAGE: usize = COLS * ROWS;
const WIDTH: u32 = 1920;
const HEIGHT: u32 = 1080;
const FPS: usize = 30;

pub(super) fn tile(rect: egui::Rect, slot: usize, count: usize) -> egui::Rect {
    let gap = (rect.width() / 240.).round().clamp(2., 10.);
    let step = (rect.size() - egui::Vec2::splat(gap)) / egui::vec2(COLS as f32, ROWS as f32);
    let row = slot / COLS;
    let n = (count - row * COLS).min(COLS);
    let col = (slot % COLS) as f32 + (COLS - n) as f32 * 0.5;
    egui::Rect::from_min_size(
        rect.min + egui::Vec2::splat(gap) + step * egui::vec2(col, row as f32),
        step - egui::Vec2::splat(gap),
    )
}

impl Lab {
    pub(super) fn start_film(&mut self) {
        self.view.film = true;
        self.error = None;
        self.time = 2.;
        self.set_picks(true);
        if self.view.matches.is_empty() {
            self.set_picks(false);
        }
    }
    fn set_picks(&mut self, picks: bool) {
        self.view.filters.recommended = picks;
        self.view.filter(&self.effects, "", None);
    }
    pub(super) fn film_controls(&mut self, ui: &egui::Ui) {
        let pressed = |key| ui.input(|i| i.key_pressed(key));
        if pressed(Key::Escape) {
            ui.ctx().send_viewport_cmd(egui::ViewportCommand::Close);
        }
        if pressed(Key::S) {
            self.set_picks(!self.view.filters.recommended);
            ui.ctx().request_repaint();
        }
        if pressed(Key::Space) {
            self.paused = !self.paused;
        }
        if pressed(Key::ArrowRight) || pressed(Key::PageDown) {
            self.view.step(1);
        }
        if pressed(Key::ArrowLeft) || pressed(Key::PageUp) {
            self.view.step(-1);
        }
    }
}

pub fn encode(
    root: PathBuf,
    effects: Vec<Effect>,
    camera: render::Camera,
    path: &Path,
) -> Result<()> {
    ensure!(
        path.extension()
            .is_some_and(|s| s.eq_ignore_ascii_case("mp4")),
        "expected an .mp4 path"
    );
    ensure!(!path.exists(), "output already exists");
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    let gpu = pollster::block_on(RenderState::create(
        &Default::default(),
        &wgpu::Instance::default(),
        None,
        Default::default(),
    ))?;
    let mut lab = Lab::new(&gpu, root, effects, None, camera);
    lab.start_film();
    lab.paused = true;
    let ctx = egui::Context::default();
    ui::style(&ctx);
    let target = gpu.device.create_texture(&wgpu::TextureDescriptor {
        label: None,
        size: wgpu::Extent3d {
            width: WIDTH,
            height: HEIGHT,
            depth_or_array_layers: 1,
        },
        format: gpu.target_format,
        dimension: wgpu::TextureDimension::D2,
        usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
        mip_level_count: 1,
        sample_count: 1,
        view_formats: &[],
    });
    let buffer = gpu.device.create_buffer(&wgpu::BufferDescriptor {
        label: None,
        size: (WIDTH * HEIGHT * 4) as u64,
        usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
        mapped_at_creation: false,
    });
    let pixel = match gpu.target_format {
        wgpu::TextureFormat::Bgra8Unorm | wgpu::TextureFormat::Bgra8UnormSrgb => "bgra",
        wgpu::TextureFormat::Rgba8Unorm | wgpu::TextureFormat::Rgba8UnormSrgb => "rgba",
        other => anyhow::bail!("unexpected format {other:?}"),
    };
    let mut ff = Command::new("ffmpeg")
        .args([
            "-nostdin",
            "-n",
            "-loglevel",
            "error",
            "-f",
            "rawvideo",
            "-pix_fmt",
            pixel,
            "-s",
            &format!("{WIDTH}x{HEIGHT}"),
            "-r",
            &FPS.to_string(),
            "-i",
            "pipe:0",
            "-an",
            "-c:v",
            "libx264",
            "-preset",
            "fast",
            "-crf",
            "15",
            "-vf",
            "scale=out_color_matrix=bt709",
            "-colorspace",
            "bt709",
            "-color_primaries",
            "bt709",
            "-color_trc",
            "bt709",
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
        ])
        .arg(path)
        .stdin(Stdio::piped())
        .spawn()
        .context("FFmpeg is required on PATH")?;
    let mut pipe = ff.stdin.take().unwrap();
    let result = (|| -> Result<()> {
        let mut index = 0;
        for (picks, frames) in [(true, FPS), (false, FPS / 2)] {
            lab.set_picks(picks);
            let pages = lab.view.matches.len().div_ceil(PAGE);
            for page in 0..pages {
                lab.view.cursor = page * PAGE;
                println!(
                    "{} {}/{} @ frame {index}",
                    if picks { "Picks" } else { "All" },
                    page + 1,
                    pages
                );
                for _ in 0..frames {
                    lab.time = 2. + index as f32 / FPS as f32;
                    let input = egui::RawInput {
                        screen_rect: Some(egui::Rect::from_min_size(
                            egui::Pos2::ZERO,
                            egui::vec2(WIDTH as f32, HEIGHT as f32),
                        )),
                        time: Some(index as f64 / FPS as f64),
                        ..Default::default()
                    };
                    let output = ctx.run_ui(input, |ui| lab.paint(ui, &gpu));
                    write_frame(&gpu, &ctx, output, &target, &buffer, &mut pipe)?;
                    for preview in lab.previews.values() {
                        if let Err(err) = preview {
                            anyhow::bail!("{err}");
                        }
                    }
                    index += 1;
                }
            }
        }
        Ok(())
    })();
    drop(pipe);
    let status = ff.wait()?;
    result?;
    ensure!(status.success(), "FFmpeg failed with {status}");
    Ok(())
}

fn write_frame(
    gpu: &RenderState,
    ctx: &egui::Context,
    output: egui::FullOutput,
    target: &wgpu::Texture,
    buffer: &wgpu::Buffer,
    pipe: &mut impl Write,
) -> Result<()> {
    let screen = ScreenDescriptor {
        size_in_pixels: [WIDTH, HEIGHT],
        pixels_per_point: output.pixels_per_point,
    };
    let jobs = ctx.tessellate(output.shapes, output.pixels_per_point);
    let device = &gpu.device;
    let queue = &gpu.queue;
    let mut encoder = device.create_command_encoder(&Default::default());
    {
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
    }
    encoder.copy_texture_to_buffer(
        target.as_image_copy(),
        wgpu::TexelCopyBufferInfo {
            buffer,
            layout: wgpu::TexelCopyBufferLayout {
                bytes_per_row: Some(WIDTH * 4),
                ..Default::default()
            },
        },
        target.size(),
    );
    let submission = queue.submit([encoder.finish()]);
    let (tx, rx) = mpsc::channel();
    buffer.slice(..).map_async(wgpu::MapMode::Read, move |r| {
        let _ = tx.send(r);
    });
    device.poll(wgpu::PollType::Wait {
        submission_index: Some(submission),
        timeout: None,
    })?;
    rx.recv()??;
    pipe.write_all(&buffer.slice(..).get_mapped_range()?)?;
    buffer.unmap();
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn full_and_partial_pages_stay_centered_and_disjoint() {
        let rect = egui::Rect::from_min_size(egui::Pos2::ZERO, egui::vec2(1920., 1080.));
        for count in 1..=PAGE {
            let tiles: Vec<_> = (0..count).map(|slot| tile(rect, slot, count)).collect();
            for (i, t) in tiles.iter().enumerate() {
                assert!(rect.contains_rect(*t));
                assert!(tiles[..i].iter().all(|other| !t.intersects(*other)));
            }
            for row in tiles.chunks(COLS) {
                assert!((row[0].left() + row.last().unwrap().right() - rect.width()).abs() < 0.01);
            }
        }
    }

    #[test]
    fn film_pages_cover_all_effects_once() {
        let mut view = Browser::new(717, None);
        view.film = true;
        let mut seen = Vec::new();
        for _ in 0..36 {
            seen.extend_from_slice(view.visible());
            view.step(1);
        }
        assert_eq!(seen, (0..717).collect::<Vec<_>>());
        assert_eq!(view.cursor, 0);
    }
}
