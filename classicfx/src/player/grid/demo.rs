//! Camera-independent, simultaneous slider moves for the 15-second grid capture.
use crate::{effect::Control, effects::Kind};

pub(super) const SECONDS: f32 = 15.;
pub(super) const FPS: f32 = 60.;
pub(super) const FRAMES: usize = (SECONDS * FPS) as usize;

pub(super) fn value(kind: Kind, c: &Control, initial: f32, time: f32) -> f32 {
    // Each track starts and ends at the manifest value. Offset the turning
    // points so the four panels change together without moving in lockstep.
    let keys = match c.key {
        "arc" => [(1.9, 78.), (5.1, 180.), (8.4, 96.), (11.9, 162.)],
        "width" => [(2.6, 1.02), (6.2, 0.26), (9.3, 0.98), (12.7, 0.46)],
        "sparks" if kind == Kind::ImpactFlash => [(2.2, 192.), (5.2, 40.), (9., 232.), (12.8, 72.)],
        "sparks" => [(3.2, 304.), (5.7, 32.), (9.8, 280.), (12.3, 56.)],
        "strands" => [(2.4, 2.), (5.8, 5.), (9.3, 1.), (12.4, 5.)],
        "branches" => [(3.1, 6.), (6.1, 1.), (8.6, 7.), (11.7, 2.)],
        "arc_width" => [(2.8, 1.95), (5.3, 0.75), (9.1, 2.25), (12.8, 0.8)],
        "leaves" => [(3.6, 76.), (6.5, 12.), (9.8, 65.), (12.8, 20.)],
        "leaf_size" => [(2.8, 0.3), (6.3, 0.75), (9.2, 0.35), (12., 0.65)],
        "gold_share" => [(3.1, 85.), (7., 5.), (10.6, 95.), (13.2, 10.)],
        "core_heat" => [(2.3, 0.67), (5.7, 1.), (8.8, 0.62), (12.4, 0.95)],
        "radius" => [(3.1, 0.66), (5.9, 0.31), (9.3, 0.63), (12.2, 0.37)],
        "trail_length" => [(2.7, 1.15), (6., 3.5), (9.2, 1.5), (12.5, 3.3)],
        "spread_angle" => [(2.8, 45.), (6.1, 165.), (9.7, 60.), (12.4, 155.)],
        "launch_speed" => [(3.1, 12.5), (6.6, 6.), (9.6, 13.5), (12.9, 7.)],
        "wave_speed" => [(2.9, 8.), (6.3, 3.), (9.7, 7.5), (12.3, 3.5)],
        "cracks" => [(3.4, 20.), (6.7, 5.), (10., 22.), (12.6, 7.)],
        "rock_height" => [(2.5, 1.55), (5.6, 0.4), (9.1, 1.4), (12.8, 0.5)],
        "spin" => {
            let angle = std::f32::consts::TAU * 2. * time / SECONDS;
            return c.snap(initial + 216. * angle.sin());
        }
        "top_ratio" => [(2.4, 3.4), (6.1, 0.8), (9.2, 3.25), (12.6, 1.2)],
        "spirals" => [(3.3, 6.), (6.7, 2.), (10., 7.), (13., 2.)],
        "crystals" => [(2.7, 11.), (6., 5.), (9.3, 10.), (12.8, 4.)],
        "spacing" => [(2.4, 0.31), (5.8, 0.62), (9.1, 0.48), (12.4, 0.61)],
        "spawn_delay" => [(2.8, 0.11), (6.4, 0.), (9.2, 0.09), (12.3, 0.02)],
        "spread_speed" => [(3.5, 0.75), (6.5, 0.2), (9.7, 0.7), (12.5, 0.25)],
        "smoke_height" => [(2.6, 2.1), (5.8, 0.65), (9.2, 2.25), (12.3, 0.8)],
        "wind_speed" => [(3.1, 0.05), (6.6, 1.0), (9.6, 0.15), (12.7, 0.85)],
        _ => return initial,
    };
    if time <= 0. || time >= SECONDS {
        return initial;
    }
    let mut start = (0., initial);
    for end in keys.into_iter().chain([(SECONDS, initial)]) {
        if time <= end.0 {
            let t = (time - start.0) / (end.0 - start.0);
            return c.snap(start.1 + (end.1 - start.1) * t * t * (3. - 2. * t));
        }
        start = end;
    }
    initial
}

fn retime(time: f32, points: &[(f32, f32)]) -> f32 {
    let t = time.rem_euclid(points.last().unwrap().0);
    let i = points.partition_point(|&(at, _)| at <= t);
    let (a, from) = points[i - 1];
    let (b, to) = points[i];
    from + (to - from) * ((t - a) / (b - a))
}

pub(super) fn sample(kind: Kind, t: f32) -> f32 {
    // Linger on the two contacts and on the flying fireball while tuning.
    // These edits affect the capture clock only, never the source effects.
    match kind {
        Kind::CrescentSlash => retime(
            t,
            &[
                (0., 0.),
                (0.24, 0.012),
                (0.36, 0.11),
                (0.5, 0.18),
                (0.74, 0.192),
                (0.86, 0.29),
                (1.04, 0.73),
                (1.25, 0.8),
            ],
        ),
        Kind::ChainLightning => t * (16. / SECONDS),
        Kind::HealingLight => t * (12. / SECONDS),
        Kind::ImpactFlash => retime(
            t,
            &[
                (0., 0.),
                (0.38, 0.088),
                (0.68, 0.24),
                (0.79, 0.68),
                (1., 0.75),
            ],
        ),
        Kind::GroundSlam => retime(
            t,
            &[
                (0., 0.),
                (0.9, 0.45),
                (1.65, 1.02),
                (2.20, 2.28),
                (2.5, 2.5),
            ],
        ),
        Kind::IceSpikes => retime(
            t,
            &[(0., 0.), (1.6, 1.17), (2.23, 2.02), (2.35, 2.58), (3., 3.)],
        ),
        Kind::Fireball => retime(
            t,
            &[
                (0., 0.),
                (0.44, 0.21),
                (1.02, 0.94),
                (1.32, 1.44),
                (1.83, 1.99),
                (3., 2.4),
            ],
        ),
        _ => t,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::effect::Effect;
    use clap::Parser;

    #[test]
    fn simultaneous_tracks_are_valid_and_loop() -> anyhow::Result<()> {
        let args = crate::Args::try_parse_from(["classicfx"])?;
        assert_eq!(FRAMES, 900);
        for id in crate::effect::discover(&args.root)? {
            let mut fx = Effect::load(&args.root.join(&id))?.settings;
            let Some(panel) = super::super::PANELS.iter().find(|p| p.kind == fx.kind) else {
                continue;
            };
            let end = sample(fx.kind, SECONDS) / fx.duration;
            assert!((end - end.round()).abs() < 0.0001, "{id}");
            for (key, _) in panel.sliders {
                let c = fx.kind.controls().iter().find(|c| c.key == key).unwrap();
                let default = fx.defaults[key];
                assert_eq!(value(fx.kind, c, default, 0.), default);
                assert_eq!(value(fx.kind, c, default, SECONDS), default);
                assert_ne!(value(fx.kind, c, default, 2.), default, "{key}");
                for frame in 0..=FRAMES {
                    let time = frame as f32 / FPS;
                    let previous = fx.param(key);
                    fx.set(key, value(fx.kind, c, default, time))?;
                    if key == "spin" {
                        fx.anchor_spin(previous, time);
                    }
                }
                assert!(fx.spin_offset.min(360. - fx.spin_offset) < 0.01);
            }
        }
        Ok(())
    }
}
