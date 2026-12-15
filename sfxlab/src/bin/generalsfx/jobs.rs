//! Each run owns a frozen component, a request whose filename is its state,
//! and its results. Only a fully published pending.toml enters the queue.
use crate::{
    Args,
    capture::{Gpu, Session},
    data,
};
use anyhow::{Context, Result, anyhow, ensure};
use std::{
    collections::VecDeque,
    fs::{self, File},
    io::{self, Write},
    panic::{AssertUnwindSafe, catch_unwind},
    path::{Path, PathBuf},
    thread,
    time::{Duration, Instant, SystemTime, UNIX_EPOCH},
};

const BATCH: usize = 3;
const TIMEOUT: Duration = Duration::from_secs(60);

fn reserve(parent: &Path, kind: &str) -> Result<PathBuf> {
    fs::create_dir_all(parent)?;
    ensure!(
        parent.symlink_metadata()?.is_dir(),
        "Invalid output directory"
    );
    let stamp = SystemTime::now().duration_since(UNIX_EPOCH)?.as_nanos();
    let pid = std::process::id();
    for n in 0u32.. {
        let dir = parent.join(format!("run-{stamp:020}-{pid}-{n:06}-{kind}"));
        match fs::create_dir(&dir) {
            Ok(()) => return Ok(dir),
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e.into()),
        }
    }
    unreachable!()
}

fn failed(dir: &Path, state: &str, error: &anyhow::Error) {
    eprintln!("{}: {error:#}", dir.display());
    let _ = File::create_new(dir.join("error.txt")).and_then(|mut f| writeln!(f, "{error:#}"));
    if let Err(e) = fs::rename(dir.join(state), dir.join("failed.toml")) {
        eprintln!("{}: {e}", dir.display());
    }
}

fn preview(args: &Args) -> bool {
    args.flipbook.is_none() && args.frames == 1 && args.time.len() <= 1
}

fn submit(args: &Args, out: &Path, queued: bool) -> Result<PathBuf> {
    let id = args.id.as_deref().context("Expected one effect ID")?;
    ensure!(data::valid_id(id), "Invalid effect ID");
    let kind = if !queued {
        "direct"
    } else if preview(args) {
        "preview"
    } else {
        "capture"
    };
    let dir = reserve(&out.join(id), kind)?;
    println!("{}", dir.display());
    let mut request = args.clone();
    request.root = "source".into();
    request.capture = None;
    request.queue = None;
    request.serve = None;
    let draft = dir.join("preparing.toml");
    fs::write(&draft, toml::to_string(&request)?)?;
    let freeze = || -> Result<()> {
        for part in std::iter::once(id).chain(args.overlay.as_deref()) {
            ensure!(data::valid_id(part), "Invalid component ID");
            let input = args.root.join(part);
            let source = dir.join("source").join(part);
            fs::create_dir_all(&source)?;
            for file in data::files(&input) {
                fs::copy(input.join(file), source.join(file))
                    .with_context(|| format!("Copying {part}/{file}"))?;
            }
        }
        fs::rename(
            draft,
            dir.join(if queued {
                "pending.toml"
            } else {
                "running.toml"
            }),
        )?;
        Ok(())
    };
    freeze().inspect_err(|e| failed(&dir, "preparing.toml", e))?;
    Ok(dir)
}

pub fn enqueue(args: &Args) -> Result<()> {
    submit(args, args.queue.as_deref().context("Missing queue")?, true)?;
    Ok(())
}

// Never trust paths deserialized from a job, including paths in copied requests.
// Refuse pre-existing outputs (notably links) before opening the session.
fn load(dir: &Path) -> Result<Args> {
    let id = dir
        .parent()
        .and_then(Path::file_name)
        .and_then(|n| n.to_str())
        .filter(|id| data::valid_id(id))
        .context("Invalid run parent")?;
    for entry in dir.read_dir()? {
        let name = entry?.file_name();
        ensure!(
            name == "source" || name == "running.toml",
            "Unexpected file {name:?}"
        );
    }
    let file = dir.join("running.toml");
    let meta = file.symlink_metadata()?;
    ensure!(
        meta.is_file() && meta.len() <= 1024 * 1024,
        "Invalid request file"
    );
    let mut args: Args = toml::from_str(&fs::read_to_string(file)?)?;
    ensure!(
        args.id.as_deref() == Some(id),
        "Request ID does not match directory"
    );
    args.root = dir.join("source");
    args.queue = None;
    args.serve = None;
    args.capture = Some(dir.to_owned());
    args.validate()?;
    ensure!(
        !is_preview_dir(dir) || preview(&args),
        "A preview must contain one frame"
    );
    ensure!(
        args.root.symlink_metadata()?.is_dir(),
        "Invalid source directory"
    );
    for part in std::iter::once(id).chain(args.overlay.as_deref()) {
        let input = args.root.join(part);
        ensure!(
            input.symlink_metadata()?.is_dir(),
            "Invalid component directory"
        );
        for entry in input.read_dir()? {
            ensure!(
                entry?.file_type()?.is_file(),
                "Expected regular source files"
            );
        }
    }
    Ok(args)
}

// Check the deadline at GPU call boundaries, without charging time spent
// suspended for previews. The renderer also bounds its device poll.
fn timed<T>(work: impl FnOnce() -> Result<T>) -> Result<T> {
    let start = Instant::now();
    let result = catch_unwind(AssertUnwindSafe(work)).map_err(|_| anyhow!("Renderer panicked"))?;
    ensure!(
        start.elapsed() < TIMEOUT,
        "Renderer timed out after {TIMEOUT:?}"
    );
    result
}

fn render(
    dir: &Path,
    session: Option<Session>,
    steps: usize,
    gpu: &mut Option<Gpu>,
) -> Result<Option<Session>> {
    let advance = || -> Result<Option<Session>> {
        let mut session = match session {
            Some(s) => s,
            None => timed(|| Session::new(&load(dir)?, dir, gpu))?,
        };
        for _ in 0..steps {
            if timed(|| session.step())? {
                fs::rename(dir.join("running.toml"), dir.join("done.toml"))?;
                return Ok(None);
            }
        }
        Ok(Some(session))
    };
    advance().inspect_err(|e| failed(dir, "running.toml", e))
}

pub fn capture(args: &Args) -> Result<()> {
    let dir = submit(
        args,
        args.capture.as_deref().context("Missing output")?,
        false,
    )?;
    render(&dir, None, usize::MAX, &mut None)?;
    Ok(())
}

fn runs(root: &Path, startup: bool) -> Result<Vec<PathBuf>> {
    let mut pending = Vec::new();
    for entry in root.read_dir()?.flatten() {
        if !entry.file_name().to_str().is_some_and(data::valid_id)
            || !entry.file_type().is_ok_and(|t| t.is_dir())
        {
            continue;
        }
        let Ok(children) = entry.path().read_dir() else {
            continue;
        };
        for child in children.flatten() {
            let name = child.file_name();
            let Some(name) = name.to_str() else { continue };
            if !name.starts_with("run-")
                || !(name.ends_with("-capture") || name.ends_with("-preview"))
                || !child.file_type().is_ok_and(|t| t.is_dir())
            {
                continue;
            }
            let dir = child.path();
            if startup && dir.join("running.toml").symlink_metadata().is_ok() {
                failed(
                    &dir,
                    "running.toml",
                    &anyhow!("Previous server interrupted"),
                );
            } else if dir.join("pending.toml").symlink_metadata().is_ok() {
                pending.push(dir);
            }
        }
    }
    pending.sort_unstable_by(|a, b| a.file_name().cmp(&b.file_name()));
    Ok(pending)
}

fn is_preview_dir(dir: &Path) -> bool {
    dir.file_name()
        .and_then(|n| n.to_str())
        .is_some_and(|n| n.ends_with("-preview"))
}

// Replacing a pending preview keeps its place across polls so that continuous
// edits cannot starve another effect. Sequences stay on disk in FIFO order.
fn schedule(pending: Vec<PathBuf>, previews: &mut VecDeque<PathBuf>) -> Vec<PathBuf> {
    let mut captures = Vec::new();
    previews.retain(|p| pending.contains(p));
    for dir in pending {
        if !is_preview_dir(&dir) {
            captures.push(dir);
            continue;
        }
        if let Some(old) = previews.iter_mut().find(|p| p.parent() == dir.parent()) {
            if *old == dir {
                continue;
            }
            let stale = if old.file_name() < dir.file_name() {
                std::mem::replace(old, dir)
            } else {
                dir
            };
            if let Err(e) = fs::rename(stale.join("pending.toml"), stale.join("superseded.toml")) {
                eprintln!("{}: {e}", stale.display());
            }
        } else {
            previews.push_back(dir);
        }
    }
    captures
}

fn claim(dir: PathBuf) -> Option<PathBuf> {
    match fs::rename(dir.join("pending.toml"), dir.join("running.toml")) {
        Ok(()) => Some(dir),
        Err(e) => {
            eprintln!("{}: {e}", dir.display());
            None
        }
    }
}

pub fn serve(root: &Path, drain: bool) -> Result<()> {
    fs::create_dir_all(root)?;
    let path = root.join(".server.lock");
    if let Ok(meta) = path.symlink_metadata() {
        ensure!(meta.is_file(), "Invalid queue lock");
    }
    let lock = File::options()
        .read(true)
        .write(true)
        .create(true)
        .truncate(false)
        .open(path)?;
    lock.try_lock()
        .context("A server already owns this queue")?;
    let mut previews = VecDeque::new();
    let mut active = VecDeque::new();
    let mut gpu = None;
    let mut failures = 0;
    let mut startup = true;
    loop {
        let next = schedule(runs(root, startup)?, &mut previews);
        startup = false;
        let preview = std::iter::from_fn(|| previews.pop_front()).find_map(claim);
        if let Some(dir) = &preview
            && render(dir, None, 1, &mut gpu).is_err()
        {
            failures += 1;
        }
        // Reserve a separate turn for previews. Bound the number of resident
        // long sequences, since each owns its own MSAA and HDR attachments.
        for dir in next.into_iter().filter_map(claim).take(2 - active.len()) {
            active.push_back((dir, None));
        }
        if let Some((dir, session)) = active.pop_front() {
            match render(&dir, session, BATCH, &mut gpu) {
                Ok(Some(s)) => active.push_back((dir, Some(s))),
                Ok(None) => {}
                Err(_) => failures += 1,
            }
        } else if preview.is_none() {
            if drain {
                ensure!(failures == 0, "{failures} render job(s) failed");
                return Ok(());
            }
            thread::sleep(Duration::from_millis(150));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;

    #[test]
    fn queued_input_is_frozen_and_only_local_paths_are_used() -> Result<()> {
        let root = reserve(&std::env::temp_dir(), "test")?;
        let mut args = Args::try_parse_from(["generalsfx", "rust"])?;
        args.root = root.join("live");
        let input = args.root.join("rust");
        fs::create_dir_all(&input)?;
        for file in data::files(&input) {
            fs::write(input.join(file), "old")?;
        }
        let dir = claim(submit(&args, &root, true)?).unwrap();
        fs::write(input.join("effect.toml"), "new")?;
        args.queue = Some(root.clone());
        args.serve = Some(root.clone());
        args.capture = Some(root.clone());
        fs::write(dir.join("running.toml"), toml::to_string(&args)?)?;
        let snapshot = load(&dir)?;
        assert_eq!(
            fs::read_to_string(snapshot.root.join("rust/effect.toml"))?,
            "old"
        );
        assert_eq!(snapshot.capture.as_ref(), Some(&dir));
        assert!(snapshot.queue.is_none() && snapshot.serve.is_none());
        fs::write(dir.join("frames.csv"), "unexpected")?;
        assert!(load(&dir).is_err());
        fs::remove_dir_all(root)?;
        Ok(())
    }

    #[test]
    fn replacement_keeps_position_and_sequences_are_never_collapsed() -> Result<()> {
        let root = reserve(&std::env::temp_dir(), "test")?;
        let item = |path: &str| -> Result<PathBuf> {
            let dir = root.join(path);
            fs::create_dir_all(&dir)?;
            fs::write(dir.join("pending.toml"), "")?;
            Ok(dir)
        };
        let old = item("a/run-1-preview")?;
        let first = item("b/run-2-capture")?;
        let other = item("b/run-3-preview")?;
        let second = item("b/run-4-capture")?;
        let mut previews = VecDeque::new();
        assert_eq!(
            schedule(runs(&root, false)?, &mut previews),
            [first.clone(), second.clone()]
        );
        let new = item("a/run-5-preview")?;
        claim(first).unwrap();
        assert_eq!(schedule(runs(&root, false)?, &mut previews), [second]);
        assert_eq!(previews, [new, other]);
        assert!(old.join("superseded.toml").is_file());
        fs::remove_dir_all(root)?;
        Ok(())
    }

    #[test]
    fn a_bad_request_is_local_to_its_run() -> Result<()> {
        let root = reserve(&std::env::temp_dir(), "test")?;
        let dir = reserve(&root.join("rust"), "preview")?;
        fs::write(dir.join("running.toml"), "[invalid")?;
        assert!(render(&dir, None, 1, &mut None).is_err());
        assert!(dir.join("failed.toml").is_file());
        assert!(dir.join("error.txt").is_file());
        assert!(runs(&root, true)?.is_empty());
        fs::remove_dir_all(root)?;
        Ok(())
    }
}
