use crate::{
    anchors::Rig,
    data::{Effect, curve},
    particles::Particles,
};
use anyhow::{Context, Result};
use eframe::wgpu::{self as gpu, util::DeviceExt};
use skillbook::{
    book::Cast,
    camera::Camera,
    render::{Performance, Renderer},
};
use std::sync::{Arc, OnceLock};

const STAGE: &str = include_str!("../../../../skillbook/src/scene.wgsl");
const MOTION: &str = include_str!("../../../../skillbook/skills/abyssal-bind/motion.toml");
const SKIN: &str = include_str!("surface.wgsl");
const NO_OFFSET: &str = "fn deform(s:Skin)->vec3f {return vec3f(0.);}";

pub struct Controls {
    pub fixed_shot: Option<f32>,
    pub placement: crate::placement::Placement,
    pub enabled: Vec<bool>,
    pub intensity: Option<f32>,
    pub material: bool,
    pub seed: u32,
}

fn source(effect: &Effect) -> String {
    let words = effect.material.split_whitespace().collect::<Vec<_>>();
    let defines = |name: &str| {
        words
            .windows(2)
            .any(|pair| pair[0] == "fn" && pair[1].split('(').next() == Some(name))
    };
    let offset = if defines("deform") { "" } else { NO_OFFSET };
    let contact = if defines("contact") {
        "fn skill_contact(p:vec3f)->f32 {return select(1.,contact(p-enemy(0),control.layer.x),p.x>0.);}"
    } else {
        "fn skill_contact(p:vec3f)->f32 {return 1.;}"
    };
    [STAGE, SKIN, &effect.material, offset, contact].join("\n")
}

pub fn validate_shader(effect: &Effect) -> Result<()> {
    let wgsl = if effect.clip.is_some() {
        crate::world::source(effect)
    } else {
        source(effect)
    };
    check_source(&wgsl)?;
    if let Some(overlay) = &effect.overlay {
        validate_shader(overlay)?;
    }
    Ok(())
}

pub fn check_source(wgsl: &str) -> Result<()> {
    let module = naga::front::wgsl::parse_str(wgsl)
        .map_err(|e| anyhow::anyhow!("{}", e.emit_to_string(wgsl)))?;
    naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::default(),
    )
    .validate(&module)
    .map_err(|e| anyhow::anyhow!("{}", e.emit_to_string(wgsl)))?;
    Ok(())
}

pub fn upload(
    device: &gpu::Device,
    queue: &gpu::Queue,
    pixels: &image::RgbaImage,
) -> gpu::TextureView {
    device
        .create_texture_with_data(
            queue,
            &gpu::TextureDescriptor {
                label: Some("General SFX · Linear RGBA"),
                size: gpu::Extent3d {
                    width: pixels.width(),
                    height: pixels.height(),
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: gpu::TextureDimension::D2,
                format: gpu::TextureFormat::Rgba8Unorm,
                usage: gpu::TextureUsages::TEXTURE_BINDING,
                view_formats: &[],
            },
            Default::default(),
            pixels.as_raw(),
        )
        .create_view(&Default::default())
}

struct Act {
    effect: Effect,
    motion: Cast,
    surface: gpu::TextureView,
    control: gpu::Buffer,
}

impl Performance for Act {
    fn motion(&self) -> &Cast {
        &self.motion
    }
    fn target_time(&self, t: f32) -> f32 {
        self.effect.info.pose_time(t)
    }
    fn duration(&self) -> f32 {
        4.
    }
    fn track(&self) -> &[[f32; 6]] {
        &[[0., 1.32, 0.9, 2.45, 0., 0.]]
    }
    fn shader(&self) -> String {
        source(&self.effect)
    }
    fn material(&self) -> Option<(&gpu::TextureView, &gpu::Buffer)> {
        Some((&self.surface, &self.control))
    }
}

pub enum Engine {
    Character(Box<Character>),
    World(Box<crate::world::Stage>),
}
impl Engine {
    pub fn new(
        device: &gpu::Device,
        queue: &gpu::Queue,
        size: [u32; 2],
        effect: Effect,
    ) -> Result<Self> {
        Self::with_background(device, queue, size, effect, false)
    }
    pub fn with_background(
        device: &gpu::Device,
        queue: &gpu::Queue,
        size: [u32; 2],
        effect: Effect,
        transparent: bool,
    ) -> Result<Self> {
        if effect.clip.is_some() {
            Ok(Self::World(Box::new(crate::world::Stage::new(
                device,
                queue,
                size,
                effect,
                transparent,
            )?)))
        } else {
            Ok(Self::Character(Box::new(Character::new(
                device, queue, size, effect,
            )?)))
        }
    }
    pub fn effect(&self) -> &Effect {
        match self {
            Self::Character(s) => s.effect(),
            Self::World(s) => &s.effect,
        }
    }
    pub fn image(&self) -> &gpu::Texture {
        match self {
            Self::Character(s) => s.image(),
            Self::World(s) => s.image(),
        }
    }
    pub fn resize(&mut self, device: &gpu::Device, size: [u32; 2]) -> bool {
        match self {
            Self::Character(s) => s.resize(device, size),
            Self::World(s) => s.resize(device, size),
        }
    }
    pub fn draw(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        encoder: &mut gpu::CommandEncoder,
        t: f32,
        camera: Camera,
        controls: &Controls,
    ) {
        match self {
            Self::Character(s) => s.draw(device, queue, encoder, t, camera, controls),
            Self::World(s) => s.draw(device, queue, encoder, t, camera, controls),
        }
    }
}

pub struct Character {
    stage: Renderer<Act>,
    particles: Particles,
    overlay: Option<Particles>,
    rig: &'static Rig,
}
impl Character {
    pub fn new(
        device: &gpu::Device,
        queue: &gpu::Queue,
        size: [u32; 2],
        effect: Effect,
    ) -> Result<Self> {
        static RIG: OnceLock<Rig> = OnceLock::new();
        let motion: Cast = toml::from_str(MOTION).context("Reading the stage motion")?;
        let rig = RIG.get_or_init(|| Rig::new(&motion));
        let surface = upload(device, queue, &effect.surface);
        let control = device.create_buffer(&gpu::BufferDescriptor {
            label: Some("Material controls"),
            size: 32,
            mapped_at_creation: false,
            usage: gpu::BufferUsages::UNIFORM | gpu::BufferUsages::COPY_DST,
        });
        let particles = Particles::new(device, queue, &effect)?;
        let overlay = effect
            .overlay
            .as_ref()
            .map(|e| Particles::new(device, queue, e))
            .transpose()?;
        let stage = Renderer::new(
            device,
            queue,
            size,
            Arc::new(Act {
                effect,
                motion,
                surface,
                control,
            }),
        )?;
        Ok(Self {
            stage,
            particles,
            rig,
            overlay,
        })
    }
    pub fn effect(&self) -> &Effect {
        &self.stage.skill.effect
    }
    pub fn image(&self) -> &gpu::Texture {
        self.stage.image()
    }
    pub fn resize(&mut self, device: &gpu::Device, size: [u32; 2]) -> bool {
        self.stage.resize(device, size)
    }
    pub fn draw(
        &mut self,
        device: &gpu::Device,
        queue: &gpu::Queue,
        encoder: &mut gpu::CommandEncoder,
        t: f32,
        camera: Camera,
        controls: &Controls,
    ) {
        let t = t.rem_euclid(4.);
        let act = &self.stage.skill;
        let k = controls
            .intensity
            .unwrap_or_else(|| curve(&act.effect.info.curve, t));
        let m = if controls.material { k } else { 0. };
        let [r, g, b] = act.effect.info.light;
        queue.write_buffer(
            &act.control,
            0,
            bytemuck::cast_slice(&[r * m, g * m, b * m, 0., m, 0., 0., 0.]),
        );
        let aspect = self.stage.image().width() as f32 / self.stage.image().height() as f32;
        let view = camera.view(aspect, act.track()[0]);
        self.particles.update(
            device,
            queue,
            &act.effect,
            self.rig,
            &view,
            t,
            k,
            controls,
            0,
        );
        if let (Some(overlay), Some(extra)) = (&mut self.overlay, &act.effect.overlay) {
            let strength = controls
                .intensity
                .unwrap_or_else(|| curve(&extra.info.curve, t));
            overlay.update(
                device,
                queue,
                extra,
                self.rig,
                &view,
                t,
                strength,
                controls,
                act.effect.info.emitter.len(),
            );
        }
        self.stage
            .draw_with(device, queue, encoder, t, camera, |pass| {
                self.particles.draw(pass);
                if let Some(overlay) = &self.overlay {
                    overlay.draw(pass);
                }
            });
    }
}
