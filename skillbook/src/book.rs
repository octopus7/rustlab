//! A skill is a self-contained directory. Revision swaps replace the data and
//! shader program together. Neither the timeline nor the camera belongs to it.
use crate::language::Lang;
use anyhow::{Context, Result, ensure};
use serde::Deserialize;
use std::{
    fs,
    path::{Path, PathBuf},
    sync::Arc,
};

const FILES: [&str; 6] = [
    "skill.toml",
    "motion.toml",
    "geometry.wgsl",
    "material.wgsl",
    "particles.wgsl",
    "icon.wgsl",
];
pub const LIVE: &str = "live";

#[derive(Deserialize, PartialEq)]
pub struct Text {
    pub title: String,
    pub english: String,
    pub class: String,
    pub description: String,
    pub tags: Vec<String>,
    pub stat_labels: Vec<String>,
    pub stats: Vec<String>,
    pub phases: Vec<String>,
}
#[derive(Deserialize)]
pub struct Sheet {
    pub format: u32,
    pub id: String,
    #[serde(flatten)]
    pub ko: Text,
    pub en: Option<Text>,
    pub ja: Option<Text>,
    pub duration: f32,
    pub cues: Vec<f32>,
    // [kind, copies, longitudinal divisions, lateral divisions]
    pub surfaces: Vec<[u32; 4]>,
    pub effects: Vec<[u32; 4]>,
    pub camera: Vec<[f32; 6]>,
}
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Motion {
    pub poles: Option<[[f32; 3]; 2]>,
    #[serde(default)]
    pub slerp: bool,
    pub body: Vec<[f32; 7]>,
    pub leading: Vec<[f32; 11]>,
    pub trailing: Vec<[f32; 11]>,
}
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Cast {
    pub caster: Motion,
    pub target: Motion,
}

impl Sheet {
    pub fn text(&self, lang: Lang) -> &Text {
        lang.pick(self.en.as_ref(), Some(&self.ko), self.ja.as_ref())
            .unwrap_or(&self.ko)
    }
}
pub struct Skill {
    pub id: String,
    pub revision: String,
    pub page: Sheet,
    pub motion: Cast,
    sources: Vec<String>,
}
#[derive(Clone)]
pub struct Book(pub PathBuf);

pub fn safe(s: &str) -> bool {
    let bytes = s.as_bytes();
    !bytes.is_empty()
        && bytes.len() <= 80
        && bytes[0].is_ascii_alphanumeric()
        && bytes
            .iter()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, b'-' | b'_'))
}

fn valid_keys<const N: usize>(keys: &[[f32; N]]) -> bool {
    !keys.is_empty()
        && keys.windows(2).all(|w| w[0][0] < w[1][0])
        && keys.iter().flatten().all(|v| v.is_finite())
}
pub fn sample<const N: usize>(track: &[[f32; N]], t: f32) -> [f32; N] {
    let n = track.partition_point(|k| k[0] <= t);
    if n == 0 {
        return track[0];
    }
    if n == track.len() {
        return track[n - 1];
    }
    let (a, b) = (track[n - 1], track[n]);
    let u = (t - a[0]) / (b[0] - a[0]);
    let k = u * u * (3. - 2. * u);
    std::array::from_fn(|i| a[i] + (b[i] - a[i]) * k)
}
pub fn hash(i: u32) -> f32 {
    let mut n = i.wrapping_mul(747796405).wrapping_add(2891336453);
    n = ((n >> ((n >> 28) + 4)) ^ n).wrapping_mul(277803737);
    ((n >> 22) ^ n) as f32 / 4294967296.
}

fn folders(dir: &Path, file: &str) -> Vec<String> {
    let mut names = Vec::new();
    if let Ok(read) = dir.read_dir() {
        for d in read.flatten() {
            let name = d.file_name().to_string_lossy().into_owned();
            if safe(&name) && d.path().join(file).is_file() {
                names.push(name);
            }
        }
    }
    names.sort();
    names
}

impl Book {
    pub fn locate(root: Option<PathBuf>) -> Result<Self> {
        if let Some(p) = root {
            return Ok(Self(p.canonicalize()?));
        }
        let exe = std::env::current_exe()?;
        for p in exe
            .ancestors()
            .skip(1)
            .chain([Path::new(env!("CARGO_MANIFEST_DIR"))])
        {
            if p.join("skills").is_dir() {
                return Ok(Self(p.into()));
            }
        }
        anyhow::bail!("Could not find skills/. Set --root to the book directory.")
    }
    pub fn ids(&self) -> Vec<String> {
        let mut ids = folders(&self.0.join("skills"), "skill.toml");
        for id in folders_with_revisions(&self.0.join("progression")) {
            if !ids.contains(&id) {
                ids.push(id)
            }
        }
        ids
    }
    pub fn revisions(&self, id: &str) -> Vec<String> {
        if !safe(id) {
            return Vec::new();
        }
        let mut rev = folders(&self.0.join("progression").join(id), "code/skill.toml");
        if self.0.join("skills").join(id).join("skill.toml").is_file() {
            rev.insert(0, LIVE.into())
        }
        rev
    }
    pub fn load(&self, id: &str, revision: &str) -> Result<Arc<Skill>> {
        ensure!(safe(id) && safe(revision), "Invalid skill or revision");
        let path = if revision == LIVE {
            self.0.join("skills").join(id)
        } else {
            self.0
                .join("progression")
                .join(id)
                .join(revision)
                .join("code")
        };
        let sources = FILES
            .iter()
            .map(|name| {
                let p = path.join(name);
                fs::read_to_string(&p).with_context(|| format!("Reading {}", p.display()))
            })
            .collect::<Result<Vec<_>>>()?;
        let mut page: Sheet = toml::from_str(&sources[0]).context("skill.toml")?;
        // Old revisions predate translations. Only reuse translations for identical
        // source text. Archived code, cues and motion always come from that revision.
        if revision != LIVE
            && page.en.is_none()
            && page.ja.is_none()
            && let Ok(raw) = fs::read_to_string(self.0.join("skills").join(id).join("skill.toml"))
            && let Ok(current) = toml::from_str::<Sheet>(&raw)
            && current.id == id
            && current.cues == page.cues
            && current.ko == page.ko
        {
            page.en = current.en;
            page.ja = current.ja;
        }
        for text in [&page.ko].into_iter().chain(&page.en).chain(&page.ja) {
            ensure!(
                text.phases.len() == page.cues.len() && text.stats.len() == text.stat_labels.len(),
                "Invalid translated page"
            );
        }
        let motion: Cast = toml::from_str(&sources[1]).context("motion.toml")?;
        ensure!(
            page.id == id && page.format == 1,
            "Wrong skill or unsupported format in {}",
            path.display()
        );
        ensure!(
            page.duration.is_finite()
                && page.duration > 0.
                && !page.cues.is_empty()
                && page.cues.first() == Some(&0.)
                && page.cues.windows(2).all(|w| w[0] < w[1])
                && page.cues.last().is_some_and(|v| *v < page.duration),
            "Invalid page or cues"
        );
        ensure!(
            valid_keys(&page.camera) && page.camera.iter().all(|k| k[3] > 0.),
            "Invalid camera keys"
        );
        for m in [&motion.caster, &motion.target] {
            if let Some(poles) = m.poles {
                ensure!(
                    poles
                        .into_iter()
                        .all(|v| glam::Vec3::from_array(v).try_normalize().is_some()),
                    "Invalid elbow pole"
                );
            }
            ensure!(
                valid_keys(&m.body) && valid_keys(&m.leading) && valid_keys(&m.trailing),
                "Invalid pose keys"
            );
        }
        let mut cells = 0u64;
        for &[_, copies, u, v] in page.surfaces.iter().chain(&page.effects) {
            ensure!(
                [copies, u, v].iter().all(|n| (1..=8192).contains(n)),
                "Invalid grid"
            );
            cells += u64::from(copies) * u64::from(u) * u64::from(v);
            ensure!(cells <= 1_000_000, "Skill mesh too large");
        }
        Ok(Arc::new(Skill {
            id: id.into(),
            revision: revision.into(),
            page,
            motion,
            sources,
        }))
    }
    pub fn archive(&self, skill: &Skill, revision: &str) -> Result<PathBuf> {
        ensure!(
            safe(revision) && revision != LIVE,
            "Use a new lower-case revision name"
        );
        let parent = self.0.join("progression").join(&skill.id);
        let dest = parent.join(revision);
        ensure!(
            !dest.exists(),
            "Revision already exists: {}",
            dest.display()
        );
        fs::create_dir_all(&parent)?;
        let staging = parent.join(format!(".{}-{}", revision, std::process::id()));
        fs::create_dir(&staging)?;
        skill.export(&staging.join("code"))?;
        fs::rename(staging, &dest)?;
        Ok(dest)
    }
}

fn folders_with_revisions(parent: &Path) -> Vec<String> {
    let mut ids = Vec::new();
    if let Ok(read) = parent.read_dir() {
        for d in read.flatten() {
            let id = d.file_name().to_string_lossy().into_owned();
            if safe(&id) && !folders(&d.path(), "code/skill.toml").is_empty() {
                ids.push(id)
            }
        }
    }
    ids.sort();
    ids
}
impl Skill {
    #[cfg(test)]
    pub fn same_source(&self, other: &Self) -> bool {
        self.sources == other.sources
    }
    pub fn shader(&self) -> String {
        [
            include_str!("scene.wgsl"),
            "fn skill_offset(i:Vary)->vec3f {return vec3f(0.);}
             fn skill_contact(p:vec3f)->f32 {return 1.;}
             fn skill_reflection(i:Vary,c:vec3f)->vec3f {return c;}",
            &self.sources[2],
            &self.sources[3],
            &self.sources[4],
            &self.sources[5],
        ]
        .join("\n")
    }
    pub fn export(&self, dir: &Path) -> Result<()> {
        fs::create_dir(dir)?;
        for (name, content) in FILES.iter().zip(&self.sources) {
            fs::write(dir.join(name), content)?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn isolated_archives_preserve_loaded_bytes_and_never_overwrite() -> Result<()> {
        let src = Book::locate(None)?.load("abyssal-bind", LIVE)?;
        let book = Book(crate::capture::reserve(Path::new("captures/tests"))?);
        let saved = book.archive(&src, "01-test")?;
        assert_eq!(saved.join("code").read_dir()?.count(), FILES.len());
        assert!(book.archive(&src, "01-test").is_err());
        assert_eq!(book.ids(), std::slice::from_ref(&src.id));
        assert!(book.load("other", "01-test").is_err());
        let previous = book.load(&src.id, "01-test")?;
        assert_eq!(src.sources, previous.sources);
        for name in [
            "", LIVE, "..", "../bad", "bad/id", "bad\\id", "C:", "Bad", "..\\old",
        ] {
            assert!(book.archive(&src, name).is_err());
        }
        assert_eq!(book.revisions(&src.id), ["01-test"]);
        for lang in [Lang::Ko, Lang::En, Lang::Ja] {
            assert_eq!(src.page.text(lang).title, previous.page.text(lang).title);
        }
        Ok(())
    }
}
