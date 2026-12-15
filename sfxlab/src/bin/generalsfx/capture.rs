use crate::{
    Args,
    data::Effect,
    engine::{Controls, Engine},
};
use anyhow::{Context, Result};
use eframe::wgpu;
use skillbook::{camera::Camera, capture::Readback};
use std::{
    fs,
    io::{LineWriter, Write},
    path::{Path, PathBuf},
    time::Instant,
};

pub type Gpu = (wgpu::Device, wgpu::Queue);

pub struct Session {
    device: wgpu::Device,
    queue: wgpu::Queue,
    engine: Engine,
    readback: Readback,
    camera: Camera,
    controls: Controls,
    dir: PathBuf,
    log: LineWriter<fs::File>,
    started: Instant,
    times: Vec<f32>,
    frame: usize,
}

impl Session {
    pub fn new(args: &Args, dir: &Path, gpu: &mut Option<Gpu>) -> Result<Self> {
        let started = Instant::now();
        args.validate()?;
        let id = args
            .id
            .as_deref()
            .context("Capture requires an effect ID")?;
        let times = if args.frames == 1 {
            args.time.clone()
        } else {
            (0..args.frames)
                .map(|i| args.time[0] + i as f32 / args.fps)
                .collect()
        };
        let effect = Effect::compose(&args.root, id, args.overlay.as_deref())?;
        let controls = args.controls(&effect)?;
        if gpu.is_none() {
            let adapter = pollster::block_on(wgpu::Instance::default().request_adapter(
                &wgpu::RequestAdapterOptions {
                    power_preference: wgpu::PowerPreference::HighPerformance,
                    ..Default::default()
                },
            ))?;
            *gpu = Some(pollster::block_on(
                adapter.request_device(&Default::default()),
            )?);
        }
        let (device, queue) = gpu.as_ref().unwrap().clone();
        let size = [args.width, args.height];
        let engine = Engine::new(&device, &queue, size, effect)?;
        let readback = Readback::new(&device, size);
        let mut log = LineWriter::new(fs::File::create(dir.join("frames.csv"))?);
        writeln!(
            log,
            "frame,time,yaw,pitch,zoom,focus,fixed_camera,width,height,frame_ms,elapsed_ms"
        )?;
        Ok(Self {
            device,
            queue,
            engine,
            readback,
            camera: args.camera(),
            controls,
            dir: dir.to_owned(),
            log,
            started,
            times,
            frame: 0,
        })
    }

    /// Publish one complete frame before yielding to the next capture job.
    pub fn step(&mut self) -> Result<bool> {
        let Some(&t) = self.times.get(self.frame) else {
            return Ok(true);
        };
        let begin = Instant::now();
        let c = self.camera;
        let mut encoder = self.device.create_command_encoder(&Default::default());
        self.engine.draw(
            &self.device,
            &self.queue,
            &mut encoder,
            t,
            c,
            &self.controls,
        );
        let image = self
            .readback
            .read(&self.device, &self.queue, encoder, self.engine.image())?;
        let name = format!("{:04}.png", self.frame + 1);
        let tmp = self.dir.join(format!("{name}.tmp"));
        image
            .save_with_format(&tmp, image::ImageFormat::Png)
            .with_context(|| format!("Encoding {name}"))?;
        fs::rename(tmp, self.dir.join(&name)).with_context(|| format!("Publishing {name}"))?;
        writeln!(
            self.log,
            "{name},{t},{},{},{},{:?},{},{},{},{:.3},{:.3}",
            c.yaw,
            c.pitch,
            c.zoom,
            c.focus,
            c.fixed_camera,
            image.width(),
            image.height(),
            begin.elapsed().as_secs_f64() * 1000.0,
            self.started.elapsed().as_secs_f64() * 1000.0,
        )?;
        self.frame += 1;
        Ok(self.frame == self.times.len())
    }
}
