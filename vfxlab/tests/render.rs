use std::{fs, path::PathBuf, process::Command};

#[test]
#[ignore = "needs a graphics adapter"]
fn scrolling_noise_stays_continuous_across_distant_cell_boundaries() {
    let root =
        PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("seams-{}", std::process::id()));
    let probe = root.join("probe");
    fs::create_dir_all(&probe).unwrap();
    fs::write(
        probe.join("effect.toml"),
        "title='Probe'\nscale='M'\ndescription=''",
    )
    .unwrap();
    // At an hour of scrolling, adjacent cells must agree on the shared edge.
    fs::write(
        probe.join("effect.wgsl"),
        r#"
        fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
            let edge = floor(rd.xy * 800.0) - vec2f(0, 5.0 * time);
            let dy = vec2f(0.0, 0.002);
            return vec3f(abs(noise2(edge + dy) - noise2(edge - dy)));
        }
    "#,
    )
    .unwrap();
    let out = root.join("out");
    let status = Command::new(env!("CARGO_BIN_EXE_vfxlab"))
        .arg("--root")
        .arg(&root)
        .arg("--capture")
        .arg(&out)
        .args(["--time", "3600", "probe"])
        .status()
        .unwrap();
    assert!(status.success());
    let run = fs::read_dir(&out).unwrap().next().unwrap().unwrap().path();
    let image = image::open(run.join("probe.png")).unwrap().to_rgb8();
    let worst = *image.iter().max().unwrap();
    fs::remove_dir_all(root).unwrap();
    assert!(worst < 2, "noise jumps by {worst}/255 at a shared edge");
}

#[test]
#[ignore = "needs a graphics adapter"]
fn a_broken_shader_does_not_prevent_a_sibling_from_finishing() {
    let root =
        PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("partial-{}", std::process::id()));
    let cmd = || {
        let mut command = Command::new(env!("CARGO_BIN_EXE_vfxlab"));
        command.arg("--root").arg(&root);
        command
    };
    for id in ["working", "broken"] {
        assert!(cmd().args(["--new", id]).status().unwrap().success());
    }
    fs::write(root.join("broken/effect.wgsl"), "syntax error").unwrap();
    let out = root.join("runs");
    let result = cmd()
        .arg("--capture")
        .arg(&out)
        .args(["--jobs", "2"])
        .output()
        .unwrap();
    assert!(!result.status.success());
    let run = fs::read_dir(&out).unwrap().next().unwrap().unwrap().path();
    assert!(run.join("working.png").is_file());
    assert!(run.join("broken.txt").is_file());
    assert!(
        fs::read_to_string(run.join("report.md"))
            .unwrap()
            .contains("working.png")
    );
    fs::remove_dir_all(root).unwrap();
}

#[test]
#[ignore = "needs a graphics adapter"]
fn renders_four_sizes_with_motion_and_parallax_in_parallel() {
    let out =
        PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("gallery-{}", std::process::id()));
    let capture = |t: &str, yaw: &str| {
        let dir = out.join(format!("{t}-{yaw}"));
        let result = Command::new(env!("CARGO_BIN_EXE_vfxlab"))
            .arg("--capture")
            .arg(&dir)
            .args([
                "--jobs", "4", "--time", t, "--yaw", yaw, "candle", "torch", "campfire", "inferno",
            ])
            .status()
            .unwrap();
        assert!(result.success());
        fs::read_dir(dir).unwrap().next().unwrap().unwrap().path()
    };
    let first = capture("2", "0");
    let second = capture("2.4", "0");
    let orbit = capture("2", "90");
    for id in ["candle", "torch", "campfire", "inferno"] {
        let file = format!("{id}.png");
        let a = image::open(first.join(&file)).unwrap().to_rgb8();
        let b = image::open(second.join(&file)).unwrap().to_rgb8();
        let side = image::open(orbit.join(&file)).unwrap().to_rgb8();
        assert!(
            a.pixels()
                .zip(side.pixels())
                .filter(|(x, y)| x[0].abs_diff(y[0]) > 10)
                .count()
                > 250,
            "no parallax in {id}"
        );
        assert_eq!(a.dimensions(), (480, 480));
        assert!(
            a.pixels().filter(|c| c[0] > 220 && c[1] > 90).count() > 250,
            "dim {id}"
        );
        assert!(
            a.pixels()
                .zip(b.pixels())
                .filter(|(x, y)| x[0].abs_diff(y[0]) > 10)
                .count()
                > 100,
            "static {id}"
        );
    }
    fs::remove_dir_all(out).unwrap();
}

#[test]
#[ignore = "needs a graphics adapter"]
fn grids_and_explicit_shots_match_single_renders_and_save_replayable_sources() {
    let root =
        PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("shots-{}", std::process::id()));
    let capture = |name: &str, args: &[&str]| {
        let dir = root.join(name);
        let status = Command::new(env!("CARGO_BIN_EXE_vfxlab"))
            .arg("--capture")
            .arg(&dir)
            .args(args)
            .arg("torch")
            .status()
            .unwrap();
        assert!(status.success());
        fs::read_dir(dir).unwrap().next().unwrap().unwrap().path()
    };
    let grid = capture(
        "grid",
        &[
            "--times",
            "2,2.5",
            "--yaws",
            "0,90",
            "--save-source",
            "candle",
            "torch",
        ],
    );
    let shots = capture(
        "shots",
        &[
            "--shot",
            "2.5,90",
            "--shot",
            "2,0,12,1",
            "--shot",
            "1.4,144,18,1.1",
        ],
    );
    let single = capture(
        "reference",
        &[
            "--time", "1.4", "--yaw", "144", "--pitch", "18", "--zoom", "1.1",
        ],
    );
    let frames = capture("frames", &["--frames", "2", "--fps", "2", "--yaw", "90"]);
    let read = |path: PathBuf| fs::read(path).unwrap();
    assert_eq!(
        read(grid.join("torch/0004.png")),
        read(shots.join("torch/0001.png"))
    );
    assert_eq!(
        read(grid.join("torch/0001.png")),
        read(shots.join("torch/0002.png"))
    );
    assert_eq!(
        read(shots.join("torch/0003.png")),
        read(single.join("torch.png"))
    );
    assert_eq!(
        read(frames.join("torch/0002.png")),
        read(grid.join("torch/0004.png"))
    );
    for id in ["torch", "candle"] {
        assert_eq!(fs::read_dir(grid.join(id)).unwrap().count(), 4);
        for file in ["effect.toml", "effect.wgsl"] {
            assert_eq!(
                read(grid.join("sources").join(id).join(file)),
                read(PathBuf::from("effects").join(id).join(file))
            );
        }
    }
    fs::remove_dir_all(root).unwrap();
}
