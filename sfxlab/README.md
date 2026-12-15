# SFX Lab

**English** · [한국어](README.ko.md) · [日本語](README.ja.md)

[Rust Lab](../README.md) / **717 effects** · **138 developer picks** · Rust, wgpu and WGSL

[General SFX](general/DYNAMICS.md) previews 20 animated 3D world effects and [16 character states](general/AUTHORING.md) on the Skillbook rig. Run `cargo run --release --bin generalsfx`. Press Space to freeze the action and O to orbit. Right-click a second effect to layer it into the shot. Press E to export assets. See the [Unreal handoff](general/WORLD-HANDOFF.md) to generate Niagara systems and camera sequences for UE 5.8.

![The first 20 developer picks in the 5×4 filming grid, from Candle to Clover Cure](docs/images/showcase.webp)

## Parallel work starts with offline rendering

During one hour of active work in Persistent mode, the team added **713 effects** to the four original fire scenes. Each contributor could change a shader, check several views and inspect the results without taking over the showcase window.

Build once and run the executable directly to avoid waiting on Cargo's build lock. Each effect lives in its own directory. The renderer discovers edits on the next run and gives every run a separate output folder.

### Try a 16-image batch

```powershell
cd sfxlab
cargo build --release --locked
$lab = '.\target\release\sfxlab.exe'
& $lab --capture captures --times '1,2' --yaws '0,90' --jobs 4 --save-source candle torch campfire inferno
```

Four effects × two times × two angles produce 16 PNGs. In a local comparison, four launches took 2.53 s and this batch took 0.58 s. The PNGs matched byte for byte.

[Original fire study](docs/results.md) · [Development log](docs/work-log.md)

## Reproduce the parallel workflow

[Set the subagent limit and enable Persistent mode](docs/codex-setup.md). The original run used 16 subagents. Fifteen worked on effects and one on Spellstage. The 713 additions were the result of that run. Throughput depends on the GPU, task complexity and available usage.

### Start with two effects

Build once as shown above. From `sfxlab`, use a fresh folder under `captures/` so the existing catalog stays untouched. Give the coordinator this sample prompt.

> Use two subagents in parallel. Assign one a blue spiral of sparks named `blue-spiral` and the other a rising ring of frost named `frost-ring`. Report the assignments before editing.
>
> Work from `sfxlab`. Use the built executable and the commands below with your own ID. Each worker owns only its new folder under `captures/trial/effects/`. Edit its TOML and WGSL. Leave shared files alone. If an ID exists, stop and report the collision.
>
> Render each effect offline at two times and two angles. Inspect all four PNGs for clipping, motion and depth. Fix issues and repeat. Stop after both pass or ten minutes, whichever comes first. Return the IDs, report paths and remaining issues. Do not commit.

```powershell
$lab = '.\target\release\sfxlab.exe'
$id = 'blue-spiral'
& $lab --root captures/trial/effects --new $id
& $lab --root captures/trial/effects --capture captures/trial/renders --jobs 1 --times '1,2' --yaws '0,90' --save-source $id
```

Each worker runs the example once with its assigned ID. After editing the starter files, repeat only the capture command. A successful run writes four PNGs per effect and a report under `captures/trial/renders/run-…/`.

### Scale up to an hour

> Use up to 16 subagents for 60 minutes of active work. Assign 15 distinct effect themes with unique ID prefixes. Reserve one worker for a separate Spellstage sequence. Keep the same folder boundaries and visual checks. Review each batch before starting the next. Stop creating effects after 55 minutes. Use the remaining time to verify the combined catalog and report unique additions, failures and elapsed time.

Run the final check after the workers finish. `--jobs 4` controls workers inside one renderer process. Multiple processes still compete for GPU time. If the GPU is saturated, let the coordinator batch captures while the agents continue editing.

```powershell
.\target\release\sfxlab.exe --root captures/trial/effects --capture captures/trial/renders --jobs 4 --times '1,2' --yaws '0,90'
```

## Run the showcase

Use Rust 1.95 or later and a wgpu-compatible GPU. Run the following commands inside `sfxlab`.

```powershell
cargo run --release
cargo run --release -- --list
cargo run --release -- campfire
cargo run --release -- --effect torch --yaw 75 --pitch 25 --zoom 1.2
```

### 5×4 filming mode

`cargo run --release -- --film` opens the developer picks full screen. Only the cards, names and gold stars appear. Press **S** to switch to all effects, **← / →** for pages, **Space** to pause and **Esc** to exit.

```powershell
cargo run --release -- --video captures/showcase.mp4
```

The command above requires FFmpeg with libx264 on PATH and a new output filename. It renders a silent 1920×1080 MP4 at 30 fps without opening a window. The 138 picks play for one second per page, followed by all 717 effects at half a second per page. The current reel lasts 25 seconds.

### Browse and filter

Click the grid icon to cycle through 2×2, 3×3 and 4×4. Use Ctrl+F to search IDs, titles and descriptions. Combine words and sizes, for example `fire #L`.

A card's heart toggles a local favorite. The toolbar heart filters favorites. Each selection creates a marker under `effects/.sfxlab-favorites/<ID>` or the corresponding directory under `--root`. Git ignores these markers. Press F5 to load changes from another window.

Gold stars mark developer picks. The star filter combines with favorites and search. Edit [recommended.txt](src/recommended.txt) with one ID per line and rebuild to change the embedded list. Personal hearts are independent.

| Input | Action |
|---|---|
| Click a card or press 1–4 | Open an effect. Number keys select the first four cards. |
| ← / → | Change pages or step through effects in detail view |
| Drag / wheel | Orbit / zoom in detail view |
| Space / R | Pause or resume / restart at zero |
| O / C | Toggle automatic orbit / restore the initial camera |
| H / Esc | Toggle controls in detail view / return to the grid |
| F5 | Reload the catalog and shaders |

Pause and press **O** to orbit a frozen effect.

### Card sizes

The white file icon shows the effect's WGSL and TOML plus three shared shaders (1 KB = 1,000 B). The vertex shader draws a single full-screen triangle. The fragment shader computes the effect along each camera ray. No separate mesh or texture files are needed. Hover for exact bytes. Count the shared files once when combining effects. Running the sources requires a compatible host renderer. The figures exclude that renderer and GPU memory, including the shared 256 KiB noise volume.

## Project files

| Path | Purpose |
|---|---|
| [effects/candle/effect.toml](effects/candle/effect.toml) | Card title, scale and description. The directory name is the ID. |
| [effects/candle/effect.wgsl](effects/candle/effect.wgsl) | The effect function computes color from camera position, viewing direction and time. |
| [src/common.wgsl](src/common.wgsl) · [src/light.wgsl](src/light.wgsl) | Shared noise, intersection and lighting helpers |
| [src/screen.wgsl](src/screen.wgsl) | Full-screen triangle, camera rays and shader entry points |
| [src/render.rs](src/render.rs) | Shader assembly, GPU resources, drawing and pixel readback |
| [src/main.rs](src/main.rs) · [src/catalog.rs](src/catalog.rs) · [src/starter.wgsl](src/starter.wgsl) | CLI, effect discovery and the template for `--new` |
| [src/batch.rs](src/batch.rs) · [src/shots.rs](src/shots.rs) | Parallel capture, shot order and reports |
| [src/showcase.rs](src/showcase.rs) · [src/ui.rs](src/ui.rs) · [src/recommended.txt](src/recommended.txt) | Browsing, cards and the built-in picks |
| [src/showcase/film.rs](src/showcase/film.rs) | 5×4 filming mode and MP4 export |
| `captures/` · `effects/.sfxlab-favorites/` · `target/` | Local captures, private favorites and builds. Git ignores all three. |

### Moving one effect

To move Candle to another compatible SFX Lab installation, copy the two files in `effects/candle/` together. `--save-source` saves this same pair. The receiving build already includes the three shared shaders.

For a port, assemble `effect.wgsl` → `common.wgsl` → `light.wgsl` → `screen.wgsl` in that order. The three vertices in `vs_main` cover the screen. `fs_main` calls `effect` for each camera ray. The host must supply a frame uniform, a 64³ R8 noise texture and a sampler at group 0, bindings 0–2. See `render.rs` for the seed and layout. The five files are source data and require a renderer to run.

## Offline captures

```powershell
cargo build --release --locked
$lab = '.\target\release\sfxlab.exe'
& $lab --capture captures --jobs 4 --time 2
& $lab --capture captures --yaw 90 --pitch 12 candle torch
& $lab --capture captures --yaw 30 --pitch 76 campfire
```

Each run creates `captures/run-…/` with 480×480 PNGs and a `report.md`. Omit IDs to render the entire catalog. Duplicate IDs run once. The default time is 2 seconds. Set the horizontal angle with `--yaw`, downward angle with `--pitch` (0–80°) and magnification with `--zoom` (0.5–2).

The renderer initializes the GPU once per run and compiles each effect once. Up to four workers run by default. Workers share a read-only noise texture and the GPU queue. Each owns its shader and camera buffer and reuses its own render target and readback buffer. `--jobs` limits simultaneous effects. Frames within one effect run in order. An invalid shader or metadata file produces an error log for that ID. The batch finishes the other effects before returning a failure status.

### Select shots or a sequence

```powershell
$lab = '.\target\release\sfxlab.exe'

& $lab --capture captures --shot '2,0,12,1' --shot '1.4,144,18,1' --save-source campfire

& $lab --capture captures --time 0 --frames 48 --fps 24 torch
```

- `--times` is an alias for `--time`. For each angle in `--yaws`, the renderer visits the times in order. Use `--yaw` for one angle.
- Repeat `--shot 'time,yaw,pitch,zoom'` to specify exact views. Omitted pitch and zoom inherit their camera settings. This option excludes time lists, yaw lists, `--yaw` and `--frames`.
- `--frames N` starts at a single `--time` and outputs N frames per angle at 30 fps by default.
- A single shot becomes `<ID>.png`. Multiple shots start at `<ID>/0001.png`. The report lists times and camera settings.
- `--save-source` copies both effect files to `sources/<ID>/` inside the run. Pass that run's `sources` directory to `--root` to replay the snapshot.

## Add effects in parallel

1. Give each contributor a unique ID. Start with a lowercase ASCII letter or digit. Hyphens and underscores are also allowed after the first character.
2. Run `& $lab --new blue-flame`. Creation refuses to overwrite an existing directory, even if two workers request it together.
3. Edit only `effects/blue-flame/effect.toml` and `effect.wgsl`. Set title, scale and description in TOML. No shared registry needs editing. The catalog sorts by XS, S, M, L, XL, then other sizes, and by ID within each group.
4. Run `& $lab --capture captures blue-flame` to check just that effect. Use `--root` for an isolated catalog. Render the full set after integration.

Define `fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f` in WGSL. The arguments are the world-space camera position, normalized ray direction and seconds. Return RGB including the background. Y points up, the floor is at y=0 and the camera looks at (0, 0.30, 0). Yaw 0° places it on +Z and 90° on +X. [Common WGSL](src/common.wgsl) supplies 3D noise and ray-box intersection. Each effect compiles separately, so helper names can repeat.

Git ignores builds and routine captures. Each run includes its own `.gitignore`, even under a custom output path. Keep selected documentation assets in `docs/images/`.

## Checks

```powershell
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
cargo test --locked -- --include-ignored
```

The last command also runs the GPU capture and offscreen interaction tests.
