use std::{
    fs,
    path::{Path, PathBuf},
};

use anyhow::{Context, Result, ensure};
use serde::Deserialize;

#[derive(Deserialize)]
pub struct Metadata {
    pub title: String,
    pub scale: String,
    pub description: String,
}

pub struct Effect {
    pub id: String,
    pub meta: Result<Metadata>,
    manifest: String,
    shader: PathBuf,
    shader_bytes: Option<u64>,
}

impl Effect {
    pub fn load(root: &Path, id: &str) -> Self {
        let dir = root.join(id);
        let file = dir.join("effect.toml");
        let mut manifest = String::new();
        let meta = fs::read_to_string(&file)
            .with_context(|| file.display().to_string())
            .and_then(|s| {
                manifest = s;
                toml::from_str(&manifest).context("invalid effect.toml")
            });
        let shader = dir.join("effect.wgsl");
        let shader_bytes = fs::metadata(&shader)
            .ok()
            .filter(|m| m.is_file())
            .map(|m| m.len());
        Self {
            id: id.to_owned(),
            meta,
            manifest,
            shader,
            shader_bytes,
        }
    }

    pub fn local_bytes(&self) -> Option<u64> {
        self.meta.as_ref().ok()?;
        Some(self.shader_bytes? + self.manifest.len() as u64)
    }

    pub fn source(&self) -> Result<String> {
        if let Err(error) = &self.meta {
            anyhow::bail!("{error:#}");
        }
        fs::read_to_string(&self.shader).with_context(|| self.shader.display().to_string())
    }

    pub fn archive(&self, dir: &Path, source: &str) -> Result<()> {
        let folder = dir.join("sources").join(&self.id);
        fs::create_dir_all(&folder)?;
        fs::write(folder.join("effect.toml"), &self.manifest)?;
        fs::write(folder.join("effect.wgsl"), source)?;
        Ok(())
    }
}

pub fn valid_id(id: &str) -> bool {
    id.starts_with(|c: char| c.is_ascii_lowercase() || c.is_ascii_digit())
        && id
            .bytes()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, b'-' | b'_'))
}

pub fn discover(root: &Path) -> Result<Vec<Effect>> {
    let mut effects = Vec::new();
    for entry in fs::read_dir(root).with_context(|| root.display().to_string())? {
        let entry = entry?;
        let id = entry.file_name();
        let Some(id) = id.to_str().filter(|s| valid_id(s)) else {
            continue;
        };
        if entry.file_type()?.is_dir() && entry.path().join("effect.toml").is_file() {
            effects.push(Effect::load(root, id));
        }
    }
    effects.sort_by_key(|e| {
        let scale = e.meta.as_ref().ok().map(|m| m.scale.as_str());
        let rank = ["XS", "S", "M", "L", "XL"]
            .iter()
            .position(|s| Some(*s) == scale);
        (rank.unwrap_or(5), e.id.clone())
    });
    Ok(effects)
}

pub fn create(root: &Path, id: &str) -> Result<()> {
    ensure!(valid_id(id), "expected an ID such as blue-flame");
    fs::create_dir_all(root)?;
    let folder = root.join(id);
    // Claim the ID before writing anything. Never reuse another worker's directory.
    fs::create_dir(&folder).with_context(|| format!("cannot reserve {}", folder.display()))?;
    fs::write(folder.join("effect.wgsl"), include_str!("starter.wgsl"))?;
    fs::write(
        folder.join("effect.toml"),
        format!("title = \"{id}\"\nscale = \"M\"\ndescription = \"A pulsing light\"\n"),
    )?;
    println!("{}", folder.display());
    Ok(())
}
