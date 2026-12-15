use std::{
    fs,
    path::{Path, PathBuf},
    process::{Child, Command, Stdio},
    thread,
    time::{Duration, Instant},
};

fn lab() -> Command {
    Command::new(env!("CARGO_BIN_EXE_generalsfx"))
}

#[test]
fn all_general_components_validate_without_a_window() {
    let out = lab().arg("--check").output().unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let names = String::from_utf8(out.stdout).unwrap();
    assert!(names.contains("OK  freezing"));
}

#[test]
fn validating_one_id_skips_unrelated_broken_work() {
    let root = skillbook::capture::reserve(Path::new("captures/general-tests")).unwrap();
    let id = "freezing";
    let valid = root.join(id);
    fs::create_dir(&valid).unwrap();
    for name in [
        "surface.png",
        "sprite.png",
        "mesh.obj",
        "material.wgsl",
        "effect.toml",
    ] {
        fs::copy(
            Path::new("general/effects").join(id).join(name),
            valid.join(name),
        )
        .unwrap();
    }
    fs::create_dir(root.join("draft")).unwrap();
    fs::write(root.join("draft/effect.toml"), "broken").unwrap();
    assert!(
        lab()
            .arg("--root")
            .arg(&root)
            .args(["--check", id])
            .status()
            .unwrap()
            .success()
    );
    assert!(
        !lab()
            .arg("--root")
            .arg(&root)
            .args(["--check", "draft"])
            .output()
            .unwrap()
            .status
            .success()
    );
}

struct Worker(Child);
impl Drop for Worker {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

fn submit(dir: &Path, id: &str, frames: &str) -> PathBuf {
    let out = lab()
        .arg(id)
        .arg("--queue")
        .arg(dir)
        .args(["--width", "384", "--height", "384", "--frames", frames])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    PathBuf::from(String::from_utf8(out.stdout).unwrap().trim())
}

fn wait_for(path: &Path) {
    let started = Instant::now();
    while !path.is_file() {
        assert!(
            started.elapsed() < Duration::from_secs(45),
            "Missing {}",
            path.display()
        );
        thread::sleep(Duration::from_millis(10));
    }
}

#[test]
#[ignore = "requires a GPU and starts a local render worker"]
fn preview_preempts_a_live_sequence_and_survives_a_broken_neighbor() {
    let dir = skillbook::capture::reserve(Path::new("captures/general-tests")).unwrap();
    let long = submit(&dir, "melt", "120");
    let bad = submit(&dir, "char", "1");
    fs::write(bad.join("source/char/material.wgsl"), "invalid").unwrap();
    let _server = Worker(
        lab()
            .arg("--serve")
            .arg(&dir)
            .stdin(Stdio::null())
            .spawn()
            .unwrap(),
    );
    wait_for(&long.join("0001.png"));
    let start = Instant::now();
    let quick = submit(&dir, "freezing", "1");
    wait_for(&quick.join("done.toml"));
    assert!(quick.join("0001.png").is_file());
    assert!(long.join("running.toml").is_file());
    println!(
        "Preview at {:?} while long render had {} frames",
        start.elapsed(),
        fs::read_to_string(long.join("frames.csv"))
            .unwrap()
            .lines()
            .count()
            - 1
    );
    wait_for(&bad.join("failed.toml"));
    wait_for(&long.join("done.toml"));
    assert!(long.join("0120.png").is_file());
}
