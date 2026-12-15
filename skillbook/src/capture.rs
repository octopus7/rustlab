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

pub fn reserve(out: &Path) -> Result<PathBuf> {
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

pub fn run(
    out: &Path,
    size: [u32; 2],
    shots: &[Shot],
    save_source: bool,
    skill: std::sync::Arc<crate::book::Skill>,
) -> Result<PathBuf> {
    let adapter = pollster::block_on(gpu::Instance::default().request_adapter(
        &gpu::RequestAdapterOptions {
            power_preference: gpu::PowerPreference::HighPerformance,
            ..Default::default()
        },
    ))?;
    let (device, queue) = pollster::block_on(adapter.request_device(&Default::default()))?;
    let mut renderer = Renderer::new(&device, &queue, size, skill.clone())?;
    let dir = reserve(out)?;
    if save_source {
        skill.export(&dir.join("code"))?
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

pub struct Readback {
    staging: gpu::Buffer,
    image: image::RgbaImage,
    stride: u32,
}
impl Readback {
    pub fn new(device: &gpu::Device, [width, height]: [u32; 2]) -> Self {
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
    pub fn read(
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
            timeout: Some(std::time::Duration::from_secs(45)),
        })?;
        rx.recv_timeout(std::time::Duration::from_secs(5))??;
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
