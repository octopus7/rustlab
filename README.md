# Rust Lab

**English** · [한국어](README.ko.md) · [日本語](README.ja.md)

Rust Lab is a collection of Rust experiments in 3D effects and animation.

## Skillbook

[Abyssal Bind in 15 snapshots](skillbook/docs/abyssal-bind.md)

## ClassicFX

[ClassicFX](classicfx/) combines textured meshes and billboard particles. Open [Starwell](classicfx/effects/starwell/) or select one of four fantasy effects. Use the tabs or **← / →** to switch. The viewer keeps each effect’s slider values until you close it. **Reset** restores the selected effect’s defaults. **H** toggles the controls.

| Effect | Example controls |
| --- | --- |
| [Crescent Slash](classicfx/effects/crescent-slash/effect.toml) | Sweep angle, blade width, afterimages |
| [Chain Lightning](classicfx/effects/chain-lightning/effect.toml) | Jumps, branches per arc, refresh rate |
| [Healing Light](classicfx/effects/healing-light/effect.toml) | Light rays, rising motes, lotus size |
| [Fireball](classicfx/effects/fireball/effect.toml) | Flight speed, trail length, blast radius |

Use `--set` to override parameters for one run. Edit the effect’s `effect.toml` to change its defaults.

```sh
cargo run --release --manifest-path classicfx/Cargo.toml
cargo run --release --manifest-path classicfx/Cargo.toml -- fireball --set trail_length=3.2 --set sparks=200
cargo run --release --manifest-path classicfx/Cargo.toml -- starwell --capture classicfx/captures --times 0,1.5,3
```

Drag to orbit, scroll to zoom and press **C** to reset the camera. **Space** toggles playback and **R** restarts the loop. Drag the timeline to inspect a frame.

## SFX Lab

[SFX Lab](sfxlab/README.md) pairs a live showcase with an offline GPU renderer built for parallel work.

![The first 20 developer picks in the 5×4 filming grid, from Candle to Clover Cure](sfxlab/docs/images/showcase.webp)

### One hour in Persistent mode

In one hour of active work, 16 agents worked in parallel. The team added **713 effects** to SFX Lab, including 709 fantasy RPG effects and four variations on the original fire scenes. That brought the catalog to **717 effects**. One of the agents worked exclusively on [Spellstage](spellstage/), an eight-second animated duel between two wooden figures.

[Reproduce the parallel workflow](sfxlab/README.md#reproduce-the-parallel-workflow) · [Codex setup](sfxlab/docs/codex-setup.md)

### How parallel rendering works

The bottleneck was checking each change. With the offline renderer, each agent can edit a separate effect folder and render just that ID without waiting for a shared window or a fresh build. A single run can check multiple times and camera angles, and each run writes to its own directory.

On one local test, rendering the same 16 images took **2.53 seconds across four launches** and **0.58 seconds in one batch**. All 16 PNGs matched byte for byte.

### Open the showcase

```sh
cargo run --release --manifest-path sfxlab/Cargo.toml -- --film
```

Switch between developer picks and the full catalog with **S**. Use **← / →** to turn pages and **Esc** to exit.

[Explore SFX Lab and the offline workflow](sfxlab/README.md) · [Browse the effect sources](sfxlab/effects/) · [Explore Spellstage](spellstage/)
