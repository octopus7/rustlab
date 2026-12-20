![ClassicFX shows nine fantasy effects in a 3×3 grid](docs/images/showcase.webp)

# ClassicFX

**English** · [한국어](README.ko.md) · [日本語](README.ja.md)

[Rust Lab](../README.md) / **Starwell and nine fantasy effects** · Rust 2024 · wgpu · WGSL · egui

ClassicFX is a real-time effects viewer that lets you change the sweep angle of a sword slash, the number of lightning branches, or the rate at which flames cool and see the results immediately. Adjust 27 sliders in a 3×3 comparison view, or open a single effect to orbit the camera and examine it at any point in time.

## Quick start

You need Rust and Cargo with support for the Rust 2024 edition and a wgpu-compatible GPU. ClassicFX uses post-processing and GPU capture code from [Skillbook](../skillbook/) in the same repository, so keep the two directories alongside each other. Start in PowerShell at the repository root.

```powershell
Set-Location classicfx
cargo build --release --locked
$fx = '.\target\release\classicfx.exe'
& $fx --list
& $fx --grid 3
```

After closing the window, you can run the following examples one at a time in the same PowerShell session. Running without arguments opens [Starwell](effects/starwell/effect.toml). Use `--grid` for a 2×2 view and `--grid 3` for a 3×3 view. The `--set` option applies only to the current run in single-effect view. The last command increases the number of Fireball flame cards to 120 and sets the smoke lifetime to 1.2 seconds.

```powershell
& $fx --grid
& $fx crescent-slash --paused --time 0.18 --floor
& $fx fireball --set body_cards=120 --set smoke_life=1.2 --yaw -35
```

## Viewer controls

| Control | Action |
| --- | --- |
| **2 × 2** · **3 × 3** | Show an effect and three sliders in each cell. |
| Effect title in comparison view · grid icon in the upper right | Click a title to open that effect, or click the icon to toggle the floor grid in that cell. |
| Drag · double-click a slider | Adjust a value immediately or restore that parameter to its default. |
| **G** · **Esc** | G switches between single-effect and comparison views. Esc exits comparison view. |
| **← / →** · **H** · **Reset** | Switch effects, toggle the controls panel, or restore the current effect's defaults in single-effect view. |
| Drag · scroll wheel · **C** | Orbit the camera, zoom, or reset the camera to its initial viewpoint in single-effect view. |
| **Space** · **R** · timeline | Toggle playback and pause, or return to the beginning. Drag the timeline in single-effect view to find a specific moment. |

Parameter values for each effect are shared between both views and retained until the window is closed. To keep values for the next run, edit and save the `effect.toml` in each effect's directory. If you move the executable, use `--root` to specify the directory containing the effect folders.

## Display order and defaults

The table follows the 3×3 grid from left to right, starting at the top left. The 2×2 view uses the upper-left 2×2 block of the 3×3 grid. Starwell is also included as a separate effect with a 6-second cycle and 180 particles by default.

| Effect and ID | Cycle | What to look for | Comparison view defaults |
| --- | ---: | --- | --- |
| [Crescent Slash](effects/crescent-slash/effect.toml) `crescent-slash` | 0.8 s | Multiple trails moving along one curved surface and two successive strikes | `arc=144` `width=0.72` `sparks=128` |
| [Chain Lightning](effects/chain-lightning/effect.toml) `chain-lightning` | 4 s | Main lightning strands and side branches along different paths | `strands=4` `branches=3` `arc_width=1` |
| [Impact Flash](effects/impact-flash/effect.toml) `impact-flash` | 0.75 s | The angle and distance of golden sparks scattering from the flash | `sparks=96` `spread_angle=100` `launch_speed=9` |
| [World Tree Blessing](effects/healing-light/effect.toml) `healing-light` | 6 s | The number and size of windblown leaves and the proportion of golden leaves | `leaves=30` `leaf_size=0.5` `gold_share=20` |
| [Fireball](effects/fireball/effect.toml) `fireball` | 2.4 s | Core temperature and size, and the length of the fiery trail left in flight | `core_heat=1` `radius=0.49` `trail_length=2.8` |
| [Ground Slam](effects/ground-slam/effect.toml) `ground-slam` | 2.5 s | Cracks opening in the ground and rocks flying out along the shockwave | `wave_speed=5` `cracks=10` `rock_height=0.9` |
| [Whirlwind](effects/whirlwind/effect.toml) `whirlwind` | 5 s | Rotation speed, funnel shape, and spiral density | `spin=288` `top_ratio=2.4` `spirals=3` |
| [Ice Spikes](effects/ice-spikes/effect.toml) `ice-spikes` | 3 s | The spacing and timing of a row of crystals rising in sequence | `crystals=7` `spacing=0.42` `spawn_delay=0.06` |
| [Poison Mist](effects/poison-mist/effect.toml) `poison-mist` | 5 s | How far the mist spreads across the ground, how high it rises, and how far the wind carries it | `spread_speed=0.45` `smoke_height=1.3` `wind_speed=0.45` |

Length is in meters, time in seconds, and angles in degrees. The viewer displays `spawn_delay=0.06` as 60 ms and the relative temperature `core_heat=1` as 100%. World Tree Blessing retains its original directory ID, `healing-light`.

## Still captures and a 15-second demo video

The `--capture` option saves PNGs and `frames.csv` to a new `run-…/` directory for each run without opening a window. The first command captures the flight, impact, and cooling of Fireball. The second captures a single image of the comparison view.

```powershell
& $fx fireball --capture captures --times '0,0.21,0.55,0.84' --width 1920 --height 1080
& $fx --grid 3 --capture captures --width 2880 --height 1620 --time 0
```

With `--demo`, the parameters in every cell change simultaneously, generating 900 frames for 15 seconds of footage at 60 fps. Playback timing for brief impacts and flights is adjusted to make them easier to examine. The CSV records each effect's time and slider values for every frame. Only the final command below requires FFmpeg with the `libx264` encoder.

```powershell
$out = 'captures/demo-3x3'
& $fx --grid 3 --demo --capture $out --width 3840 --height 2160
if ($LASTEXITCODE -ne 0) { throw "ClassicFX capture failed" }
$run = Get-ChildItem -LiteralPath $out -Directory -Filter 'run-*' | Sort-Object Name -Descending | Select-Object -First 1
ffmpeg -n -framerate 60 -start_number 1 -i "$($run.FullName)/%04d.png" -frames:v 900 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$($run.FullName)/ClassicFX-3x3.mp4"
```

In the 4K example, the 900 PNGs took up around 5.6 GB. Reduce the resolution to 1920×1080 for a quick check. Keep the finished video, intermediate image sequences, and CSV files in `captures/` locally and exclude them from commits. The featured image in this document is a single separately captured image, saved as a lossy WebP.

## Unreal Engine 5.9 showcase

[ClassicFXShowcase](ue59/ClassicFXShowcase.uproject) is a C++ project specifically for UE 5.9. Install the C++ build tools for UE 5.9 on Windows, then run the following in PowerShell from the same `classicfx` directory used above. Use a single set of [showcase presets](ue59/Showcase.toml) when generating the showcase from scratch.

```powershell
& $fx --bake-ue59 ue59/Bake --preset ue59/Showcase.toml
.\ue59\Tools\Build.ps1
.\ue59\Tools\Run.ps1 -Mode Import
.\ue59\Tools\Run.ps1 -Mode Preview -View Eye
.\ue59\Tools\Run.ps1 -Mode Preview -View Bird
.\ue59\Tools\Run.ps1 -Mode Record -View Eye
.\ue59\Tools\Run.ps1 -Mode Record -View Bird
```

Baking writes each effect's triangles, UVs, emissive colors, material parameters, and atlases to an empty directory. `Import` creates nine compressed clips and materials from the baked data, along with the [showcase level](ue59/Tools/showcase.py). Open `/Game/ClassicFX/Maps/Showcase` in the generated project and press Play. If you already have baked data and assets, you can start directly with `Preview` or `Record`.

In the **training room layout**, nine actors are placed at varying depths on UE's default checkerboard floor and viewed through a single perspective camera. Use the [reference lines and tick marks on the walls](ue59/Tools/room.py) to see how light bends around Fireball's heat, Ground Slam's shockwave, and Whirlwind. Use `-Mode Preview -NoDistortion` to turn off [localized distortion](ue59/Tools/Distortion.hlsl) and compare the same moment.

There are two [camera paths](ue59/Source/ClassicFXShowcase/ShowcaseDirector.cpp). `Eye` moves sideways at human eye level, and `Bird` looks down on the training room while moving along a gentle arc above it. For `Preview`, add `-StartFrame 150` to examine the framing at the beginning of the second loop. Distortion continues to follow each effect's world coordinates even while the camera moves.

`Record` captures two repetitions of the 2.5-second cycle over 5 seconds for each view. The fast Crescent Slash and Impact Flash effects play three times per cycle, and the other seven effects play once each. Each video is captured as 300 frames from the UE game viewport at 1280×720 and 60 fps, encoded by FFmpeg, and saved under `captures/ue59/`. Run the viewer's 15-second slider demo separately.

To bake a single effect, specify its ID and a new destination as in `& $fx fireball --set body_cards=120 --bake-ue59 ue59/Bake/Single`, then run `.\ue59\Tools\Run.ps1 -Mode Import -BakeRoot ue59/Bake/Single`. The import updates generated assets with the same names, so save copies of any assets you have edited beforehand. Clip playback requires this project's C++ module and the Procedural Mesh Component. Billboard orientation and translucency sorting are fixed relative to the camera used at bake time.

## Implementation and verification

[Configuration and ranges](src/effect.rs), [mesh generation for each effect](src/effects/), [mask and color processing](src/scene.wgsl), [comparison view](src/player/grid.rs), and [simultaneous parameter animation curves](src/player/grid/demo.rs) are maintained separately. To add an effect, create a configuration file and atlas in `effects/<id>/`, create a Rust module, and register it in the [effect list](src/effects/mod.rs). See the [plan for five new effects](docs/fantasy-effects-plan.ko.md) and [Fireball flipbook design](docs/fireball-flipbooks.ko.md) for more details. The last check exercises the viewer on a real GPU without opening a window.

```powershell
cargo fmt --check
cargo clippy --release --locked --all-targets --no-deps -- -D warnings
cargo test --release --locked -- --include-ignored
```

## Prompt to recreate the viewer from scratch

Copy the prompt below into a new project to recreate the viewer's behavior and layout. To match the original pixel appearance as well, provide the original atlases and configuration files from `effects/`.

```text
Create a standalone 3D effects viewer called classicfx from scratch in Rust 2024.
Build an English UI with eframe and egui, and render textured meshes, ribbons, and billboard
particles using wgpu and WGSL.
Within Rust Lab, reuse HDR, bloom, and screen capture from the neighboring skillbook project.
In a blank project, implement the same features directly.
For each effect, create effects/<id>/effect.toml and an atlas.png with grayscale masks laid out in
a 2×2 grid.
Calculate the scene using a fixed seed and absolute time.
Changing parameter values while paused or scrubbing backward must immediately produce the same
result for the same settings and time.

Use Starwell, with a 6-second cycle and 180 particles, as the default view.
In the first row of the 3×3 grid, place Crescent Slash, which strikes twice by moving the UVs of a
fixed curved surface for 0.07 seconds per strike at a 0.18-second interval, Chain Lightning with
four main strands and up to three levels of branching, and Impact Flash with scattering golden
sparks and rings.
In the second row, place World Tree Blessing with 30 World Tree leaves with golden veins, a 3D
Fireball, and Ground Slam with cracks and rocks emerging along the wavefront.
In the third row, place a spiraling Whirlwind, hexagonal Ice Spikes that rise in sequence, and
windblown Poison Mist with bubbles.
For Fireball, scatter 96 flame cards inside and around a sphere and play two types of 16-frame
flames.
Leave 32-frame smoke along its past trajectory, cooling from orange to a charcoal color over its
lifetime before disappearing.

Set the directory ID, loop duration, and defaults for the three sliders of each effect in the
following order.
crescent-slash  0.8s  arc=144 width=0.72 sparks=128
chain-lightning  4s  strands=4 branches=3 arc_width=1
impact-flash  0.75s  sparks=96 spread_angle=100 launch_speed=9
healing-light  6s  leaves=30 leaf_size=0.5 gold_share=20
fireball  2.4s  core_heat=1 radius=0.49 trail_length=2.8
ground-slam  2.5s  wave_speed=5 cracks=10 rock_height=0.9
whirlwind  5s  spin=288 top_ratio=2.4 spirals=3
ice-spikes  3s  crystals=7 spacing=0.42 spawn_delay=0.06
poison-mist  5s  spread_speed=0.45 smoke_height=1.3 wind_speed=0.45

Use a black background, with the effect name in the upper left of each cell and a floor grid button
in the upper right.
Draw the grid icon with two horizontal lines and two vertical lines receding in perspective.
At the bottom, show three real-time sliders in the effect's color and their current values.
Clicking a title should open single-effect view with camera orbit and zoom, pause, time scrubbing,
and reset controls.
Use the upper-left 2×2 block of the 3×3 grid for the 2×2 view, and preserve parameter values when
switching views.

Support --list, --set, --grid 3, --capture, --times, and --demo.
In the 3×3 demo, show the representative moment of each effect on the first frame and animate all
27 sliders together from the start.
Render 900 frames on an actual GPU at 3840×2160 and 60 fps for 15 seconds.
Save the settings for every frame to a CSV and verify the result as an H.264 video.
Test loop boundaries, backward scrubbing, parameter ranges, and the independence of each cell.
Create English, Korean, and Japanese READMEs and share a single lossy WebP image.
Keep video and production sequences local and do not commit them.

Create a C++ showcase project specifically for Unreal Engine 5.9 as well.
Use --bake-ue59 to export each effect's triangles, UVs, emissive colors, material parameters, and
atlases, then convert the data into compressed clips and materials in UE.
Keep one set of representative presets.
Design the UE level like a fighting game's training room.
Create a single checkerboard floor using the engine's default material, and add rear and side walls
marked with reference lines and tick marks.
Arrange nine Procedural Mesh actors at different depths in world coordinates and show them together
in one continuous space.
Remove the viewer's cards and sliders from the UE view.
Apply localized screen refraction to Fireball's heat, Ground Slam's shockwave, and Whirlwind only,
matching the position and playback time of each effect.
Use the lines on the walls and floor as references to compare the view with distortion enabled and
disabled.
Create two camera paths.
Eye moves sideways at human eye level, and Bird looks down while smoothly moving in an arc above
the room.
Pass the camera's position and orientation to the distortion material on every frame.
Record each camera path separately for 5 seconds from the UE game viewport.
Within each 2.5-second cycle, repeat Crescent Slash and Impact Flash three times each, and the
other effects once each.
The camera must keep moving smoothly throughout the second cycle.
Export each video as H.264 at 1280×720 and 60 fps with a total of 300 frames, and verify both loops
and the camera framing.
Do not commit video or intermediate frames.
```
