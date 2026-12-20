# General VFX World

Run `cargo run --manifest-path vfxlab/Cargo.toml --release --bin generalvfx` from the repository root. The viewer opens on Meteor Entry. Press Space to pause and O to orbit. Choose camera presets 1–5 or drag and zoom the shot. P pins the camera while the clip plays. W and S switch between World and States. Right-click a second component to combine it with the first one. Right-click a layer in the inspector to solo it. Press E to export the current selection or the entire active collection. The viewer writes source assets in the background and lets you open the resulting folder.

## Author a component

Keep each effect in its own `general/effects/<id>/` directory. Run `node vfxlab/general/effects/<id>/bake.mjs` to author the files offline, then press F5 to reload. The viewer and capture worker load the assets directly. Only changing shared Rust or stage code requires a rebuild.

| File | Purpose |
| --- | --- |
| `effect.toml` | Title, layer names, atlas grid and master opacity curve |
| `motion.bin` | Compressed GFX2 camera and timed tracks |
| `mesh.obj` | Optional named objects with triangular faces and optional UVs |
| `surface.png` | Linear RGBA material channels, sampled with repeat |
| `sprite.png` | Linear straight-alpha sprite atlas with transparent gutters |
| `material.wgsl` | Mesh surface shading and optional local vertex displacement |
| `bake.mjs` | Deterministic authoring source. The adjacent helper modules are specific to their own effect. |

Use `filteredPng` in `tools/texture.mjs` for the two maps. Its pixel callback returns [r,g,b,a] between 0 and 1. The PNG predictor is lossless. `world.mjs` writes motion, meshes and the manifest. If a material already exists the writer preserves it. Remove an obsolete OBJ when converting an existing mesh-based clip to a sprite-only clip. The shared landscape maps in `stage/` are rebuilt by `tools/terrain.mjs` and `tools/range.mjs` and embedded in the viewer.

Use metres with Y up and the ground at y = 0. The main light points toward (−0.64, 0.65, −0.4). Keep the camera eye above ground. Preview both the authored 16:9 shot and a square frame. At the default time of 1.7 seconds, the viewer pauses on a representative moment when capturing a still. Start a sequence at `--time 0` to record the entire four-second shot. The camera track includes its final sample at four seconds. Looping playback starts the next cycle at zero.

### Minimal motion example

The following script assumes that both PNGs already exist. The example uses a 4 × 4 sprite atlas and the default mesh shader.

```js
import {World} from '../../tools/world.mjs';
const w = new World(import.meta.url, {
  title:'Thunder',description:'Short description of the motion.',
  channels:'R depth / G fine clouds / B density / A holes',
  accent:[0.5,0.8,1], // sRGB 0..1
  atlas:[4,4], // sprite.png cols,rows, left to right, top to bottom
  layers:['Dust','Crystals','Ground light'], // 3 to 8 short layer names. indices start at 0
  curve:[[0,1],[4,1]], // global opacity, piecewise linear, seconds. use 1 for solid mesh!
});
// eye, aim, vertical FOV degrees, optional roll in radians. Static or moving. aim need not be ground level.
// Frame at 16:9. Important action should remain within the middle 75% width. Runtime widens for square.
// Ground y=0, near 0.045, far 600. Avoid purely vertical aim and abrupt cuts. Seconds 0..4.
w.camera(t=>({eye:[0,2,12-t],aim:[0,3,0],fov:43,roll:0}));
// One track per particle. layer, type, absolute start and end seconds (0<=start<end<=4),
// number of LINEAR interpolation intervals (>=1), deterministic sampler (seconds, normalized age).
w.track(0,'sprite',0,3,12,(t,u)=>({
  p:[1,t,0], // centre XYZ
  s:[2,3,1], // full width, height and depth (all types accept [x,y,z] or uniform scalar)
  r:[0,0,t*0.6], // rotation radians X then Y then Z, unwrapped. sprite uses only Z
  c:[1.2,0.4,0.1],a:1-u, // linear tint RGB (HDR OK) and opacity 0..1
  frame:u*15, // fractional tile, interpolated to next tile in renderer
}),{add:true}); // final options object optional. alpha blend by default
// Default sample {p:[0,0,0],q:[0,0,0],s:[1,1,1],r:[0,0,0],c:[1,1,1],a:1,frame:0,fx:[0,0,0,0]}
// Plain triangles use no backface culling. Vertices local coordinates, CCW. Optional per-vertex uv.
const stone=w.mesh([[0,1,0],[-1,0,0],[1,0,0]],[[0,1,2]],[[0.5,0],[0,1],[1,1]]); // returned numeric index
w.track(1,'mesh',0,4,20,(t,u)=>({p:[0,0.05,0],s:2,r:[0,t,0],fx:[1,u,0,0]}),{mesh:stone});
w.track(2,'light',0,2,8,(t,u)=>({p:[1,1,0],s:6,c:[3,1,0.2],a:1-u}));
w.save(); // writes effect.toml, motion.bin, mesh.obj if any, default material.wgsl if missing
```

### Track kinds

- sprite faces camera. 'beam' is textured from p to q in world space, left to right on the atlas, camera facing, full starting width s[0], ending width s[1].
- 'plane' is a textured quad centered at p in XY, top at positive Y. s[0] width and s[1] height, rotate X by -PI/2 to lay flat on ground (p.y >=0.01 to avoid z-fighting). 'sprite', 'beam', 'plane' all use sprite.png multiplied by c and a. No shading or depth write. Use {add:true} for additive. Use alpha for opaque smoke. Keep enough margin per tile.
- 'mesh' triangles with local scale then XYZ Euler rotation then translation. UV optional (automatic planar dominant-axis projection if omitted). All mesh models stored as separate objects in one OBJ. Per-mesh vertices and indices start at 0 in JS. Solid non-add meshes with track opacity >=0.999 write depth. Set {mesh:index,transparent:true} to force alpha sorting for cutouts/translucent materials, or {mesh:index,add:true} for glow. All mesh types use surface.png, c, a, fx and material.wgsl. Negative scale discouraged. Faceted normals, no automatic backface flip. Default shader is lit using c*tile(uv).rgb. Optional custom shader defines exactly
```wgsl
fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    return vec4f(c.rgb * tile(uv).rgb, c.a);
}
```
p world position, local original mesh vertex position, n world normal, v normalized direction toward eye, fx custom four floats, t seconds. tile(uv) samples surface.png with repeat. Return straight RGBA linear. No other built-in shading with custom shader. Optional fn warp(local:vec3f,uv:vec2f,fx:vec4f,t:f32)->vec3f returns new local position before transform. Normals stay the same. Avoid reserved names, derivatives, discard, implicit sampling, or extra bindings.
- 'light' casts on ground, s[0] radius, c RGB multiplied by a, quadratic falloff, up to eight active at once. 'flash' tints the whole background sky and terrain with additive c*a (use sparingly, e.g. [0.3,0.4,0.65]).
- All numbers finite. Use 1 interval for constant or linear tracks, 6-12 for an arc, 30-80 for a complex main object, limit per track 512. Use up to 80,000 total keys per effect. Max 8192 tracks. Avoid needless full-screen overdraw, aim <1800 active sprites and <40k triangles. Precompute random variations outside the sampling callback. Use deterministic seeds. Include all source data for re-baking.

## Verify the result

```powershell
node --test vfxlab/general/tools/world.test.mjs
$lab = '.\vfxlab\target\release\generalvfx.exe'
& $lab meteor --check
& $lab flyer --turntable --time 1.7 --frames 180 --capture vfxlab/captures/orbit
& $lab fireball --flipbook 8 --fixed-shot 1.7 --capture vfxlab/captures/atlas
& $lab magma --overlay eruption --scale 0.36 --delay 0.91 --export vfxlab/captures/handoff
```

A turntable rotates the camera once with time frozen. A flipbook samples an interval from one view and includes a straight-alpha sRGB atlas. Use `--duration` for short flashes and `--layers 1,3,4` for a subset. The grid starts at the top left and excludes the duplicate end frame. The raw surface and sprite textures in `--export` remain linear. See [Unreal handoff](WORLD-HANDOFF.md) for the 3D assets and GPU playback data.

In a World export, `ue58/Build.ps1` creates native Niagara systems and camera sequences in a separate UE 5.8 project. The World mix also becomes a sequence when both IDs are built. See [the UE builder instructions](WORLD-HANDOFF.md#build-a-playable-system-on-windows) before running the script.
