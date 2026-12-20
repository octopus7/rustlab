use std::{path::PathBuf, process::Command};

fn lab() -> Command {
    Command::new(env!("CARGO_BIN_EXE_vfxlab"))
}

#[test]
fn finds_new_effects_without_rebuilding_and_refuses_to_replace_them() {
    let root =
        PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("effects-{}", std::process::id()));
    let run = |args: &[&str]| lab().arg("--root").arg(&root).args(args).output().unwrap();
    assert!(run(&["--new", "blue-flame"]).status.success());
    assert!(!run(&["--new", "blue-flame"]).status.success());
    assert!(!run(&["--new", "../bad"]).status.success());
    let listed = run(&["--list"]);
    assert!(listed.status.success());
    assert!(
        String::from_utf8(listed.stdout)
            .unwrap()
            .contains("blue-flame")
    );
    assert!(root.join("blue-flame/effect.wgsl").is_file());
    std::fs::remove_dir_all(root).unwrap();
}

#[test]
fn never_opens_a_window_for_bad_targets_or_invalid_options() {
    for args in [
        &["--effect", "missing-id"][..],
        &["--capture", "captures", "--jobs", "0"],
        &["--capture", "captures", "--time", "NaN"],
        &["--capture", "captures", "--yaw", "inf"],
        &["--capture", "captures", "--pitch", "90"],
        &["--capture", "captures", "--zoom", "0"],
        &["--capture", "captures", "--times", "0,NaN"],
        &["--capture", "captures", "--yaws", "0,inf"],
        &["--capture", "captures", "--shot", "2,90,81"],
        &["--capture", "captures", "--shot", "2,90", "--time", "2"],
        &["--capture", "captures", "--frames", "0"],
        &["--capture", "captures", "--frames", "3", "--fps", "0"],
        &["--capture", "captures", "--frames", "3", "--time", "1,2"],
        &["--capture", "captures", "--yaw", "90", "--yaws", "0,180"],
        &["--new", "../bad"],
        &["--unknown"],
    ] {
        let result = lab().args(args).output().unwrap();
        assert!(!result.status.success(), "{args:?}");
        assert!(!result.stderr.is_empty());
    }
}
