## Rebuilding a component

Use the PNGs and the optional OBJ as source assets. The CSV files are parameter references for rebuilding the effect in a particle editor such as Niagara. The package does not create a Niagara system or an Unreal material.

1. Keep linear sampling for the packed surface map. Recreate the channel operations in the target material using the WGSL file as a reference. `s.local` is measured in metres in the rigid part frame. `s.p` is relative to the target root. `s.k` is the master intensity.
2. The export maps preview coordinates (X, Y, Z) to (X, Z, Y). Distances, speeds and accelerations in the emitter table are in centimetres, centimetres per second and centimetres per second squared. The OBJ uses the same axes, a 100 cm reference height and corrected triangle winding. Use flat shading. The TOML preserves the original Y-up metre values.
3. Assign the sprite atlas and set the listed columns and rows. The first tile is zero. Subimage selection advances over normalized lifetime. RGB is a linear tint. Alpha and Add specify the blend mode. Size is the full height. Aspect is width divided by height.
4. Recreate each row as a layer. Sprite uses camera-facing quads. Mesh uses tumbling debris. Grow uses a surface attachment with the mesh tip along the outward axis. Arc uses a textured strip and Vine uses a tapered tube from Anchor to Destination. Slots is the number of live slots or the total burst count. Follow uses the animated anchor each frame. Other moving particles keep the position sampled at birth.
5. Curve row zero controls the entire component in seconds. The remaining rows use one-based emitter indices. Their time axis runs from 0 to 1 over particle lifetime. Opacity and Size are multipliers. All curves interpolate linearly. Hold, if present in the TOML, pauses the target pose while simulation continues.

The anchor numbers identify sides in the sample rig. Map these names to the sockets or body regions of the target character. Preserve the primary component's pose when combining emitters.
