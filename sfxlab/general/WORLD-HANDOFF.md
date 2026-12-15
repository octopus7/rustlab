
## Rebuilding the shot in Unreal Engine

Use the editor builder for a playable Niagara System and a Level Sequence, or import just the component assets for a custom reconstruction. In both cases the original mesh, texture and motion files remain available. The preview landscape and its lighting are separate from the effect.

### Build a playable system on Windows

1. Install the C++ game development tools for Unreal Engine 5.8. The builder was tested with UE 5.8.4, Visual Studio 2022 and a DirectX 12 GPU. The resulting assets use standard UE classes and the Niagara plugin.
2. In PowerShell, open the export root containing `import_world.py`. Run `.\ue58\Build.ps1` to build all exported World effects or `.\ue58\Build.ps1 -Ids meteor,smoke` to select IDs. Set `-Engine 'D:\UE_5.8'` for a custom installation and `-BuildRoot 'D:\SFX\Work'` for a shorter path. Each run creates an isolated project.
3. With the editor closed, copy the resulting `Content/GeneralSFX` to the same path in a project with no conflicting assets. Keep both World and Systems. For an existing folder, use UE's Migrate tool from the isolated project to control conflicts.
4. In a blank level, open `/Game/GeneralSFX/Systems/<id>/LS_<id>`, lock Camera Cuts to the viewport and play after initial shader compilation. For independent placement, use `NS_<id>`. It plays once for four seconds. Reactivate it with Reset to repeat.
5. If you exported a World mix, building both IDs also creates `/Game/GeneralSFX/Mixes/LS_<primary>_<overlay>`. It uses the primary camera and the overlay's time offset, scale, yaw and translation from `composition.csv`.

The generated GPU emitter uses a shared alpha-composite sprite material with a 1 × 1 renderer grid. The material samples the atlas itself and handles tapered beams and oriented planes. Dedicated mesh materials use the HLSL functions translated from each component's WGSL. The fixed bounds and renderer settings are in `*_niagara.toml`. Light and Flash tracks affect the Rust preview stage only. Niagara does not automatically follow terrain or collide with the world.

Use `User.SoloLayer` (−1 for all or the zero-based layer number) and `User.L0_…` weights to isolate or fade parts. `User.Intensity` scales linear colour. `User.Tint` multiplies RGBA. `User.TimeSeconds` is negative during automatic playback. A value in 0–4 samples that point while the emitter is alive. Use Sequencer for a longer pause.

### Import only meshes, textures and base materials

For Unreal Editor 5.8 with the Python Editor Script Plugin enabled, open the Output Log and run the following command with your export path. Replace the two names with the IDs you want, or omit them to import all World components beside the script. Inspect the destination before running. Each new component is saved under `/Game/GeneralSFX/World/<id>`. The script skips assets whose names already exist.

```text
py "D:/SFX/export/run-123/import_world.py" meteor smoke
```

The importer configures linear art textures, a byte-preserving motion map and non-Nanite meshes with the default collision profile set to NoCollision. It also builds two unlit SubUV materials in each component folder. `M_<id>_Alpha` is translucent and `M_<id>_Add` is additive. Both multiply the atlas by the particle colour. Bind the atlas grid shown above and enable subimage blending on the sprite renderer. The preview uses premultiplied filtering while these starter materials use standard SubUV sampling. Compare thin edges and adjust the material for the target scene.

The importer uses the default UE 5.8 Interchange OBJ basis. If your project overrides that pipeline, verify scale, axis orientation, texture settings and the imported asset names before importing the entire set.

Import each `*_meshN_Zup_cm.obj` as a separate static mesh. Each object and its `Model` entry share a name. Keep the local pivot at the origin, use centimetres, preserve per-face normals and enable two-sided rendering. The original `*_mesh.obj`, when present, is a Y-up reference in metres.

The converted OBJ uses right-handed Z-up centimetres `100 × (X, −Z, Y)` with the original face order. UE 5.8 Interchange negates the OBJ Y coordinate on import. This produces the same `100 × (X, Z, Y)` coordinates as the motion table. Leave the importer rotation and scale at their defaults. If an importer reads OBJ positions literally, apply the Y reflection once when moving to Unreal coordinates.

The converted OBJ includes per-corner texture coordinates even when the source used automatic planar projection. Its OBJ coordinates are `(u, 1 − v)`. The final material UVs should use the source convention with V increasing downwards. If the importer already flips OBJ V, use the resulting UVs unchanged. If it preserves OBJ V, invert V once in the material. Keep coordinates outside the unit square for wrapping.

Sample the two art textures as linear data with sRGB disabled. Repeat `surface.png` for meshes. The `sprite.png` atlas stores straight alpha. Frames start at zero and advance across columns before moving down a row. For fractional `Frame`, sample adjacent tiles with a half-texel inset and clamp the second index to the last tile. Multiply each sample's RGB by its own alpha before interpolating. Use premultiplied blending for that result, or convert back to straight RGB when the target material performs its own alpha multiplication.

### Sample motion on the GPU

Use this route to animate the individual 3D instances without parsing CSV in the game. `*_motion.png` holds binary data. Keep its original dimensions and all eight bits of each RGB channel. Disable sRGB, block compression, mipmaps, streaming, colour adjustments and resizing. Use an uncompressed 8-bit-per-channel format. The texture should look like noise.

1. Set up a local-space GPU emitter. Spawn one particle per required track at the start. Assign each a **stable**, zero-based `TrackIndex` on spawn. Keep those particles alive for four seconds, including intervals when they are hidden. For a subset, retain the original track numbers from `tracks.csv`.
2. In Particle Update, create a Custom HLSL node. Paste the body from `ReadMotion.hlsl`. Provide `MotionMap` as a Texture data interface bound to the motion PNG, `TrackIndex` as an integer and `TimeSeconds` as a float. Drive time from the component clock, applying any overlay delay before sampling.
3. Create the following output pins. Route them to particle attributes and the appropriate renderer bindings. Use a visibility tag or zero opacity for inactive tracks. The sampler already applies the master intensity curve. A missing map or corrupt header produces `InRange = false`.

| Pin | Type | Meaning |
| --- | --- | --- |
| InRange | bool | The track exists at this time, including its endpoints |
| LayerIndex | int | Layer number from `layers.csv` |
| KindIndex | int | 0 Sprite, 1 Beam, 2 Plane, 3 Mesh, 4 Light, 5 Flash |
| ModelIndex | int | Mesh suffix N or −1 for non-mesh tracks |
| BlendFlags | int | Bit 0 additive, bit 1 force translucent mesh |
| PointCm, EndCm | float3 each | Z-up position P and beam endpoint Q in local centimetres |
| SizeOrScale | float3 | Mesh scale or the three size channels in centimetres |
| Orientation | float4 | Z-up quaternion XYZW, including the unwrapped rotations |
| RollRad, AtlasFrame | float each | Sprite rotation in radians and fractional atlas tile |
| Tint | float4 | Linear HDR RGB and opacity |
| Params | float4 | The four material parameters |

The sampler is a node body and has no entry point of its own. It was checked with the shader model 5 and 6 compilers and run in a Direct3D compute test using a texture-load adapter. The optional editor builder connects the pins and configures fixed bounds. For a custom graph, set both to match your renderer. A fast first check is the first mesh in `meteor` at 1.7 seconds. Compare `PointCm` and `Orientation` with the corresponding two keys in the exported tables.

For a custom reader, each group occupies four adjacent texels at `x = 4 × (group mod 256)`, `y = floor(group / 256)`. Red, green and blue each hold the four little-endian bytes of one float. Group zero holds the marker 1979.25, track count and master curve key count. Three groups per track follow, giving (start, end, first absolute key group), (key count, layer, kind), then (model, additive, force translucent). Next come the master (time, intensity, 0) groups. A zero count means constant one. Each motion key takes seven groups, in order P, Q, size/scale, source angles, RGB, (alpha, frame, Fx0), (Fx1, Fx2, Fx3).

### Sample the same motion from CSV

1. Use `layers.csv` for layer names and `tracks.csv` for individual instances. All CSV indices start at zero. `FirstKey` points to the first data row of a contiguous block of `KeyCount` rows in `keys.csv`. Each track includes both endpoints. Show it from `StartS` through `EndS` and hide it outside that interval.
2. Drive the component with a four-second clock. Interpolate the raw channels linearly by `TimeS`. Equivalently, `U = (time − StartS) / (EndS − StartS)` and the fractional sample index is `U × (KeyCount − 1)`. Time is in seconds throughout.
3. Interpolate `curves.csv` linearly, holding the first and last values beyond the listed times. Multiply every track's `Alpha` by this master intensity. Preserve HDR values in `Red`, `Green` and `Blue`. Use `Blend` to select alpha or additive compositing.

### Coordinates and rotation

`P`, `Q`, camera eye, camera aim and the imported Unreal meshes use Z-up centimetres. The conversion from source metres is `100 × (X, Z, Y)`. Keep them relative to the same component origin. Directions use the same axis swap without the factor of 100.

Mesh `ScaleX/Y/Z` values are dimensionless and already in the converted axis order. Apply scale, then rotation, then translation to `P`. The `QuatX/Y/Z/W` columns give the converted rotation at each key. For exact spinning motion, interpolate the unwrapped `SourceXRad/YRad/ZRad` channels before converting. For source angles `(x, y, z)`, compose Unreal axis-angle quaternions as `Q(+Y, −z) × Q(+Z, −y) × Q(+X, −x)`, with the rightmost operation first and angles in radians. Shortest-path interpolation between quaternions can lose whole turns.

### Choose renderers

| Kind | Reconstruction |
| --- | --- |
| Sprite | Face the camera at P. Use full width and height from `Size0cm` and `Size1cm`. Rotate the billboard in its own plane by `SourceZRad`, positive from camera right toward camera up. |
| Beam | Stretch a camera-facing strip from P to Q. Vary the full width from `Size0cm` to `Size1cm`. Map the left edge of the tile to P and the right edge to Q. |
| Plane | Center a quad at P in the local XZ plane, with the top along +Z. Use full width and height from `Size0cm` and `Size1cm`, then apply the converted rotation. |
| Mesh | Select the named model. Non-additive instances write depth at opacity ≥ 0.999 unless `ForceTransparent` is true. The preview sorts translucent triangles back to front. |
| Light | Use P as the center and `Size0cm` as radius. Apply RGB times opacity to the ground with quadratic falloff. The preview keeps the eight largest peak RGB values after applying opacity. |
| Flash | Add RGB times opacity to the sky and terrain. |

`Size0cm/1cm/2cm` retain the three source size channels in order for non-mesh tracks. The meanings depend on the renderer. The sprite, beam and plane materials multiply the atlas by the track tint and opacity and leave depth writes off.

Use `material.wgsl` as a reference for the mesh material. Pass `Fx0` through `Fx3` unchanged as dynamic parameters. Convert positions back to source metres for shader math with `(X, Z, Y) / 100`. Swap Y and Z on normals and view vectors. Translate any `warp` function into local vertex deformation before the instance transform. The original `effect.toml` and compressed `motion.bin` retain the source data for reference.

### Camera

`camera.csv` contains 121 director samples at 30 Hz, including 0 and 4 seconds. Use the eye for location and the supplied quaternion for orientation with local +X forward, +Y right and +Z up. For exact in-between frames, interpolate eye, aim, vertical field of view and roll. Aim at the interpolated target, then rotate camera right toward camera up by `RollRad`.

Use `HorizontalFov16x9Deg` for a 16∶9 horizontal field of view. For a different aspect ratio and a fixed vertical field, use `2 × atan(tan(vertical / 2) × width / height)` with angles in radians. Compare the reconstructed shot at 1.7 seconds using the same aspect ratio as the preview.

### Layer two components

Exporting a World pair preserves both sources and adds a shared `composition.csv` one level above their folders. Use the primary camera. Evaluate each component at `TimeS − StartS`, hiding it outside 0 to 4 seconds. Apply uniform scale about its own origin, rotate by `YawDeg` about +Z, then translate by `(Xcm, Ycm, Zcm)`. These values already account for the axis conversion. Apply the same transformation to beam endpoints and point lights. Keep sprite facing relative to the camera. The table records the two components and their placement. The preview camera override, intensity and visibility switches do not change the exported assets.
