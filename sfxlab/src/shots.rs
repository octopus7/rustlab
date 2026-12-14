use crate::render::Camera;
use anyhow::{Context, Result, ensure};

#[derive(clap::Args)]
pub struct Options {
    /// Animation times in seconds, comma-separated. All times use every yaw.
    #[arg(
        long,
        visible_alias = "times",
        requires = "capture",
        value_delimiter = ',',
        default_value = "2"
    )]
    time: Vec<f32>,
    /// Comma-separated orbit angles in degrees, e.g. 0,90,180.
    #[arg(
        long,
        requires = "capture",
        conflicts_with = "yaw",
        value_delimiter = ','
    )]
    yaws: Vec<f32>,
    /// One exact shot, repeat in order. Pitch and zoom default to the camera settings.
    #[arg(long, requires = "capture", conflicts_with_all = ["time", "yaw", "yaws", "frames"], value_name = "TIME,YAW[,PITCH[,ZOOM]]")]
    shot: Vec<String>,
    /// Render a sequence beginning at --time, one sequence per yaw.
    #[arg(long, requires = "capture", value_parser = clap::value_parser!(u16).range(1..))]
    frames: Option<u16>,
    /// Sequence frame rate.
    #[arg(long, requires = "frames", default_value_t = 30.0)]
    fps: f32,
}

#[derive(Clone, Copy)]
pub struct Shot {
    pub time: f32,
    pub camera: Camera,
}

impl Options {
    pub fn plan(self, camera: Camera) -> Result<Vec<Shot>> {
        let mut shots = Vec::new();
        if self.shot.is_empty() {
            let mut times = self.time;
            if let Some(count) = self.frames {
                ensure!(times.len() == 1, "--frames takes one start time");
                ensure!(
                    self.fps.is_finite() && self.fps > 0.0,
                    "expected a positive frame rate"
                );
                let start = times[0];
                times = (0..count)
                    .map(|i| start + f32::from(i) / self.fps)
                    .collect();
            }
            let mut angles = self.yaws;
            if angles.is_empty() {
                angles.push(camera.yaw);
            }
            for yaw in angles {
                for &time in &times {
                    shots.push(Shot {
                        time,
                        camera: Camera { yaw, ..camera },
                    });
                }
            }
        } else {
            for spec in self.shot {
                let values = spec
                    .split(',')
                    .map(|s| s.trim().parse::<f32>())
                    .collect::<Result<Vec<_>, _>>()
                    .with_context(|| format!("invalid --shot {spec}"))?;
                ensure!(
                    (2..=4).contains(&values.len()),
                    "expected --shot TIME,YAW[,PITCH[,ZOOM]]"
                );
                shots.push(Shot {
                    time: values[0],
                    camera: Camera {
                        yaw: values[1],
                        pitch: values.get(2).copied().unwrap_or(camera.pitch),
                        zoom: values.get(3).copied().unwrap_or(camera.zoom),
                    },
                });
            }
        }
        for shot in &shots {
            ensure!(
                shot.time.is_finite() && shot.time >= 0.0,
                "invalid capture time"
            );
            shot.camera.validate()?;
        }
        Ok(shots)
    }
}
