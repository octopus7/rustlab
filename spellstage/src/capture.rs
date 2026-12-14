use crate::{Shot, render::Renderer};
use anyhow::{Context, Result};
use eframe::wgpu as gpu;
use std::{
    fs,
    io::{self, Write},
    path::{Path, PathBuf},
    sync::mpsc,
    time::{Instant, SystemTime, UNIX_EPOCH},
};

pub(super) fn reserve(out: &Path) -> Result<PathBuf> {
    fs::create_dir_all(out)?;
    let stamp = SystemTime::now().duration_since(UNIX_EPOCH)?.as_millis();
    for i in 0.. {
        let name = if i == 0 {
            format!("run-{stamp}")
        } else {
            format!("run-{stamp}-{i}")
        };
        let dest = out.join(name);
        match fs::create_dir(&dest) {
            Ok(()) => {
                fs::write(dest.join(".gitignore"), "*\n")?;
                return Ok(dest);
            }
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e.into()),
        }
    }
    unreachable!()
}

// The archive travels with the executable. Recompiling or editing files
// while a batch renders cannot change the recorded source.
pub(super) fn snapshot(out: &Path) -> Result<()> {
    let root = out.join("sources");
    fs::create_dir_all(root.join("src"))?;
    fs::write(root.join("Cargo.toml"), include_bytes!("../Cargo.toml"))?;
    fs::write(root.join("Cargo.lock"), include_bytes!("../Cargo.lock"))?;
    macro_rules! store {
        ($($name:literal),*)=>{$(fs::write(root.join("src").join($name),include_bytes!($name))?;)*}
    }
    store!(
        "main.rs",
        "mesh.rs",
        "actors.rs",
        "timeline.rs",
        "camera.rs",
        "stage.rs",
        "effects.rs",
        "render.rs",
        "scene.wgsl",
        "finish.wgsl",
        "capture.rs",
        "player.rs",
        "brush.rs",
        "invocation.rs",
        "ward.rs",
        "comet.rs",
        "impact.rs"
    );
    Ok(())
}

pub fn run(out: &Path, size: [u32; 2], shots: &[Shot], save_source: bool) -> Result<PathBuf> {
    let adapter = pollster::block_on(gpu::Instance::default().request_adapter(
        &gpu::RequestAdapterOptions {
            power_preference: gpu::PowerPreference::HighPerformance,
            ..Default::default()
        },
    ))?;
    let (device, queue) = pollster::block_on(adapter.request_device(&Default::default()))?;
    let mut renderer = Renderer::new(&device, &queue, size)?;
    let dir = reserve(out)?;
    if save_source {
        snapshot(&dir)?
    }
    let [width, height] = size;
    let mut staging = Readback::new(&device, size);
    let mut manifest = fs::File::create(dir.join("frames.csv"))?;
    writeln!(
        manifest,
        "frame,time,yaw,pitch,zoom,focus,fixed_camera,width,height"
    )?;
    println!(
        "{} | {} frames | {}",
        adapter.get_info().name,
        shots.len(),
        dir.display()
    );
    let start = Instant::now();
    for (i, shot) in shots.iter().enumerate() {
        let mut encoder = device.create_command_encoder(&Default::default());
        renderer.draw(&device, &queue, &mut encoder, shot.time, shot.camera);
        let image = staging.read(&device, &queue, encoder, renderer.image())?;
        let name = format!("{:04}.png", i + 1);
        image.save(dir.join(&name)).with_context(|| name.clone())?;
        let c = shot.camera;
        writeln!(
            manifest,
            "{name},{},{},{},{},{:?},{},{width},{height}",
            shot.time, c.yaw, c.pitch, c.zoom, c.focus, c.fixed_camera
        )?;
    }
    println!(
        "Saved {} PNGs in {:.3}s",
        shots.len(),
        start.elapsed().as_secs_f64()
    );
    Ok(dir)
}

pub(super) struct Readback {
    staging: gpu::Buffer,
    image: image::RgbaImage,
    stride: u32,
}
impl Readback {
    pub(super) fn new(device: &gpu::Device, [width, height]: [u32; 2]) -> Self {
        let stride = (width * 4).next_multiple_of(gpu::COPY_BYTES_PER_ROW_ALIGNMENT);
        let staging = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("Readback"),
            size: (stride * height) as u64,
            usage: gpu::BufferUsages::COPY_DST | gpu::BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        Self {
            staging,
            image: image::RgbaImage::new(width, height),
            stride,
        }
    }
    pub(super) fn read(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        mut encoder: gpu::CommandEncoder,
        texture: &gpu::Texture,
    ) -> Result<&image::RgbaImage> {
        encoder.copy_texture_to_buffer(
            texture.as_image_copy(),
            gpu::TexelCopyBufferInfo {
                buffer: &self.staging,
                layout: gpu::TexelCopyBufferLayout {
                    bytes_per_row: Some(self.stride),
                    ..Default::default()
                },
            },
            texture.size(),
        );
        let submitted = queue.submit([encoder.finish()]);
        let (tx, rx) = mpsc::channel();
        self.staging
            .slice(..)
            .map_async(gpu::MapMode::Read, move |status| {
                let _ = tx.send(status);
            });
        device.poll(gpu::PollType::Wait {
            submission_index: Some(submitted),
            timeout: None,
        })?;
        rx.recv()??;
        {
            let data = self.staging.slice(..).get_mapped_range()?;
            for (row, src) in self
                .image
                .chunks_exact_mut(texture.width() as usize * 4)
                .zip(data.chunks_exact(self.stride as usize))
            {
                row.copy_from_slice(&src[..row.len()]);
            }
        }
        self.staging.unmap();
        if matches!(
            texture.format(),
            gpu::TextureFormat::Bgra8Unorm | gpu::TextureFormat::Bgra8UnormSrgb
        ) {
            for pixel in self.image.pixels_mut() {
                pixel.0.swap(0, 2);
            }
        }
        Ok(&self.image)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::camera::{Camera, Focus};
    use crate::timeline::DURATION;

    #[test]
    #[ignore = "requires a graphics adapter, no window"]
    fn seek_and_loop_are_pixel_identical_with_padded_rows() -> Result<()> {
        let camera = Camera {
            yaw: -5.,
            pitch: 11.,
            zoom: 1.,
            focus: Focus::Duel,
            fixed_camera: false,
        };
        let times = [0., 1.75, 2.955, 4.413, 5.46, DURATION, 1.75];
        let shots = times.map(|time| Shot { time, camera });
        let size = [767, 431];
        let dest = run(Path::new("captures/progression/replay"), size, &shots, true)?;
        let frames = (1..=times.len())
            .map(|i| image::open(dest.join(format!("{i:04}.png"))).map(|img| img.into_rgba8()))
            .collect::<Result<Vec<_>, _>>()?;
        assert_eq!(frames[0].dimensions(), (size[0], size[1]));
        assert!(frames[0] == frames[5]);
        assert!(frames[1] == frames[6]);
        for pair in frames[..5].windows(2) {
            assert!(pair[0] != pair[1]);
        }
        assert_eq!(
            fs::read(dest.join("sources/src/scene.wgsl"))?,
            include_bytes!("scene.wgsl")
        );
        assert_eq!(
            fs::read_to_string(dest.join("frames.csv"))?.lines().count(),
            1 + times.len()
        );
        Ok(())
    }
}
