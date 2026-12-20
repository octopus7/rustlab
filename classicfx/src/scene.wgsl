@group(0) @binding(0) var<uniform> view_projection: mat4x4f;
@group(0) @binding(1) var atlas: texture_2d<f32>;
@group(0) @binding(2) var linear: sampler;
@group(0) @binding(3) var heat_ramp: texture_1d<f32>;

struct Varyings {
    @builtin(position) position: vec4f,
    @location(0) uv: vec2f,
    @location(1) emission: vec3f,
    @location(2) @interpolate(flat) kind: u32,
    @location(3) @interpolate(flat) params: vec4f,
}

@vertex fn vertex(@location(0) position: vec3f, @location(1) uv: vec2f,
                  @location(2) emission: vec3f, @location(3) kind: u32,
                  @location(4) params: vec4f) -> Varyings {
    return Varyings(view_projection * vec4f(position, 1.), uv, emission, kind, params);
}

// The upper left quadrant holds 8 x 8 frames with four pixels of padding.
fn frame_density(frame: u32, uv: vec2f) -> f32 {
    let cell = vec2f(f32(frame & 7u), f32(frame >> 3u));
    let inset = 4.5 / vec2f(textureDimensions(atlas));
    let coord = cell / 16. + inset + saturate(uv) * (1. / 16. - 2. * inset);
    let mask = textureSampleLevel(atlas, linear, coord, 0.).r;
    return mask * mask;
}

@fragment fn fragment(v: Varyings) -> @location(0) vec4f {
    let p = v.params;
    let footprint = max(fwidth(v.uv), vec2f(1e-6));
    if v.kind == 7u {
        // Half-metre spacing, with a soft fade before the far edge of the floor.
        let delta = abs(fract(2. * v.uv + 0.5) - 0.5) / (2. * footprint);
        let line = 1. - smoothstep(0.0, 1.05, min(delta.x, delta.y));
        let fade = 1. - smoothstep(1.2, 6.6, length(v.uv));
        return vec4f(v.emission * line * fade, 0.);
    }
    if v.kind == 10u {
        let opacity = saturate(p.x);
        return vec4f(v.emission * opacity, opacity);
    }
    if v.kind >= 3u && v.kind <= 6u {
        // A fixed fan carries both UVs. Only the texture repeats; the
        // soft leading edge and the long tail move in unwrapped coordinates.
        let local = 2. * v.uv;
        let tile = v.kind - 3u;
        let origin = vec2f(f32(tile & 1u), f32(tile >> 1u)) * 0.5;
        let texel = 1. / vec2f(textureDimensions(atlas));
        let first = origin + 0.5 * texel;
        let uv = first + vec2f(fract(local.x - p.x), saturate(local.y)) * (0.5 - texel);
        let visibility = smoothstep(p.z, p.y, local.x) * (1. - smoothstep(p.y - p.w, p.y, local.x));
        // Average across the blade where multiple thin strokes meet in one
        // pixel. Clamp each tap to the same tile, including at grazing angles.
        let dy = footprint.y / 3.;
        let lower = vec2f(uv.x, max(uv.y - dy, first.y));
        let upper = vec2f(uv.x, min(uv.y + dy, first.y + 0.5 - texel.y));
        let masks = vec3f(textureSampleLevel(atlas, linear, lower, 0.).r,
                          textureSampleLevel(atlas, linear, uv, 0.).r,
                          textureSampleLevel(atlas, linear, upper, 0.).r);
        return vec4f(v.emission * (dot(masks, masks) / 3.) * visibility, 0.);
    }
    // Gamma-2 masks keep the faint bloom falloff smooth in an 8-bit texture.
    var density: f32;
    if v.kind == 8u || v.kind == 9u {
        let first = u32(p.w);
        let last = select(select(15u, 31u, first >= 16u), 63u, first >= 32u);
        let a = frame_density(first, v.uv * 2.);
        let b = frame_density(min(first + 1u, last), v.uv * 2.);
        density = mix(a, b, fract(p.w));
    } else {
        let mask = textureSampleLevel(atlas, linear, v.uv, 0.).r;
        if v.kind == 0u {
            return vec4f(v.emission * mask * mask, 0.);
        }
        density = mask * mask;
    }
    if v.kind == 1u || v.kind == 8u {
        let heat = saturate(p.x - p.z * (1. - density));
        let color = textureSampleLevel(heat_ramp, linear, heat, 0.).rgb;
        let coverage = select(0., saturate(v.emission.x * density), v.kind == 8u);
        return vec4f(color * density * p.y, coverage);
    }
    let opacity = saturate(p.x * density);
    return vec4f(v.emission * opacity, opacity);
}
