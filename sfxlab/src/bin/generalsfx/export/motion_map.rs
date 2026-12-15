//! GPU handoff. Four neighbouring RGB8 texels store three complete IEEE-754
//! numbers. There is no alpha channel for importers to premultiply or trim.
//! The map never participates in the Rust viewer, which samples GFX2 directly.
use crate::clip::{Clip, Kind};
use anyhow::{Result, ensure};
use glam::Vec3;
use image::{
    ImageEncoder, RgbImage,
    codecs::png::{CompressionType, FilterType, PngEncoder},
};
use std::{fs, io::BufWriter, path::Path};

const GROUPS_PER_ROW: usize = 256;
const GROUPS_PER_KEY: usize = 7;
const MARKER: f32 = 1979.25;
const READER: &str = include_str!("../../../../general/tools/ReadMotion.hlsl");

fn to_cm(p: Vec3) -> Vec3 {
    super::z_up(p) * 100.
}

fn map(clip: &Clip, curve: &[[f32; 2]]) -> Result<RgbImage> {
    let tracks = &clip.tracks;
    // The common constant-one curve needs no lookups.
    let curve = if curve.iter().all(|k| k[1] == 1.) {
        &[][..]
    } else {
        curve
    };
    ensure!(
        curve.len() <= 4096,
        "Too many master curve keys for the GPU motion map"
    );
    let mut first = 1 + 3 * tracks.len() + curve.len();
    let total = first
        + tracks
            .iter()
            .map(|t| t.keys.len() * GROUPS_PER_KEY)
            .sum::<usize>();
    let rows = total.div_ceil(GROUPS_PER_ROW).next_power_of_two();
    ensure!(rows <= 4096, "Motion map is too tall");
    let mut image = RgbImage::new((4 * GROUPS_PER_ROW) as u32, rows as u32);
    let mut pixels = image.as_mut().as_chunks_mut::<12>().0.iter_mut();
    let mut push = |v: [f32; 3]| {
        let group = pixels.next().expect("precomputed motion map size");
        let [r, g, b] = v.map(f32::to_le_bytes);
        for (i, pixel) in group.as_chunks_mut::<3>().0.iter_mut().enumerate() {
            *pixel = [r[i], g[i], b[i]];
        }
    };
    push([MARKER, tracks.len() as f32, curve.len() as f32]);
    for t in tracks {
        let kind = match t.kind {
            Kind::Sprite => 0.,
            Kind::Beam => 1.,
            Kind::Plane => 2.,
            Kind::Mesh => 3.,
            Kind::Light => 4.,
            Kind::Flash => 5.,
        };
        push([t.start, t.end, first as f32]);
        push([t.keys.len() as f32, t.layer as f32, kind]);
        let mesh = if t.kind == Kind::Mesh {
            t.mesh as f32
        } else {
            -1.
        };
        push([mesh, t.add as u8 as f32, t.transparent as u8 as f32]);
        first += t.keys.len() * GROUPS_PER_KEY;
    }
    for &[time, value] in curve {
        push([time, value, 0.]);
    }
    for t in tracks {
        for k in &t.keys {
            let size = if t.kind == Kind::Mesh {
                super::z_up(k.s)
            } else {
                k.s * 100.
            };
            let p = to_cm(k.p);
            let q = to_cm(k.q);
            ensure!(
                size.is_finite() && p.is_finite() && q.is_finite(),
                "Centimetre conversion overflow"
            );
            push(p.to_array());
            push(q.to_array());
            push(size.to_array());
            push(k.r.to_array());
            push(k.c.to_array());
            push([k.a, k.frame, k.fx.x]);
            push([k.fx.y, k.fx.z, k.fx.w]);
        }
    }
    debug_assert_eq!(pixels.len() + total, rows * GROUPS_PER_ROW);
    Ok(image)
}

pub fn write(dir: &Path, id: &str, clip: &Clip, curve: &[[f32; 2]]) -> Result<(u32, u32)> {
    let texture = map(clip, curve)?;
    let (w, h) = texture.dimensions();
    let mut out = BufWriter::new(fs::File::create(dir.join(format!("{id}_motion.png")))?);
    PngEncoder::new_with_quality(&mut out, CompressionType::Best, FilterType::NoFilter)
        .write_image(&texture, w, h, image::ExtendedColorType::Rgb8)?;
    std::io::Write::flush(&mut out)?;
    fs::write(dir.join("ReadMotion.hlsl"), READER)?;
    Ok((w, h))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{Args, data::Effect};
    use clap::Parser;

    #[test]
    fn maps_preserve_all_tracks_and_their_key_ranges() -> Result<()> {
        let args = Args::try_parse_from(["generalsfx"])?;
        for id in ["meteor", "flametail", "smoke", "uplift"] {
            let effect = Effect::load(&args.root, id)?;
            let clip = effect.clip.as_ref().unwrap();
            let texture = map(clip, &effect.info.curve)?;
            assert!(texture.height().is_power_of_two());
            let read = |index: usize| -> [f32; 3] {
                let group = &texture.as_raw()[12 * index..][..12];
                std::array::from_fn(|c| {
                    f32::from_le_bytes(std::array::from_fn(|b| group[3 * b + c]))
                })
            };
            let [tag, n, curve] = read(0);
            assert_eq!(tag, MARKER);
            assert_eq!(n as usize, clip.tracks.len());
            if curve > 0. {
                for (i, &[time, value]) in effect.info.curve.iter().enumerate() {
                    assert_eq!(read(1 + 3 * clip.tracks.len() + i), [time, value, 0.]);
                }
            }
            let mut cursor = 1 + 3 * clip.tracks.len() + curve as usize;
            for (i, t) in clip.tracks.iter().enumerate() {
                assert_eq!(read(1 + 3 * i), [t.start, t.end, cursor as f32]);
                assert_eq!(read(2 + 3 * i)[0], t.keys.len() as f32);
                assert_eq!(read(2 + 3 * i)[1], t.layer as f32);
                for k in &t.keys {
                    assert_eq!(read(cursor), to_cm(k.p).to_array());
                    assert_eq!(read(cursor + 1), to_cm(k.q).to_array());
                    assert_eq!(read(cursor + 3), k.r.to_array());
                    assert_eq!(read(cursor + 4), k.c.to_array());
                    assert_eq!(read(cursor + 5), [k.a, k.frame, k.fx.x]);
                    assert_eq!(read(cursor + 6), [k.fx.y, k.fx.z, k.fx.w]);
                    cursor += 7;
                }
            }
        }
        Ok(())
    }
}
