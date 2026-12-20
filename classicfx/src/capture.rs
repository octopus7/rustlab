use crate::{
    effect::{Camera, Effect},
    render::Renderer,
};
use anyhow::Result;
use eframe::wgpu;
use skillbook::capture::{Readback, reserve};
use std::{fs::File, io::Write, path::Path};

pub fn run(
    out: &Path,
    size: [u32; 2],
    effect: Effect,
    camera: Camera,
    times: &[f32],
) -> Result<()> {
    let adapter = pollster::block_on(wgpu::Instance::default().request_adapter(
        &wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            ..Default::default()
        },
    ))?;
    let (device, queue) = pollster::block_on(adapter.request_device(&Default::default()))?;
    let mut renderer = Renderer::new(&device, &queue, size);
    let scene = renderer.prepare(&device, &queue, effect);
    let mut staging = Readback::new(&device, size);
    let dir = reserve(out)?;
    let mut manifest = File::create(dir.join("frames.csv"))?;
    writeln!(manifest, "frame,time,yaw,pitch,zoom,width,height")?;
    for (index, &time) in times.iter().enumerate() {
        let encoder = renderer.draw(&device, &queue, &scene, camera, time);
        let image = staging.read(&device, &queue, encoder, renderer.image())?;
        let name = format!("{:04}.png", index + 1);
        image.save(dir.join(&name))?;
        writeln!(
            manifest,
            "{name},{time},{},{},{},{},{}",
            camera.yaw, camera.pitch, camera.zoom, size[0], size[1]
        )?;
    }
    println!(
        "{} | {} frames | {}",
        adapter.get_info().name,
        times.len(),
        dir.display()
    );
    Ok(())
}
