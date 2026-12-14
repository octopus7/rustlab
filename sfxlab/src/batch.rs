use crate::{catalog::Effect, render};
use anyhow::{Result, ensure};
use eframe::wgpu;
use std::{
    fs, io,
    path::{Path, PathBuf},
    sync::atomic::{AtomicUsize, Ordering},
    thread,
    time::{Instant, SystemTime, UNIX_EPOCH},
};

fn reserve_run(out: &Path) -> Result<PathBuf> {
    fs::create_dir_all(out)?;
    let stamp = SystemTime::now().duration_since(UNIX_EPOCH)?.as_millis();
    let pid = std::process::id();
    for n in 0.. {
        let dir = out.join(format!("run-{stamp}-{pid}-{n}"));
        match fs::create_dir(&dir) {
            Ok(()) => {
                // Keep ad-hoc runs out of Git even when --capture points outside captures/.
                fs::write(dir.join(".gitignore"), "*\n")?;
                return Ok(dir);
            }
            Err(err) if err.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(err) => return Err(err.into()),
        }
    }
    unreachable!()
}

pub fn capture(
    effects: &[Effect],
    out: &Path,
    time: f32,
    jobs: usize,
    camera: render::Camera,
) -> Result<()> {
    let start = Instant::now();
    let adapter =
        pollster::block_on(wgpu::Instance::default().request_adapter(&Default::default()))?;
    let adapter_name = adapter.get_info().name;
    let (device, queue) = pollster::block_on(adapter.request_device(&Default::default()))?;
    let noise = render::Noise::new(&device, &queue);
    let dir = reserve_run(out)?;
    let jobs = jobs.min(effects.len());
    println!("{}  |  {jobs} workers  |  {}", adapter_name, dir.display());

    // A worker owns its pipeline, uniforms, texture, readback and destination.
    // The shared GPU queue accepts independent command buffers from all workers.
    let next = AtomicUsize::new(0);
    let mut results = thread::scope(|scope| {
        let handles: Vec<_> = (0..jobs)
            .map(|_| {
                scope.spawn(|| {
                    let mut completed = Vec::new();
                    loop {
                        let i = next.fetch_add(1, Ordering::Relaxed);
                        let Some(effect) = effects.get(i) else { break };
                        let now = Instant::now();
                        let path = dir.join(format!("{}.png", effect.id));
                        let result = render::still(&device, &queue, &noise, effect, time, camera)
                            .and_then(|img| Ok(img.save(path)?));
                        completed.push((i, now.elapsed(), result));
                    }
                    completed
                })
            })
            .collect();
        handles
            .into_iter()
            .flat_map(|h| h.join().expect("capture worker"))
            .collect::<Vec<_>>()
    });

    results.sort_by_key(|r| r.0);
    let mut report = format!(
        "# SFX Lab · 480×480\n\n{adapter_name} · {jobs} workers · t = {time} s · {:.1} ms elapsed\n\nYaw {}° · Pitch {}° · Zoom {}×\n\n",
        start.elapsed().as_secs_f64() * 1000.0,
        camera.yaw,
        camera.pitch,
        camera.zoom
    );
    let mut failures = 0;
    for (i, elapsed, result) in results {
        let id = &effects[i].id;
        let ms = elapsed.as_secs_f64() * 1000.0;
        report.push_str(&format!("## {id} · {ms:.1} ms\n\n"));
        if let Err(err) = result {
            failures += 1;
            eprintln!("{id}: {err:#}");
            fs::write(dir.join(format!("{id}.txt")), format!("{err:#}"))?;
            report.push_str(&format!("[Error]({id}.txt)\n\n"));
        } else {
            println!("{id}.png  {ms:.1} ms");
            report.push_str(&format!("![{id}]({id}.png)\n\n"));
        }
    }
    fs::write(dir.join("report.md"), report)?;
    ensure!(
        failures == 0,
        "{failures} capture(s) failed, see {}",
        dir.display()
    );
    Ok(())
}
