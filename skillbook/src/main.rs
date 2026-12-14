mod actors;
mod book;
mod camera;
mod capture;
mod language;
mod mesh;
mod page;
mod player;
mod render;
mod stage;

use anyhow::{Context, Result, ensure};
use camera::Camera;
use clap::Parser;
use std::path::PathBuf;

#[derive(Parser)]
#[command(
    version,
    about = "Skillbook • Inspect a live skill or a folder of preserved skill code."
)]
struct Options {
    #[command(flatten)]
    camera: Camera,
    /// Capture the complete Skillbook interface without opening a window.
    #[arg(long, requires = "capture")]
    ui: bool,
    /// Language for offline UI captures only. User settings are never changed.
    #[arg(long, requires = "ui", value_enum)]
    language: Option<language::Lang>,
    /// Preview the first-launch language selection screen offline.
    #[arg(long, requires = "ui")]
    language_picker: bool,
    /// Render PNGs into a fresh directory under DIR.
    #[arg(long, value_name = "DIR")]
    capture: Option<PathBuf>,
    /// Animation time in seconds. Comma-separated times are accepted for capture.
    #[arg(
        long,
        visible_alias = "times",
        default_value = "0",
        value_delimiter = ','
    )]
    time: Vec<f32>,
    /// Capture every time at each yaw angle, in order.
    #[arg(
        long,
        requires = "capture",
        value_delimiter = ',',
        conflicts_with = "yaw",
        allow_hyphen_values = true,
        num_args = 1
    )]
    yaws: Vec<f32>,
    /// An exact composition. Repeat to collect several in one batch.
    #[arg(long,value_name="TIME,YAW[,PITCH[,ZOOM]]",requires="capture",conflicts_with_all=["time","frames","yaw","yaws"])]
    shot: Vec<String>,
    /// Save consecutive frames starting at --time.
    #[arg(long,requires="capture",value_parser=clap::value_parser!(u16).range(1..))]
    frames: Option<u16>,
    /// Frames per second in a consecutive sequence.
    #[arg(long, default_value_t = 30., requires = "frames")]
    fps: f32,
    /// Image width in pixels.
    #[arg(long,requires="capture",default_value_t=1440,value_parser=clap::value_parser!(u32).range(64..=4096))]
    width: u32,
    /// Image height in pixels.
    #[arg(long,requires="capture",default_value_t=810,value_parser=clap::value_parser!(u32).range(64..=4096))]
    height: u32,
    /// Folder containing skills/ and progression/.
    #[arg(long)]
    root: Option<PathBuf>,
    /// Skill folder name.
    #[arg(long, default_value = "abyssal-bind")]
    skill: String,
    /// Live data or a saved revision under the selected skill.
    #[arg(long, default_value = "live")]
    revision: String,
    /// Print the catalog without starting a window.
    #[arg(long)]
    list: bool,
    /// Archive verified skill code and the rendered frames in progression/.
    #[arg(long, requires = "capture")]
    snapshot: Option<String>,
    /// Include the exact skill files used for this render.
    #[arg(long, requires = "capture")]
    save_source: bool,
    /// Start the viewer with playback paused.
    #[arg(long, conflicts_with = "capture")]
    paused: bool,
}

#[derive(Clone, Copy)]
struct Shot {
    time: f32,
    camera: Camera,
}

impl Options {
    fn plan(&self) -> Result<Vec<Shot>> {
        self.camera.validate()?;
        let mut shots = Vec::new();
        if self.shot.is_empty() {
            ensure!(
                self.capture.is_some() || self.time.len() == 1,
                "multiple times require --capture"
            );
            ensure!(
                self.frames.is_none() || self.time.len() == 1,
                "--frames takes a single start time"
            );
            ensure!(
                self.fps.is_finite() && self.fps > 0.,
                "fps must be positive"
            );
            let angles = if self.yaws.is_empty() {
                std::slice::from_ref(&self.camera.yaw)
            } else {
                &self.yaws
            };
            for &yaw in angles {
                for &start in &self.time {
                    for i in 0..self.frames.unwrap_or(1) {
                        shots.push(Shot {
                            time: start + f32::from(i) / self.fps,
                            camera: Camera { yaw, ..self.camera },
                        });
                    }
                }
            }
        } else {
            for item in &self.shot {
                let fields = item
                    .split(',')
                    .map(|v| v.trim().parse::<f32>())
                    .collect::<Result<Vec<_>, _>>()
                    .with_context(|| format!("invalid --shot '{item}'"))?;
                ensure!(
                    (2..=4).contains(&fields.len()),
                    "expected --shot TIME,YAW[,PITCH[,ZOOM]]"
                );
                shots.push(Shot {
                    time: fields[0],
                    camera: Camera {
                        yaw: fields[1],
                        pitch: fields.get(2).copied().unwrap_or(self.camera.pitch),
                        zoom: fields.get(3).copied().unwrap_or(self.camera.zoom),
                        ..self.camera
                    },
                })
            }
        }
        for shot in &shots {
            shot.camera.validate()?;
            ensure!(
                shot.time.is_finite() && shot.time >= 0.,
                "expected a nonnegative, finite time"
            );
        }
        Ok(shots)
    }
}

fn main() -> Result<()> {
    let opts = Options::parse();
    let book = book::Book::locate(opts.root.clone())?;
    if opts.list {
        for id in book.ids() {
            println!("{id}  {}", book.revisions(&id).join("  "));
        }
        return Ok(());
    }
    let shots = opts.plan()?;
    let skill = book.load(&opts.skill, &opts.revision)?;
    if let Some(out) = &opts.capture {
        let size = [opts.width, opts.height];
        let dir = if opts.ui {
            let locale = language::Language::offline(
                opts.language.unwrap_or_else(language::Lang::detect),
                opts.language_picker,
            );
            player::capture_book(
                out,
                size,
                &shots,
                book.clone(),
                skill.clone(),
                opts.save_source,
                locale,
            )?
        } else {
            capture::run(out, size, &shots, opts.save_source, skill.clone())?
        };
        if let Some(name) = &opts.snapshot {
            let archive = book.archive(&skill, name)?;
            let frames = archive.join("frames");
            std::fs::create_dir(&frames)?;
            for f in dir.read_dir()? {
                let item = f?;
                if item.file_name() == "code" || item.file_name() == ".gitignore" {
                    continue;
                }
                std::fs::copy(item.path(), frames.join(item.file_name()))?;
            }
            println!("Archived {}", archive.display());
        }
        Ok(())
    } else {
        player::run(book, skill, shots[0], opts.paused)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn plan(args: &str) -> Result<Vec<Shot>> {
        Options::try_parse_from(std::iter::once("skillbook").chain(args.split_whitespace()))?.plan()
    }
    #[test]
    fn ordered_shots_and_time_grids() {
        let shots = plan("--capture frames --shot 2.45,-10 --shot 3.55,85,25,1.3").unwrap();
        assert_eq!(shots.len(), 2);
        assert_eq!(shots[0].camera.yaw, -10.);
        assert_eq!(shots[1].camera.zoom, 1.3);
        assert_eq!(shots[1].camera.pitch, 25.);
        let shots = plan("--capture frames --frames 8 --fps 24 --time 1 --yaws -20,40").unwrap();
        assert_eq!(shots.len(), 16);
        assert_eq!(shots[6].time, 1.25);
        assert_eq!(shots[8].time, 1.);
        assert_eq!(shots[8].camera.yaw, 40.);
        assert_eq!(
            plan("--capture frames --times 0,0.5,2 --yaws 0,30")
                .unwrap()
                .len(),
            6
        );
    }
    #[test]
    fn invalid_camera_or_capture_fails_before_gpu_start() {
        for line in [
            "--time 1,2",
            "--pitch NaN",
            "--zoom inf",
            "--yaw NaN",
            "--capture c --frames 0",
            "--capture c --frames 10 --fps 0",
            "--capture c --frames 2 --times 1,2",
            "--capture c --shot 3",
            "--capture c --shot 2,1,2,3,4",
            "--capture c --shot 1,1 --yaw 0",
            "--capture c --shot NaN,0",
            "--capture c --width 0",
        ] {
            assert!(plan(line).is_err(), "{line}");
        }
    }
}
