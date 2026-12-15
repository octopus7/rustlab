//! Asset handoff. The original material stays available as a reference.
//! No editor, GPU, or engine installation is required to build a package.
use crate::{
    Args,
    data::{self, Effect},
    engine,
};
use anyhow::{Context, Result, ensure};
use std::{fmt::Write, fs, path::Path};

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

pub fn write(args: &Args, to: &Path) -> Result<()> {
    let ids = if let Some(id) = &args.id {
        std::iter::once(id.clone())
            .chain(args.overlay.clone())
            .collect::<Vec<_>>()
    } else {
        data::ids(&args.root)?
    };
    ensure!(!ids.is_empty(), "No components found");
    let out = skillbook::capture::reserve(to)?;
    println!("{}", out.display());
    let mut errors = 0;
    for id in &ids {
        if let Err(e) = export_one(&args.root, id, &out).with_context(|| format!("Exporting {id}"))
        {
            errors += 1;
            eprintln!("{e:#}");
            fs::write(out.join(format!("{id}.error.txt")), format!("{e:#}"))?;
        }
    }
    ensure!(errors == 0, "{errors} export(s) failed");
    Ok(())
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn converts_metres_to_z_up_centimetres() {
        assert_eq!(xyz([0.5, -1., 2.]), "50.00000,200.00000,-100.00000");
        assert_eq!(csv("Glow, \"warm\""), "\"Glow, \"\"warm\"\"\"");
    }
}
