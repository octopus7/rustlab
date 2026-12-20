use crate::{catalog::Effect, render, shots::Shot};
use anyhow::{Context, Result, ensure};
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

fn png_name(id: &str, index: usize, count: usize) -> String {
    if count == 1 {
        format!("{id}.png")
    } else {
        format!("{id}/{:04}.png", index + 1)
    }
}

pub fn capture(
    effects: &[Effect],
    out: &Path,
    shots: &[Shot],
    jobs: usize,
    save_source: bool,
) -> Result<()> {
    let start = Instant::now();
    let adapter =
        pollster::block_on(wgpu::Instance::default().request_adapter(&Default::default()))?;
    let adapter_name = adapter.get_info().name;
    let (device, queue) = pollster::block_on(adapter.request_device(&Default::default()))?;
    let noise = render::Noise::new(&device, &queue);
    let dir = reserve_run(out)?;
    let jobs = jobs.min(effects.len());
    println!(
        "{adapter_name}  |  {jobs} workers  |  {} effects x {} shots  |  {}",
        effects.len(),
        shots.len(),
        dir.display()
    );

    let render_effect = |effect: &Effect, target: &mut render::CaptureTarget<'_>| -> Result<()> {
        let source = effect.source()?;
        if save_source {
            effect.archive(&dir, &source)?;
        }
        let scene = render::Scene::compile_source(&device, &noise, effect, &source)?;
        if shots.len() > 1 {
            fs::create_dir(dir.join(&effect.id))?;
        }
        for (index, shot) in shots.iter().enumerate() {
            let name = png_name(&effect.id, index, shots.len());
            target
                .render(&scene, shot.time, shot.camera)
                .with_context(|| name.clone())?;
            target.image.save(dir.join(&name)).with_context(|| name)?;
        }
        Ok(())
    };

    // A worker owns its pipeline, uniforms, texture, readback and destination.
    // The shared GPU queue accepts independent command buffers from all workers.
    let next = AtomicUsize::new(0);
    let mut results = thread::scope(|scope| {
        let handles: Vec<_> = (0..jobs)
            .map(|_| {
                scope.spawn(|| {
                    let mut completed = Vec::new();
                    let mut target = render::CaptureTarget::new(&device, &queue);
                    loop {
                        let i = next.fetch_add(1, Ordering::Relaxed);
                        let Some(effect) = effects.get(i) else { break };
                        let now = Instant::now();
                        let result = render_effect(effect, &mut target);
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
        "# VFX Lab · 480×480\n\n{adapter_name} · {jobs} workers · {} shots per effect · {:.1} ms elapsed\n\n",
        shots.len(),
        start.elapsed().as_secs_f64() * 1000.0
    );
    report
        .push_str("| Shot | Time (s) | Yaw (°) | Pitch (°) | Zoom |\n|---:|---:|---:|---:|---:|\n");
    for (i, shot) in shots.iter().enumerate() {
        let camera = shot.camera;
        report.push_str(&format!(
            "| {:04} | {} | {} | {} | {} |\n",
            i + 1,
            shot.time,
            camera.yaw,
            camera.pitch,
            camera.zoom
        ));
    }
    report.push('\n');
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
            let first = png_name(id, 0, shots.len());
            println!("{first}  {ms:.1} ms");
            for index in 0..shots.len() {
                let name = png_name(id, index, shots.len());
                report.push_str(&format!("![{id} {:04}]({name})\n", index + 1));
            }
            report.push('\n');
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
