# General VFX • component format v1

Each directory in `effects/` is independent. All distances are metres, time is seconds in a four-second loop. Y is up. The preview uses the moving target from Skillbook. The ground at its feet is the origin. The figure faces -X and the default viewer looks from -X,+Z. Keep assets in the component folder, with no external inputs.

## Files

- `surface.png` is a square repeating linear RGBA material map. Pack mask, roughness, detail, or normal data as needed. Specify the channel layout in the manifest.
- `sprite.png` is a straight-alpha linear RGBA particle atlas. Use white or colored artwork with transparent margins. Tiles run left to right, top to bottom. The shader multiplies sampled RGB by tint and sampled alpha by opacity.
- `mesh.obj` is optional. Use only positions (v) and one-based triangular faces (f), outward winding. Point along +Y from base at 0 to tip at 1. Size scales all axes. Materials use flat normals and the emitter tint.
- `material.wgsl` defines the surface material. Emitters, meshes, ribbons and all animation timing come from `effect.toml`. Keep texture source in an optional `bake.mjs` using the offline helpers described below. No external dependencies.

## Manifest

This example shows the supported keys. The first seven keys, including the curve, are required. Emitters need name, kind, anchor, count, size, and color. Other emitter fields default as shown. Keep all visible text in English.

```toml
title = "Frost"
description = "Frost climbs the forearm and loosens into flakes."
channels = "R frost / G veins / B depth / A noise"
accent = [0.34, 0.85, 1.0] # UI display RGB in 0..1
light = [0.02, 0.1, 0.2] # linear local light at chest, use modest values
atlas = [1, 1] # columns, rows
curve = [[0,0], [0.3,0], [1.6,1], [2.6,1], [3.9,0], [4,0]] # [time, intensity] 0..1
hold = [1.8,2.6] # optional target pose lock in seconds. Effects keep playing

[[emitter]]
name = "Cold air"
kind = "sprite" # sprite, mesh, grow, arc, vine
anchor = "chest" # root, hip, chest, head, foot0, foot1, knee0, knee1, wrist0, wrist1, palm0, palm1, elbow0, elbow1, shoulder0, shoulder1, body, metal, arm0, arm1, leg0, leg1
count = 24 # live slots, 1..512
size = [0.06,0.18] # min/max full diameter or mesh length, arc/vine full width
color = [0.62,1.3,2.0] # linear RGB, may exceed 1
opacity = 1.0
blend = "alpha" # alpha or add
life = [0.6,1.2] # random min/max, seconds
offset = [0,0,0] # world axes
spread = [0,0,0] # random XYZ half extent about anchor
velocity = [0,0,0]
scatter = [0,0,0] # random velocity XYZ half extent
gravity = 0.0 # signed acceleration Y, use negative for falling
spin = 0.0 # max angular speed radians/s, sign randomized
aspect = 1.0 # sprite width divided by height
start = 0.0 # start spawning, seconds
end = 4.0 # stop spawning
burst = false # true emits each slot once during start..end, otherwise cycles
follow = false # false snapshots anchor at birth, true tracks animated anchor
floor = false # settle on ground
fade = [[0,0],[0.12,1],[0.68,0.85],[1,0]] # normalized life, alpha
scale = [[0,0.6],[1,1.2]] # normalized life, size multiplier
to = "head" # arc/vine end anchor
radius = 0.1 # arc jitter or vine wrap radius, grow attachment offset
turns = 2.0 # vine turns
first = 0 # first atlas frame
frames = 1 # sequential frame count over lifetime
```

All emitters are multiplied by master intensity. Sprite and mesh slots run on their lifetime. `mesh` debris rotates and falls. `grow` attaches OBJ to anchor and extends outward with master intensity (no lifetime), `radius` offsets the bases. `arc` and `vine` generate ribbons between two joints, using tint, opacity, size, radius, turns and master progress. Arc uses the selected atlas tile stretched along the ribbon. Vine uses a solid lit tube. Segment anchors distribute along the limb. Body and metal sample actual points on the model. Specific joints are pivot locations. Chest pivot is low on torso, about 0.15 m below chest center. At full intensity the whole effect should read at game distance. Master intensity zero should restore the original figure.

## Surface contract

Write `fn coat(s: Skin) -> vec4f` returning final lit linear RGB and 1.0 for a visible surface, below 0.5 to clip. The renderer calls it only on the target. Master intensity is already animated, apply it to your material. Optional `fn deform(s: Skin) -> vec3f` returns displacement in metres in world axes. No derivatives, discard, or implicit texture LOD. No additional bindings or entry points. The common module supplies:

- `Skin` fields `p, local, n, v, lit: vec3f`, `paint: vec4f`, `k, t: f32`. p is world position minus target root. local is rigid piece position in metres. n normal, v direction to viewer, lit existing lit color, paint.rgb raw base color, paint.w <0.5 wood, 1 metal, 2 enamel, 3 jewel. k is intensity 0..1. t seconds.
- `tile(uv: vec2f) -> vec4f` samples repeating surface.png at explicit LOD. `joint(i: i32) -> vec3f` is root-relative using the 0..15 anchor order above. `tri(p: vec3f, n: vec3f) -> vec4f` is a triplanar sample, e.g. `tri(s.local*3.0,s.n)`.
- Prefix any custom helper names with your effect ID. Avoid names in skillbook/src/scene.wgsl. Use decimal floats in WGSL. Do not use `discard` in coat.
- An optional `fn contact(p:vec3f,k:f32)->f32` returns the remaining coverage at an ambient occlusion probe. A cutout can remove the associated ground contact shadow using this function.

## Offline asset generation

In your own `bake.mjs` use Node with `import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';`. Write `png(new URL('surface.png', import.meta.url), 512, 512, (u,v,x,y) => [r,g,b,a]);` with values 0..1, top-left origin. Always use a URL or an explicit path. `noise(u,v,integerPeriod,seed=0)` and `fbm(u,v,integerPeriod,octaves=5,seed=0)` are tileable on 0..1 and return 0..1. `rng(seed)` returns a deterministic random function in 0..1. `clamp(value)` saturates and `smooth(edge0,edge1,value)` evaluates smoothstep. Runtime uses the finished PNGs directly.
