//! A second World clip has its own origin, scale and clock. Keep the original
//! keys intact, including the material parameters expressed in source space.
use anyhow::{Result, ensure};
use glam::{Mat4, Quat, Vec3};
use serde::{Deserialize, Serialize};

fn offset(text: &str) -> Result<[f32; 3], String> {
    let values = text
        .split(',')
        .map(str::parse)
        .collect::<Result<Vec<_>, _>>()
        .map_err(|_| "Expected three offsets in metres")?;
    values.try_into().map_err(|_| "Use X,Y,Z (Y is up)".into())
}

#[derive(Clone, Copy, Debug, PartialEq, clap::Args, Serialize, Deserialize)]
pub struct Placement {
    /// Start the World overlay later (seconds). Negative values skip its opening.
    #[arg(
        long,
        requires = "overlay",
        allow_negative_numbers = true,
        default_value_t = 0.
    )]
    pub delay: f32,
    /// Size multiplier for the entire World overlay.
    #[arg(long, requires = "overlay", default_value_t = 1.)]
    pub scale: f32,
    /// Turn the World overlay about the vertical axis, in degrees.
    #[arg(
        long,
        requires = "overlay",
        allow_negative_numbers = true,
        default_value_t = 0.
    )]
    pub heading: f32,
    /// Move the World overlay in metres, Y up.
    #[arg(long, requires="overlay", allow_hyphen_values=true, value_parser=offset,
          default_value="0,0,0", value_name="X,Y,Z")]
    pub offset: [f32; 3],
}

impl Default for Placement {
    fn default() -> Self {
        Self {
            delay: 0.,
            scale: 1.,
            heading: 0.,
            offset: [0.; 3],
        }
    }
}

impl Placement {
    pub fn validate(self) -> Result<()> {
        ensure!(
            (-3.99..=3.99).contains(&self.delay),
            "Delay must be between -3.99 and 3.99 seconds"
        );
        ensure!(
            (0.01..=100.).contains(&self.scale),
            "Overlay scale must be 0.01..100"
        );
        ensure!(
            (-360.0..=360.).contains(&self.heading),
            "Overlay heading must be -360..360 degrees"
        );
        ensure!(
            self.offset.iter().all(|x| x.abs() <= 600.),
            "Overlay offsets must be -600..600 metres"
        );
        Ok(())
    }

    pub fn rotation(self) -> Quat {
        Quat::from_rotation_y(self.heading.to_radians())
    }

    pub fn command(self, base: &str, overlay: &str) -> String {
        let Self {
            delay,
            scale,
            heading,
            offset: [x, y, z],
        } = self;
        format!(
            r#".\generalsfx.exe {base} --overlay {overlay} --delay {delay} --scale {scale} --heading {heading} --offset="{x},{y},{z}""#
        )
    }

    pub fn matrix(self) -> Mat4 {
        Mat4::from_scale_rotation_translation(
            Vec3::splat(self.scale),
            self.rotation(),
            self.offset.into(),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::Parser;
    #[test]
    fn copied_placement_can_be_reused_by_the_viewer_and_queue() -> Result<()> {
        let p = Placement {
            offset: [-1.75, 1.2, 0.],
            scale: 0.34,
            heading: -120.,
            delay: -0.4,
        };
        let text = p.command("magma", "eruption").replace('"', "");
        let args = crate::Args::try_parse_from(text.split_whitespace())?;
        args.validate()?;
        assert_eq!(args.placement, p);
        assert_eq!(args.overlay.as_deref(), Some("eruption"));
        assert_eq!(args.id.as_deref(), Some("magma"));
        Ok(())
    }
    #[test]
    fn offset_is_in_stage_metres_after_rotation_and_uniform_scale() {
        let p = Placement {
            offset: [0., 1., 3.],
            scale: 2.,
            heading: 90.,
            delay: 0.5,
        };
        let m = p.matrix();
        let end = m.transform_point3(Vec3::X);
        assert!(end.abs_diff_eq(Vec3::new(0., 1., 1.), 1e-5));
        assert!(m.inverse().transform_point3(end).abs_diff_eq(Vec3::X, 1e-5));
    }
}
