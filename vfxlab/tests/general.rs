use std::{
    fs,
    path::{Path, PathBuf},
    process::{Child, Command, Stdio},
    thread,
    time::{Duration, Instant},
};

fn lab() -> Command {
    Command::new(env!("CARGO_BIN_EXE_generalvfx"))
}

fn workspace() -> PathBuf {
    skillbook::capture::reserve(Path::new("captures/general-tests")).unwrap()
}

fn success(cmd: &mut Command) -> String {
    let out = cmd.output().unwrap();
    assert!(
        out.status.success(),
        "{cmd:?} failed: {}",
        String::from_utf8_lossy(&out.stderr)
    );
    String::from_utf8(out.stdout).unwrap()
}

fn rejected(cmd: &mut Command, reason: &str) {
    let out = cmd.output().unwrap();
    let error = String::from_utf8_lossy(&out.stderr);
    assert!(
        !out.status.success() && error.contains(reason),
        "{cmd:?}: {error}"
    );
}

fn submit(dir: &Path, id: &str, args: &[&str]) -> PathBuf {
    let path = success(
        lab()
            .arg(id)
            .arg("--queue")
            .arg(dir)
            .args(["--width", "384", "--height", "384"])
            .args(args),
    );
    PathBuf::from(path.trim())
}

#[test]
fn all_general_components_validate_without_a_window() {
    let names = success(lab().arg("--check"));
    for id in ["freezing", "meteor", "uplift"] {
        assert!(names.contains(&format!("OK  {id}  ")), "{names}");
    }
}

#[test]
fn validating_one_id_skips_unrelated_broken_work() {
    let root = workspace();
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
    success(lab().arg("--root").arg(&root).args(["--check", id]));
    rejected(
        lab().arg("--root").arg(&root).args(["--check", "draft"]),
        "draft",
    );
    fs::remove_dir_all(root).unwrap();
}

#[test]
fn world_and_state_overlays_are_rejected_in_both_orders() {
    for (id, overlay) in [("meteor", "freezing"), ("freezing", "meteor")] {
        rejected(
            lab().args(["--check", id, "--overlay", overlay]),
            "World components or two States",
        );
    }
}

#[test]
fn invalid_output_and_layer_combinations_fail_before_rendering() {
    let dir = workspace();
    let capture = |id: &str| {
        let mut command = lab();
        command.arg(id).arg("--capture").arg(&dir);
        command
    };
    rejected(capture("freezing").arg("--transparent"), "require a World");
    rejected(capture("meteor").args(["--flipbook", "1"]), "flipbook grid");
    rejected(
        capture("meteor").args(["--flipbook", "16", "--height", "513"]),
        "8192",
    );
    rejected(
        capture("meteor").args(["--turntable", "--frames", "1"]),
        "at least two frames",
    );
    rejected(lab().args(["meteor", "--turntable"]), "Turntable requires");
    rejected(
        lab().args(["meteor", "--check", "--layers", "1,0"]),
        "Layer index",
    );
    rejected(
        lab().args(["meteor", "--check", "--layers", "1,8"]),
        "Layer index",
    );
    for (flag, value, reason) in [
        ("--scale", "0", "Overlay scale"),
        ("--offset", "0,inf,1", "Overlay offsets"),
        ("--offset", "1,2", "X,Y,Z"),
        ("--heading", "NaN", "Overlay heading"),
        ("--delay", "4", "Delay must"),
    ] {
        rejected(
            lab().args(["magma", "--overlay", "eruption", "--check", flag, value]),
            reason,
        );
    }
    rejected(
        lab().args(["freezing", "--overlay", "burn", "--check", "--scale", "2"]),
        "require a World",
    );
    fs::remove_dir_all(dir).unwrap();
}

#[test]
fn a_frozen_world_pair_can_be_checked_and_exported_without_the_authoring_files() {
    let dir = workspace();
    let source = submit(&dir, "meteor", &["--overlay", "uplift"]).join("source");
    for id in ["meteor", "uplift"] {
        for name in ["motion.bin", "mesh.obj"] {
            let original = Path::new("general/effects").join(id).join(name);
            let frozen = source.join(id).join(name);
            assert!(
                fs::read(original).unwrap() == fs::read(frozen).unwrap(),
                "{id}/{name}"
            );
        }
    }
    let frozen = || {
        let mut cmd = lab();
        cmd.arg("--root").arg(&source);
        cmd
    };
    success(frozen().args(["--check", "meteor", "--overlay", "uplift"]));
    let package = success(
        frozen()
            .args([
                "meteor",
                "--overlay",
                "uplift",
                "--scale",
                "0.5",
                "--heading",
                "30",
                "--offset",
                "-0.25,1,2",
                "--delay",
                "0.3",
                "--export",
            ])
            .arg(&dir),
    );
    let composition =
        fs::read_to_string(Path::new(package.trim()).join("composition.csv")).unwrap();
    assert!(Path::new(package.trim()).join("import_world.py").is_file());
    let builder = Path::new(package.trim()).join("ue58");
    for name in [
        "Build.ps1",
        "GeneralFXBuilder.cpp",
        "GeneralFXBuilder.h",
        "GeneralFXBuilder.Build.cs",
        "GeneralFXBuilderEditor.Target.cs",
        "GeneralFXBuilder.uproject.in",
        "Playback.hlsl",
        "materials.py",
        "sequences.py",
        "generate.py",
        "README.ko.md",
    ] {
        assert!(
            builder.join(name).is_file(),
            "missing UE builder file {name}"
        );
    }
    let script = fs::read_to_string(builder.join("Playback.hlsl")).unwrap();
    assert!(script.contains("MotionMap.LoadTexture2D"));
    assert!(script.contains("Elapsed"));
    let functions =
        fs::read_to_string(Path::new(package.trim()).join("meteor/meteor_material.hlsl")).unwrap();
    assert!(functions.contains("float4 tile("));
    assert!(functions.contains("float4 shade("));
    assert!(!functions.contains("register("));
    assert!(composition.contains("uplift,Overlay,0.3,0.5,-30,-25,200,100"));
    assert!(
        Path::new(package.trim())
            .join("uplift/uplift_camera.csv")
            .is_file()
    );
    let out = Path::new(package.trim()).join("meteor");
    assert!(out.join("ReadMotion.hlsl").is_file());
    let motion = image::open(out.join("meteor_motion.png"))
        .unwrap()
        .to_rgb8();
    assert_eq!(motion.width(), 1024);
    assert!(motion.height().is_power_of_two());
    assert_eq!(
        f32::from_le_bytes(std::array::from_fn(|i| motion.get_pixel(i as u32, 0)[0])),
        1979.25
    );
    for name in ["motion.bin", "mesh.obj", "surface.png", "sprite.png"] {
        let original = source.join("meteor").join(name);
        let exported = out.join(format!("meteor_{name}"));
        assert!(
            fs::read(original).unwrap() == fs::read(exported).unwrap(),
            "{name}"
        );
    }
    let table = |name: &str| fs::read_to_string(out.join(format!("meteor_{name}.csv"))).unwrap();
    let camera = table("camera");
    assert_eq!(camera.lines().skip(1).count(), 121);
    let last = camera.lines().last().unwrap().split(',').nth(1).unwrap();
    assert_eq!(last.parse::<f32>().unwrap(), 4.);
    let tracks = table("tracks");
    assert!(tracks.contains(",Mesh,"));
    let mut key_count = 0;
    for row in tracks.lines().skip(1) {
        let fields: Vec<_> = row.split(',').collect();
        if fields[2] == "Mesh" {
            assert!(out.join(format!("{}_Zup_cm.obj", fields[5])).is_file());
        }
        assert_eq!(fields[8].parse::<usize>().unwrap(), key_count);
        key_count += fields[9].parse::<usize>().unwrap();
    }
    assert_eq!(table("keys").lines().skip(1).count(), key_count);

    fs::write(source.join("meteor/motion.bin"), b"corrupt").unwrap();
    rejected(frozen().args(["--check", "meteor"]), "motion.bin");
    success(frozen().args(["--check", "uplift"]));
    fs::remove_dir_all(dir).unwrap();
}

struct Worker(Child);
impl Drop for Worker {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

fn wait_for(event: &str, mut ready: impl FnMut() -> bool) {
    let started = Instant::now();
    while !ready() {
        assert!(
            started.elapsed() < Duration::from_secs(45),
            "Timed out waiting for {event}"
        );
        thread::sleep(Duration::from_millis(10));
    }
}

fn assert_visible_change(a: &Path, b: &Path) {
    let left = image::open(a).unwrap().into_rgb8();
    let right = image::open(b).unwrap().into_rgb8();
    assert_eq!(left.dimensions(), (384, 384));
    assert_eq!(left.dimensions(), right.dimensions());
    // Ignore small differences in GPU rounding and isolated bright particles.
    let changed = left
        .pixels()
        .zip(right.pixels())
        .filter(|(x, y)| (0..3).any(|c| x[c].abs_diff(y[c]) > 12))
        .count();
    assert!(
        changed > left.pixels().len() / 100,
        "{a:?} vs {b:?}: only {changed} pixels changed"
    );
}

#[test]
#[ignore = "requires a GPU and starts a local render worker"]
fn preview_preempts_a_live_sequence_and_survives_a_broken_neighbor() {
    let dir = workspace();
    let long = submit(&dir, "melt", &["--frames", "120"]);
    let bad = submit(&dir, "char", &[]);
    fs::write(bad.join("source/char/material.wgsl"), "invalid").unwrap();
    let broken = submit(&dir, "meteor", &[]);
    fs::write(broken.join("source/meteor/motion.bin"), b"invalid").unwrap();
    // Sequences are never superseded by previews of the same component.
    let meteor = submit(&dir, "meteor", &["--times", "0.25,1.7", "--no-material"]);
    let uplift = |view| submit(&dir, "uplift", &["--times", "0.25,1.7", "--view", view]);
    let director = uplift("director");
    let overhead = uplift("overhead");
    let delayed = submit(
        &dir,
        "uplift",
        &[
            "--overlay",
            "eruption",
            "--delay",
            "0.51",
            "--scale",
            "0.8",
            "--heading",
            "75",
            "--offset",
            "1,0,-0.5",
            "--times",
            "0.25,1.7",
        ],
    );
    let orbit = submit(
        &dir,
        "flyer",
        &["--turntable", "--time", "1.7", "--frames", "4"],
    );
    let sheet = submit(
        &dir,
        "fireball",
        &[
            "--flipbook",
            "2",
            "--fixed-shot",
            "1.7",
            "--layers",
            "1,2,3",
        ],
    );
    let mut server = Worker(
        lab()
            .arg("--serve")
            .arg(&dir)
            .arg("--drain")
            .stdin(Stdio::null())
            .stderr(fs::File::create(dir.join("server.log")).unwrap())
            .spawn()
            .unwrap(),
    );
    wait_for("first sequence frame", || long.join("0001.png").is_file());
    let start = Instant::now();
    let quick = submit(&dir, "freezing", &[]);
    wait_for("preview to preempt the sequence", || {
        quick.join("done.toml").is_file()
    });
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
    // Drain reports the two failed jobs only after completing their siblings.
    wait_for("queue to drain", || server.0.try_wait().unwrap().is_some());
    let log = fs::read_to_string(dir.join("server.log")).unwrap();
    assert_eq!(server.0.wait().unwrap().code(), Some(1), "{log}");
    assert!(bad.join("failed.toml").is_file(), "{log}");
    assert!(broken.join("failed.toml").is_file(), "{log}");
    assert!(
        fs::read_to_string(broken.join("error.txt"))
            .unwrap()
            .contains("motion.bin")
    );
    assert!(long.join("done.toml").is_file(), "{log}");
    assert!(long.join("0120.png").is_file());
    for job in [&meteor, &director, &overhead] {
        assert!(job.join("done.toml").is_file(), "{}: {log}", job.display());
        assert_visible_change(&job.join("0001.png"), &job.join("0002.png"));
    }
    assert_visible_change(&director.join("0002.png"), &overhead.join("0002.png"));
    assert!(
        fs::read(director.join("0001.png")).unwrap() == fs::read(delayed.join("0001.png")).unwrap()
    );
    assert_visible_change(&director.join("0002.png"), &delayed.join("0002.png"));
    let orbit_log = fs::read_to_string(orbit.join("frames.csv")).unwrap();
    let frozen: Vec<_> = orbit_log
        .lines()
        .skip(1)
        .map(|row| {
            let fields: Vec<_> = row.split(',').collect();
            (fields[1], fields[2])
        })
        .collect();
    assert_eq!(
        frozen,
        [
            ("1.7", "-40"),
            ("1.7", "50"),
            ("1.7", "140"),
            ("1.7", "230")
        ]
    );
    assert_visible_change(&orbit.join("0001.png"), &orbit.join("0003.png"));
    assert!(sheet.join("done.toml").is_file(), "{log}");
    let atlas = image::open(sheet.join("fireball_2x2.png"))
        .unwrap()
        .to_rgba8();
    assert_eq!(atlas.dimensions(), (768, 768));
    assert!(atlas.pixels().any(|p| p[3] > 200));
    assert!(atlas.pixels().any(|p| (5..200).contains(&p[3])));
    for n in [0, 1, 382, 383, 384, 385, 766, 767] {
        for i in 0..768 {
            assert_eq!(atlas.get_pixel(i, n)[3], 0);
            assert_eq!(atlas.get_pixel(n, i)[3], 0);
        }
    }
    assert_eq!(
        fs::read_to_string(sheet.join("frames.csv"))
            .unwrap()
            .lines()
            .count(),
        5
    );
    assert!(
        fs::read_to_string(sheet.join("flipbook.toml"))
            .unwrap()
            .contains("frames = 4")
    );
    fs::remove_dir_all(dir).unwrap();
}
