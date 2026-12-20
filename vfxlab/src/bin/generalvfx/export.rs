//! Asset handoff. The original material stays available as a reference.
//! No editor, GPU, or engine installation is required to build a package.
mod motion_map;
mod ue58;

use crate::{
    Args,
    clip::{Clip, Key, Kind, Shot, Track, Triangle},
    data::{self, Effect},
    engine,
};
use anyhow::{Context, Result, ensure};
use glam::{Mat3, Quat, Vec3};
use std::{
    fmt::Write,
    fs,
    io::{self, BufWriter, Write as _},
    path::{Path, PathBuf},
};

fn xyz([x, y, z]: [f32; 3]) -> String {
    format!("{:.5},{:.5},{:.5}", x * 100., z * 100., y * 100.)
}
fn csv(s: &str) -> String {
    format!("\"{}\"", s.replace('"', "\"\""))
}

fn export_one(root: &Path, id: &str, out: &Path) -> Result<()> {
    let effect = Effect::load(root, id)?;
    engine::validate_shader(&effect)?;
    let dir = out.join(id);
    fs::create_dir(&dir)?;
    for file in ["surface.png", "sprite.png", "effect.toml", "material.wgsl"] {
        fs::copy(root.join(id).join(file), dir.join(format!("{id}_{file}")))?;
    }
    if let Some(clip) = &effect.clip {
        return export_world(&root.join(id), &dir, &effect, clip);
    }
    if !effect.mesh.is_empty() {
        let mut obj = format!("# Centimetres, Z up, base at origin\no {id}\ns off\n");
        for (j, face) in effect.mesh.iter().enumerate() {
            for p in face {
                writeln!(
                    obj,
                    "v {:.6} {:.6} {:.6}",
                    p.x * 100.,
                    p.z * 100.,
                    p.y * 100.
                )?;
            }
            // Swapping Y and Z changes the handedness.
            let n = 3 * j + 1;
            writeln!(obj, "f {n} {} {}", n + 2, n + 1)?;
        }
        fs::write(dir.join(format!("{id}_Zup_cm.obj")), obj)?;
    }
    let info = &effect.info;
    let mut emitters = String::from(concat!(
        "Index,Name,Renderer,Anchor,Destination,Blend,Slots,Burst,Follow,Floor,StartS,EndS,",
        "LifeMinS,LifeMaxS,SizeMinCm,SizeMaxCm,Aspect,Red,Green,Blue,Opacity,",
        "OffsetX,OffsetY,OffsetZ,SpreadX,SpreadY,SpreadZ,VelocityX,VelocityY,VelocityZ,",
        "ScatterX,ScatterY,ScatterZ,GravityZ,SpinRadS,RadiusCm,Turns,Cols,Rows,First,Frames\n"
    ));
    let mut curves = String::from("EmitterIndex,Channel,Time,Value\n");
    for [t, k] in &info.curve {
        writeln!(curves, "0,Intensity,{t},{k}")?;
    }
    for (i, e) in info.emitter.iter().enumerate() {
        let n = i + 1;
        write!(
            emitters,
            "{n},{},{:?},{},{},{:?},{},{},{},{},{},{},",
            csv(&e.name),
            e.kind,
            e.anchor,
            e.to,
            e.blend,
            e.count,
            e.burst,
            e.follow,
            e.floor,
            e.start,
            e.end
        )?;
        write!(
            emitters,
            "{},{},{},{},{},{},{},{},{},",
            e.life[0],
            e.life[1],
            e.size[0] * 100.,
            e.size[1] * 100.,
            e.aspect,
            e.color[0],
            e.color[1],
            e.color[2],
            e.opacity
        )?;
        for v in [e.offset, e.spread, e.velocity, e.scatter] {
            write!(emitters, "{},", xyz(v))?;
        }
        writeln!(
            emitters,
            "{},{},{},{},{},{},{},{}",
            e.gravity * 100.,
            e.spin,
            e.radius * 100.,
            e.turns,
            info.atlas[0],
            info.atlas[1],
            e.first,
            e.frames
        )?;
        for (name, keys) in [("Opacity", &e.fade), ("Size", &e.scale)] {
            for [t, k] in keys {
                writeln!(curves, "{n},{name},{t},{k}")?;
            }
        }
    }
    fs::write(dir.join(format!("{id}_emitters.csv")), emitters)?;
    fs::write(dir.join(format!("{id}_curves.csv")), curves)?;
    fs::write(
        dir.join("README.md"),
        format!(
            "# {}\n\n{}\n\nSurface channels — {}\n\nAtlas — {} columns × {} rows, left to right from the top. Straight alpha and linear channels.\n\n{}",
            info.title,
            info.description,
            info.channels,
            info.atlas[0],
            info.atlas[1],
            include_str!("../../../general/HANDOFF.md")
        ),
    )?;
    Ok(())
}

fn z_up(v: Vec3) -> Vec3 {
    Vec3::new(v.x, v.z, v.y)
}

fn cm(v: Vec3) -> [f64; 3] {
    z_up(v).to_array().map(|x| f64::from(x) * 100.)
}

fn rotation(r: Vec3) -> Quat {
    // Conjugating the XYZ rotation by the Y/Z reflection swaps the axes
    // and negates each axial angle. Rightmost rotation acts first.
    Quat::from_rotation_y(-r.z) * Quat::from_rotation_z(-r.y) * Quat::from_rotation_x(-r.x)
}

fn camera_rotation(shot: &Shot) -> Quat {
    let forward = z_up(shot.aim - shot.eye).normalize();
    let right = Vec3::Z.cross(forward).normalize();
    let up = forward.cross(right);
    Quat::from_mat3(&Mat3::from_cols(forward, right, up)) * Quat::from_rotation_x(shot.roll)
}

fn write_model(out: &mut impl io::Write, name: &str, triangles: &[Triangle]) -> Result<()> {
    writeln!(
        out,
        "# RH Z up, cm. UE Interchange flips Y and V on import.\no {name}"
    )?;
    for (i, triangle) in triangles.iter().enumerate() {
        // OBJ is right-handed. Write (x,-z,y), a proper rotation, so that
        // Interchange's single Y reflection lands on the CSV (x,z,y).
        // Use a distinct normal per face rather than the unsupported OBJ 's'.
        let [a, b, c] = triangle.points;
        let normal = (b - a).cross(c - a).normalize_or(Vec3::Y);
        writeln!(out, "vn {} {} {}", normal.x, -normal.z, normal.y)?;
        for (point, uv) in triangle.points.into_iter().zip(triangle.uv) {
            let [x, y, z] = cm(point);
            let y = if y == 0. { 0. } else { -y };
            writeln!(out, "v {x} {y} {z}\nvt {} {}", uv.x, 1. - f64::from(uv.y))?;
        }
        let [a, b, c] = [3 * i + 1, 3 * i + 2, 3 * i + 3];
        let n = i + 1;
        writeln!(out, "f {a}/{a}/{n} {b}/{b}/{n} {c}/{c}/{n}")?;
    }
    Ok(())
}

const WORLD_KEYS: &str = concat!(
    "Key,Track,Sample,TimeS,U,PXcm,PYcm,PZcm,QXcm,QYcm,QZcm,",
    "ScaleX,ScaleY,ScaleZ,Size0cm,Size1cm,Size2cm,",
    "SourceXRad,SourceYRad,SourceZRad,QuatX,QuatY,QuatZ,QuatW,",
    "Red,Green,Blue,Alpha,Frame,Fx0,Fx1,Fx2,Fx3"
);

fn write_keys(out: &mut impl io::Write, index: usize, first: usize, track: &Track) -> Result<()> {
    for (i, key) in track.keys.iter().enumerate() {
        let Key {
            p,
            q,
            s,
            r,
            c,
            a,
            frame,
            fx,
        } = *key;
        let u = i as f64 / (track.keys.len() - 1) as f64;
        let time = f64::from(track.start) * (1. - u) + f64::from(track.end) * u;
        let [px, py, pz] = cm(p);
        let [qx, qy, qz] = cm(q);
        let (scale, sizes) = if track.kind == Kind::Mesh {
            (z_up(s), [0.; 3])
        } else {
            (Vec3::ONE, s.to_array().map(|x| f64::from(x) * 100.))
        };
        let [sx, sy, sz] = scale.to_array();
        let [d0, d1, d2] = sizes;
        let [x, y, z, w] = rotation(r).to_array();
        write!(
            out,
            "{},{index},{i},{time},{u},{px},{py},{pz},{qx},{qy},{qz},",
            first + i
        )?;
        write!(
            out,
            "{sx},{sy},{sz},{d0},{d1},{d2},{},{},{},{x},{y},{z},{w},",
            r.x, r.y, r.z
        )?;
        writeln!(
            out,
            "{},{},{},{a},{frame},{},{},{},{}",
            c.x, c.y, c.z, fx.x, fx.y, fx.z, fx.w
        )?;
    }
    Ok(())
}

fn export_world(source: &Path, dir: &Path, effect: &Effect, clip: &Clip) -> Result<()> {
    let id = &effect.id;
    let info = &effect.info;
    let file = |suffix: &str| dir.join(format!("{id}_{suffix}"));
    let (width, height) = motion_map::write(dir, id, clip, &info.curve)?;
    ue58::write_component(dir, effect, clip)?;
    fs::copy(source.join("motion.bin"), file("motion.bin"))?;
    if !clip.models.is_empty() {
        fs::copy(source.join("mesh.obj"), file("mesh.obj"))?;
    }
    for (i, triangles) in clip.models.iter().enumerate() {
        let mut out = BufWriter::new(fs::File::create(file(&format!("mesh{i}_Zup_cm.obj")))?);
        write_model(&mut out, &format!("{id}_mesh{i}"), triangles)?;
        out.flush()?;
    }

    let mut tracks = String::from(
        "Track,Layer,Kind,Blend,ForceTransparent,Model,StartS,EndS,FirstKey,KeyCount\n",
    );
    let mut keys = BufWriter::new(fs::File::create(file("keys.csv"))?);
    writeln!(keys, "{WORLD_KEYS}")?;
    let mut first = 0;
    for (index, track) in clip.tracks.iter().enumerate() {
        let blend = if track.add { "Add" } else { "Alpha" };
        let model = if track.kind == Kind::Mesh {
            format!("{id}_mesh{}", track.mesh)
        } else {
            String::new()
        };
        writeln!(
            tracks,
            "{index},{},{:?},{blend},{},{model},{},{},{first},{}",
            track.layer,
            track.kind,
            track.transparent,
            f64::from(track.start),
            f64::from(track.end),
            track.keys.len()
        )?;
        write_keys(&mut keys, index, first, track)?;
        first += track.keys.len();
    }
    keys.flush()?;
    fs::write(file("tracks.csv"), tracks)?;

    let mut layers = String::from("Layer,Name,TrackCount,KeyCount\n");
    let mut readme = format!(
        "# {}\n\n{}\n\nSurface channels — {}\n\nSprite atlas — {} columns × {} rows, starting at the top left.\n\n\
         Four-second shot · {} tracks · {first} keys · {} mesh models\n\n\
         GPU motion data · `{id}_motion.png` · {width} × {height} · RGB8 linear, lossless, no mipmaps\n\n\
         | Layer | Name | Tracks | Keys | Renderers |\n|---:|---|---:|---:|---|\n",
        info.title,
        info.description,
        info.channels,
        info.atlas[0],
        info.atlas[1],
        clip.tracks.len(),
        clip.models.len()
    );
    for (i, name) in info.layers.iter().enumerate() {
        let mut count = 0;
        let mut samples = 0;
        let mut kinds = Vec::new();
        for track in clip.tracks.iter().filter(|t| t.layer == i) {
            count += 1;
            samples += track.keys.len();
            if !kinds.contains(&track.kind) {
                kinds.push(track.kind);
            }
        }
        writeln!(layers, "{i},{},{count},{samples}", csv(name))?;
        let label = name.replace('|', "\\|").replace(['\n', '\r'], " ");
        let renderers = kinds
            .iter()
            .map(|kind| format!("{kind:?}"))
            .collect::<Vec<_>>()
            .join(", ");
        writeln!(
            readme,
            "| {i} | {label} | {count} | {samples} | {renderers} |"
        )?;
    }
    fs::write(file("layers.csv"), layers)?;
    let mut curves = String::from("TimeS,Intensity\n");
    for [t, k] in &info.curve {
        writeln!(curves, "{t},{k}")?;
    }
    fs::write(file("curves.csv"), curves)?;
    let mut camera = String::from(concat!(
        "Sample,TimeS,EyeXcm,EyeYcm,EyeZcm,AimXcm,AimYcm,AimZcm,",
        "VerticalFovDeg,HorizontalFov16x9Deg,RollRad,QuatX,QuatY,QuatZ,QuatW\n"
    ));
    for (i, shot) in clip.camera.iter().enumerate() {
        let [x, y, z] = cm(shot.eye);
        let [ax, ay, az] = cm(shot.aim);
        let [qx, qy, qz, qw] = camera_rotation(shot).to_array();
        let hfov = 2.
            * ((0.5 * f64::from(shot.fov).to_radians()).tan() * (16. / 9.))
                .atan()
                .to_degrees();
        writeln!(
            camera,
            "{i},{},{x},{y},{z},{ax},{ay},{az},{},{hfov},{},{qx},{qy},{qz},{qw}",
            i as f64 / 30.,
            shot.fov,
            shot.roll
        )?;
    }
    fs::write(file("camera.csv"), camera)?;
    readme.push_str(include_str!("../../../general/WORLD-HANDOFF.md"));
    fs::write(dir.join("README.md"), readme)?;
    Ok(())
}

pub fn write(args: &Args, to: &Path) -> Result<()> {
    // A composition keeps both components individually reusable. Validate
    // them with the same rules as the live preview before writing a recipe.
    let placement = if let (Some(id), Some(overlay)) = (&args.id, &args.overlay) {
        let effect = Effect::compose(&args.root, id, Some(overlay))?;
        args.controls(&effect)?;
        effect.clip.is_some().then_some(args.placement)
    } else {
        None
    };
    let ids = if let Some(id) = &args.id {
        std::iter::once(id.clone())
            .chain(args.overlay.clone())
            .collect::<Vec<_>>()
    } else {
        data::ids(&args.root)?
    };
    package(&args.root, &ids, placement, to).map(|_| ())
}

/// Write either a set of independent components or a two-part World mix.
/// Every call reserves a new directory, including exports from the viewer.
pub fn package(
    root: &Path,
    ids: &[String],
    placement: Option<crate::placement::Placement>,
    to: &Path,
) -> Result<PathBuf> {
    ensure!(!ids.is_empty(), "No components found");
    if let Some(pos) = placement {
        ensure!(ids.len() == 2, "A mix requires two components");
        pos.validate()?;
    }
    let out = skillbook::capture::reserve(to)?;
    println!("{}", out.display());
    let mut errors = 0;
    for id in ids {
        if let Err(e) = export_one(root, id, &out).with_context(|| format!("Exporting {id}")) {
            errors += 1;
            eprintln!("{e:#}");
            fs::write(out.join(format!("{id}.error.txt")), format!("{e:#}"))?;
        }
    }
    ensure!(errors == 0, "{errors} export(s) failed");
    if ids
        .iter()
        .any(|id| out.join(id).join("ReadMotion.hlsl").is_file())
    {
        fs::write(
            out.join("import_world.py"),
            include_str!("../../../general/tools/import_world.py"),
        )?;
        ue58::write_tools(&out)?;
    }
    if let Some(placement) = placement {
        let (base, overlay) = (&ids[0], &ids[1]);
        let scaled = placement.scale;
        let [x, y, z] = cm(placement.offset.into());
        let delay = placement.delay;
        let yaw = -placement.heading;
        fs::write(
            out.join("composition.csv"),
            format!(
                "Component,Role,StartS,Scale,YawDeg,Xcm,Ycm,Zcm\n{base},Primary,0,1,0,0,0,0\n{overlay},Overlay,{delay},{scaled},{yaw},{x},{y},{z}\n"
            ),
        )?;
    }
    Ok(out)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn converts_metres_to_z_up_centimetres() {
        assert_eq!(xyz([0.5, -1., 2.]), "50.00000,200.00000,-100.00000");
        assert_eq!(csv("Glow, \"warm\""), "\"Glow, \"\"warm\"\"\"");
    }

    #[test]
    fn converted_rotation_matches_source_after_axis_swap() {
        let r = Vec3::new(0.9, -1.1, 8.3);
        let source =
            Quat::from_rotation_z(r.z) * Quat::from_rotation_y(r.y) * Quat::from_rotation_x(r.x);
        let v = Vec3::new(1.2, -4., 3.);
        assert!((rotation(r) * z_up(v)).abs_diff_eq(z_up(source * v), 1e-5));
    }

    #[test]
    fn camera_faces_target_and_positive_roll_tilts_right_toward_up() {
        let shot = Shot {
            eye: Vec3::new(0., 2., 8.),
            aim: Vec3::new(0., 2., 0.),
            fov: 40.,
            roll: std::f32::consts::FRAC_PI_2,
        };
        let rotation = camera_rotation(&shot);
        assert!((rotation * Vec3::X).abs_diff_eq(-Vec3::Y, 1e-5));
        assert!((rotation * Vec3::Y).abs_diff_eq(Vec3::Z, 1e-5));
        assert!((rotation * Vec3::Z).abs_diff_eq(-Vec3::X, 1e-5));
    }

    #[test]
    fn obj_interchange_reflection_recovers_z_up_keys_and_texture_corners() {
        use glam::Vec2;
        let triangle = Triangle {
            points: [Vec3::Z, Vec3::X, Vec3::Y],
            uv: [Vec2::ZERO, Vec2::new(1., 0.25), Vec2::new(-0.5, 2.)],
        };
        let mut bytes = Vec::new();
        write_model(&mut bytes, "rock_mesh0", &[triangle, triangle]).unwrap();
        let obj = String::from_utf8(bytes).unwrap();
        assert!(obj.contains("o rock_mesh0\nvn "));
        assert!(obj.contains("v 0 -100 0\nvt 0 1\n"));
        assert!(obj.contains("v 100 0 0\nvt 1 0.75\nv 0 0 100\nvt -0.5 -1\n"));
        assert!(obj.contains("f 1/1/1 2/2/1 3/3/1\n"));
        assert!(obj.ends_with("f 4/4/2 5/5/2 6/6/2\n"));
    }

    #[test]
    fn keys_preserve_track_offsets_timing_and_renderer_specific_sizes() {
        let key = Key {
            p: Vec3::new(1., 2., 3.),
            q: Vec3::new(4., 5., 6.),
            s: Vec3::new(7., 8., 9.),
            r: Vec3::new(0., 0., 12.),
            c: Vec3::new(3., 2., 1.),
            a: 0.75,
            frame: 1.5,
            fx: glam::Vec4::new(0., 1., -2., 4.),
        };
        let mut track = Track {
            layer: 0,
            kind: Kind::Beam,
            add: true,
            transparent: false,
            mesh: 0,
            start: 0.25,
            end: 3.75,
            keys: vec![key; 3],
        };
        let mut bytes = Vec::new();
        write_keys(&mut bytes, 3, 9, &track).unwrap();
        track.kind = Kind::Mesh;
        write_keys(&mut bytes, 4, 12, &track).unwrap();
        let table = String::from_utf8(bytes).unwrap();
        let rows = table.lines().collect::<Vec<_>>();
        assert_eq!(rows.len(), 6);
        for row in &rows {
            assert_eq!(row.split(',').count(), WORLD_KEYS.split(',').count());
            assert!(row.ends_with(",3,2,1,0.75,1.5,0,1,-2,4"));
        }
        assert!(rows[0].starts_with("9,3,0,0.25,0,"));
        assert!(
            rows[1].starts_with("10,3,1,2,0.5,100,300,200,400,600,500,1,1,1,700,800,900,0,0,12,")
        );
        assert!(rows[5].starts_with("14,4,2,3.75,1,100,300,200,400,600,500,7,9,8,0,0,0,0,0,12,"));
    }
}
