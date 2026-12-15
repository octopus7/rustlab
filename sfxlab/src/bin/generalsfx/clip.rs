//! Baked GFX2 world motion and the corresponding multi-object triangle file.
use std::{
    fs::File,
    io::{BufRead, BufReader, ErrorKind, Read},
    path::Path,
};

use anyhow::{Context, Result, bail, ensure};
use flate2::bufread::ZlibDecoder;
use glam::{FloatExt, Vec2, Vec3, Vec4};

const DURATION: f32 = 4.0;
const SHOTS: usize = 121;
const MAX_TRACKS: usize = 8192;
const MAX_KEYS: usize = 80_000;
const MAX_ACTIVE_TRIANGLES: usize = 250_000;

#[derive(Debug)]
pub struct Clip {
    pub tracks: Vec<Track>,
    pub models: Vec<Vec<Triangle>>,
    pub camera: Vec<Shot>,
}

#[derive(Clone, Copy, Debug)]
pub struct Triangle {
    pub points: [Vec3; 3],
    pub uv: [Vec2; 3],
}

#[derive(Clone, Copy, Debug)]
pub struct Shot {
    pub eye: Vec3,
    pub aim: Vec3,
    pub fov: f32,
    pub roll: f32,
}

#[derive(Debug)]
pub struct Track {
    pub layer: usize,
    pub kind: Kind,
    pub add: bool,
    pub transparent: bool,
    pub mesh: usize,
    pub start: f32,
    pub end: f32,
    pub keys: Vec<Key>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Sprite,
    Beam,
    Plane,
    Mesh,
    Light,
    Flash,
}

#[derive(Clone, Copy, Debug)]
pub struct Key {
    pub p: Vec3,
    pub q: Vec3,
    pub s: Vec3,
    pub r: Vec3,
    pub c: Vec3,
    pub a: f32,
    pub frame: f32,
    pub fx: Vec4,
}

// Samples include both endpoints. Keep the last sample at exactly u == 1.
fn segment<T: Copy>(keys: &[T], u: f32) -> (T, T, f32) {
    let x = u * (keys.len() - 1) as f32;
    let i = (x as usize).min(keys.len() - 2);
    (keys[i], keys[i + 1], x - i as f32)
}

impl Track {
    pub fn sample(&self, t: f32) -> Option<Key> {
        if !(self.start..=self.end).contains(&t) {
            return None;
        }
        let (a, b, u) = segment(&self.keys, (t - self.start) / (self.end - self.start));
        Some(Key {
            p: a.p.lerp(b.p, u),
            q: a.q.lerp(b.q, u),
            s: a.s.lerp(b.s, u),
            r: a.r.lerp(b.r, u),
            c: a.c.lerp(b.c, u),
            a: a.a.lerp(b.a, u),
            frame: a.frame.lerp(b.frame, u),
            fx: a.fx.lerp(b.fx, u),
        })
    }
}

impl Clip {
    pub fn shot(&self, t: f32) -> Shot {
        let (a, b, u) = segment(&self.camera, (t / DURATION).clamp(0., 1.));
        Shot {
            eye: a.eye.lerp(b.eye, u),
            aim: a.aim.lerp(b.aim, u),
            fov: a.fov.lerp(b.fov, u),
            roll: a.roll.lerp(b.roll, u),
        }
    }

    pub fn load(dir: &Path, layers: usize, atlas: [u32; 2]) -> Result<Self> {
        let motion = dir.join("motion.bin");
        let (camera, tracks) = File::open(&motion)
            .map_err(anyhow::Error::from)
            .and_then(|file| read_motion(file, layers, atlas))
            .with_context(|| motion.display().to_string())?;
        let obj = dir.join("mesh.obj");
        let models = match File::open(&obj) {
            Ok(file) => read_models(file).with_context(|| obj.display().to_string())?,
            Err(e) if e.kind() == ErrorKind::NotFound => Vec::new(),
            Err(e) => return Err(e).with_context(|| obj.display().to_string()),
        };
        check_instances(&tracks, &models).with_context(|| dir.display().to_string())?;
        Ok(Self {
            tracks,
            models,
            camera,
        })
    }
}

fn check_instances(tracks: &[Track], models: &[Vec<Triangle>]) -> Result<()> {
    // A single small OBJ can be instanced thousands of times. Count overlapping
    // tracks only, with starts before ends at ties (both endpoints are drawn).
    let mut events = Vec::new();
    for (i, track) in tracks.iter().enumerate() {
        if track.kind == Kind::Mesh {
            let count = models
                .get(track.mesh)
                .with_context(|| format!("Track {i} references missing mesh{}", track.mesh))?
                .len();
            events.push((track.start, false, count));
            events.push((track.end, true, count));
        }
    }
    events.sort_unstable_by(|a, b| a.0.total_cmp(&b.0).then(a.1.cmp(&b.1)));
    let mut active = 0;
    for (t, end, count) in events {
        if end {
            active -= count;
        } else {
            active += count;
            ensure!(
                active <= MAX_ACTIVE_TRIANGLES,
                "Over {MAX_ACTIVE_TRIANGLES} active mesh triangles at {t}s"
            );
        }
    }
    Ok(())
}

fn read_motion(
    input: impl Read,
    layers: usize,
    atlas: [u32; 2],
) -> Result<(Vec<Shot>, Vec<Track>)> {
    let tiles = atlas[0]
        .checked_mul(atlas[1])
        .filter(|&n| n > 0)
        .context("Invalid atlas dimensions")?;
    // Stream the decompressed records directly. Each count is checked before
    // allocating, and even pathological compressed input is bounded.
    let mut source = BufReader::new(input.take(8 * 1024 * 1024 + 1));
    let mut data = Motion(BufReader::new(ZlibDecoder::new(&mut source)));
    ensure!(
        data.word()? == u32::from_le_bytes(*b"GFX2"),
        "Expected GFX2 motion"
    );
    ensure!(
        data.word()? as usize == SHOTS,
        "Expected {SHOTS} camera samples"
    );
    let mut camera = Vec::with_capacity(SHOTS);
    for i in 0..SHOTS {
        camera.push(data.shot().with_context(|| format!("Camera sample {i}"))?);
    }
    let count = data.word()? as usize;
    ensure!(
        (1..=MAX_TRACKS).contains(&count),
        "Expected 1..{MAX_TRACKS} tracks"
    );
    let mut tracks = Vec::with_capacity(count);
    let mut remaining = MAX_KEYS;
    for i in 0..count {
        tracks.push(
            data.track(layers, tiles, &mut remaining)
                .with_context(|| format!("Track {i}"))?,
        );
    }
    ensure!(data.0.fill_buf()?.is_empty(), "Trailing GFX2 records");
    ensure!(
        source.get_ref().limit() > 0 && source.fill_buf()?.is_empty(),
        "Oversized or trailing zlib data"
    );
    Ok((camera, tracks))
}

struct Motion<R>(R);

impl<R: Read> Motion<R> {
    fn word(&mut self) -> Result<u32> {
        let mut bytes = [0; 4];
        self.0.read_exact(&mut bytes)?;
        Ok(u32::from_le_bytes(bytes))
    }

    fn number(&mut self) -> Result<f32> {
        let value = f32::from_bits(self.word()?);
        ensure!(value.is_finite(), "Non-finite motion value");
        Ok(value)
    }

    fn vector(&mut self) -> Result<Vec3> {
        Ok(Vec3::new(self.number()?, self.number()?, self.number()?))
    }

    fn shot(&mut self) -> Result<Shot> {
        let eye = self.vector()?;
        let aim = self.vector()?;
        let fov = self.number()?;
        let roll = self.number()?;
        ensure!(eye.y >= 0.12, "Camera below minimum height");
        ensure!(
            (aim - eye).cross(Vec3::Y).try_normalize().is_some(),
            "Invalid camera direction"
        );
        ensure!(fov > 0. && fov < 180., "Invalid vertical FOV");
        Ok(Shot {
            eye,
            aim,
            fov,
            roll,
        })
    }

    fn track(&mut self, layers: usize, tiles: u32, remaining: &mut usize) -> Result<Track> {
        let layer = self.word()? as usize;
        ensure!(layer < layers, "Invalid layer {layer}");
        let kind = match self.word()? {
            0 => Kind::Sprite,
            1 => Kind::Beam,
            2 => Kind::Plane,
            3 => Kind::Mesh,
            4 => Kind::Light,
            5 => Kind::Flash,
            other => bail!("Unknown track kind {other}"),
        };
        let flags = self.word()?;
        ensure!(flags & !3 == 0, "Unknown flags {flags}");
        let mesh = self.word()? as usize;
        ensure!(
            kind == Kind::Mesh || mesh == 0,
            "Unexpected mesh index {mesh}"
        );
        let start = self.number()?;
        let end = self.number()?;
        ensure!(
            0. <= start && start < end && end <= DURATION,
            "Invalid lifetime {start}..{end}"
        );
        let count = self.word()? as usize;
        ensure!((2..=513).contains(&count), "Invalid sample count {count}");
        ensure!(count <= *remaining, "More than {MAX_KEYS} keys");
        *remaining -= count;
        let mut keys = Vec::with_capacity(count);
        for i in 0..count {
            let key = Key {
                p: self.vector()?,
                q: self.vector()?,
                s: self.vector()?,
                r: self.vector()?,
                c: self.vector()?,
                a: self.number()?,
                frame: self.number()?,
                fx: self.vector()?.extend(self.number()?),
            };
            ensure!((0.0..=1.0).contains(&key.a), "Invalid opacity at key {i}");
            if matches!(kind, Kind::Sprite | Kind::Beam | Kind::Plane) {
                ensure!(
                    (0.0..=(tiles - 1) as f32).contains(&key.frame),
                    "Frame outside atlas at key {i}"
                );
            }
            keys.push(key);
        }
        Ok(Track {
            layer,
            kind,
            add: flags & 1 != 0,
            transparent: flags & 2 != 0,
            mesh,
            start,
            end,
            keys,
        })
    }
}

fn read_models(input: impl Read) -> Result<Vec<Vec<Triangle>>> {
    const MAX_BYTES: u64 = 32 * 1024 * 1024;
    let mut text = String::new();
    input.take(MAX_BYTES + 1).read_to_string(&mut text)?;
    ensure!(text.len() as u64 <= MAX_BYTES, "OBJ exceeds 32 MiB");
    // OBJ indices are global. Positions and UVs advance independently because
    // an object with projected coordinates contributes no vt records.
    let mut vertices = Vec::new();
    let mut uv = Vec::new();
    let mut models: Vec<Vec<Triangle>> = Vec::new();
    let mut faces = 0;
    for (i, raw) in text.lines().enumerate() {
        let line = i + 1;
        let mut fields = raw
            .split('#')
            .next()
            .unwrap_or_default()
            .split_ascii_whitespace();
        let Some(record) = fields.next() else {
            continue;
        };
        let mut next = || {
            fields
                .next()
                .with_context(|| format!("Missing field on line {line}"))
        };
        let mut coord = || -> Result<f32> {
            let n = next()?
                .parse::<f32>()
                .with_context(|| format!("Invalid coordinate on line {line}"))?;
            ensure!(n.is_finite(), "Non-finite coordinate on line {line}");
            Ok(n)
        };
        match record {
            "o" => {
                ensure!(models.len() < MAX_TRACKS, "Too many objects");
                ensure!(
                    !models.last().is_some_and(Vec::is_empty),
                    "Empty object before line {line}"
                );
                let name = format!("mesh{}", models.len());
                ensure!(next()? == name, "Expected object {name} on line {line}");
                models.push(Vec::new());
            }
            "v" => {
                ensure!(vertices.len() < 500_000, "Too many vertices");
                vertices.push(Vec3::new(coord()?, coord()?, coord()?));
            }
            "vt" => {
                ensure!(uv.len() < 500_000, "Too many texture coordinates");
                uv.push(Vec2::new(coord()?, coord()?));
            }
            "f" => {
                ensure!(faces < 200_000, "Too many faces");
                let model = models
                    .last_mut()
                    .with_context(|| format!("Missing object before line {line}"))?;
                let face = triangle([next()?, next()?, next()?], &vertices, &uv)
                    .with_context(|| format!("Invalid face on line {line}"))?;
                model.push(face);
                faces += 1;
            }
            _ => bail!("Unsupported OBJ record on line {line}"),
        }
        ensure!(fields.next().is_none(), "Extra fields on line {line}");
    }
    ensure!(
        models.last().is_some_and(|m| !m.is_empty()),
        "Expected a nonempty mesh object"
    );
    Ok(models)
}

fn obj_index<T: Copy>(field: &str, values: &[T]) -> Result<T> {
    field
        .parse::<usize>()
        .ok()
        .and_then(|n| n.checked_sub(1))
        .and_then(|i| values.get(i))
        .copied()
        .context("Invalid one-based OBJ index")
}

fn triangle(corners: [&str; 3], vertices: &[Vec3], texcoords: &[Vec2]) -> Result<Triangle> {
    let mut points = [Vec3::ZERO; 3];
    let mut uv = [Vec2::ZERO; 3];
    let textured = corners[0].contains('/');
    for (i, corner) in corners.into_iter().enumerate() {
        let mut fields = corner.split('/');
        points[i] = obj_index(fields.next().unwrap_or_default(), vertices)?;
        if textured {
            uv[i] = obj_index(fields.next().context("Missing UV index")?, texcoords)?;
        }
        ensure!(
            fields.next().is_none(),
            "Expected v/vt or bare indices throughout the face"
        );
    }
    if !textured {
        let [a, b, c] = points;
        let n = (b - a).cross(c - a).abs();
        uv = if n.x >= n.y && n.x >= n.z {
            points.map(|p| Vec2::new(p.z, p.y))
        } else if n.y >= n.z {
            points.map(|p| Vec2::new(p.x, p.z))
        } else {
            points.map(Vec3::truncate)
        };
    }
    Ok(Triangle { points, uv })
}

#[cfg(test)]
mod tests {
    use super::*;
    use flate2::{Compression, write::ZlibEncoder};
    use std::io::Write;

    const TRACK: usize = 3 + 121 * 8;

    fn fixture() -> Vec<u32> {
        let mut words = vec![u32::from_le_bytes(*b"GFX2"), 121];
        for i in 0..=120 {
            let x = i as f32;
            words.extend([x, 2., 10., 0., 1., 0., 40. + x, -x].map(f32::to_bits));
        }
        words.extend([1, 1, 0, 3, 0, 1f32.to_bits(), 3f32.to_bits(), 3]);
        for x in [0., 1., 3.] {
            words.extend([x, 1., 2.].map(f32::to_bits));
            words.extend((3..=14).map(|n| (n as f32).to_bits()));
            words.extend([x / 4., x, 15., 16., 17., -x].map(f32::to_bits));
        }
        words
    }

    fn packed(words: &[u32]) -> Result<Vec<u8>> {
        let mut encoder = ZlibEncoder::new(Vec::new(), Compression::fast());
        let bytes: Vec<u8> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
        encoder.write_all(&bytes)?;
        Ok(encoder.finish()?)
    }

    #[test]
    fn gfx2_preserves_channels_and_interpolates_in_seconds() -> Result<()> {
        let (camera, tracks) = read_motion(&packed(&fixture())?[..], 3, [2, 2])?;
        let clip = Clip {
            camera,
            tracks,
            models: vec![],
        };
        let shot = clip.shot(0.25);
        assert_eq!(shot.eye, Vec3::new(7.5, 2., 10.));
        assert_eq!(shot.aim, Vec3::Y);
        assert_eq!((shot.fov, shot.roll), (47.5, -7.5));
        assert_eq!((clip.shot(-1.).eye.x, clip.shot(5.).eye.x), (0., 120.));
        let track = &clip.tracks[0];
        assert_eq!((track.kind, track.layer), (Kind::Sprite, 1));
        assert!(track.add && track.transparent);
        assert!(track.sample(0.99).is_none() && track.sample(3.01).is_none());
        assert_eq!(track.sample(1.).unwrap().frame, 0.);
        assert_eq!(track.sample(3.).unwrap().frame, 3.);
        let key = track.sample(2.5).unwrap();
        assert_eq!(key.p, Vec3::new(2., 1., 2.));
        assert_eq!(key.q, Vec3::new(3., 4., 5.));
        assert_eq!(key.s, Vec3::new(6., 7., 8.));
        assert_eq!(key.r, Vec3::new(9., 10., 11.));
        assert_eq!(key.c, Vec3::new(12., 13., 14.));
        assert_eq!((key.a, key.frame), (0.5, 2.));
        assert_eq!(key.fx, Vec4::new(15., 16., 17., -2.));
        Ok(())
    }

    #[test]
    fn track_types_use_atlas_bounds_only_for_textured_quads() -> Result<()> {
        let mut words = fixture();
        for (index, kind) in [
            Kind::Sprite,
            Kind::Beam,
            Kind::Plane,
            Kind::Mesh,
            Kind::Light,
            Kind::Flash,
        ]
        .into_iter()
        .enumerate()
        {
            words[TRACK + 1] = index as u32;
            let bytes = packed(&words)?;
            let (_, tracks) = read_motion(&bytes[..], 3, [2, 2])?;
            assert_eq!(tracks[0].kind, kind);
            assert_eq!(read_motion(&bytes[..], 3, [1, 1]).is_err(), index < 3);
        }
        Ok(())
    }

    #[test]
    fn rejects_malformed_motion_and_invalid_counts() -> Result<()> {
        let fails = |data: &[u8]| read_motion(data, 3, [2, 2]).is_err();
        for (offset, value) in [
            (0, 0),
            (1, u32::MAX),
            (3, 0),
            (4, 0),
            (8, 180f32.to_bits()),
            (TRACK - 1, u32::MAX),
            (TRACK, 3),
            (TRACK + 1, 6),
            (TRACK + 2, 4),
            (TRACK + 3, 1),
            (TRACK + 4, 3f32.to_bits()),
            (TRACK + 6, 1),
            (TRACK + 6, 514),
            (TRACK + 7 + 15, 2f32.to_bits()),
            (TRACK + 7 + 16, 4f32.to_bits()),
            (TRACK + 7 + 20, f32::NAN.to_bits()),
        ] {
            let mut words = fixture();
            words[offset] = value;
            assert!(fails(&packed(&words)?), "accepted word {offset} = {value}");
        }
        let mut words = fixture();
        let mut bytes = packed(&words)?;
        assert!(read_motion(&bytes[..], 3, [u32::MAX, 2]).is_err());
        assert!(fails(&bytes[..bytes.len() - 1]));
        bytes.push(0);
        assert!(fails(&bytes));
        words.push(0);
        assert!(fails(&packed(&words)?));
        assert!(fails(&packed(&words[..words.len() - 2])?));
        Ok(())
    }

    #[test]
    fn independent_obj_indices_and_dominant_axis_projection() -> Result<()> {
        let models = read_models(
            &b"o mesh0
            v 0 0 0\nv 2 0 0\nv 0 3 0\nv 0 0 4
            f 1 2 3 # XY\nf 1 2 4\nf 1 4 3
            o mesh1
            v 1 1 0\nv 2 1 0\nv 1 2 0
            vt 1 1\nvt 0 1\nvt 0 0
            f 7/2 6/1 5/3"[..],
        )?;
        assert_eq!(models[0][0].uv, [Vec2::ZERO, 2. * Vec2::X, 3. * Vec2::Y]);
        assert_eq!(models[0][1].uv, [Vec2::ZERO, 2. * Vec2::X, 4. * Vec2::Y]);
        assert_eq!(models[0][2].uv, [Vec2::ZERO, 4. * Vec2::X, 3. * Vec2::Y]);
        assert_eq!(models[1][0].points[0], Vec3::new(1., 2., 0.));
        assert_eq!(models[1][0].uv, [Vec2::Y, Vec2::ONE, Vec2::ZERO]);
        Ok(())
    }

    #[test]
    fn rejects_missing_objects_bad_indices_and_unsupported_faces() {
        let base = "o mesh0\nv 0 0 0\nv 1 0 0\nv 0 1 0\nvt 1 0\n";
        assert!(read_models(&b"v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3"[..]).is_err());
        for tail in [
            "",
            "f 0 2 3",
            "f 1 2 4",
            "f 1 2/1 3",
            "f 1/1 2 3/1",
            "f 1/1 2/1 3/2",
            "f 1 2 3 4",
            "f 1/1/1 2/1/1 3/1/1",
            "vn 0 1 0\nf 1 2 3",
            "v NaN 0 0\nf 1 2 3",
            "f 1 2 3\no mesh2\nf 1 2 3",
            "f 1 2 3\no mesh1",
        ] {
            assert!(
                read_models(format!("{base}{tail}").as_bytes()).is_err(),
                "{tail}"
            );
        }
    }

    #[test]
    fn limits_instanced_faces_including_shared_endpoints() {
        let mesh = vec![
            Triangle {
                points: [Vec3::ZERO; 3],
                uv: [Vec2::ZERO; 3]
            };
            1000
        ];
        let mut tracks: Vec<_> = (0..=250)
            .map(|_| Track {
                layer: 0,
                kind: Kind::Mesh,
                add: false,
                transparent: false,
                mesh: 0,
                start: 0.,
                end: 1.,
                keys: vec![],
            })
            .collect();
        assert!(check_instances(&tracks, &[]).is_err());
        let models = [mesh];
        tracks[250].start = 1.01;
        tracks[250].end = 2.;
        assert!(check_instances(&tracks, &models).is_ok());
        tracks[250].start = 1.;
        assert!(check_instances(&tracks, &models).is_err());
    }
}
