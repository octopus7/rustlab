@group(0) @binding(0) var<uniform> view_projection: mat4x4f;
@group(0) @binding(1) var atlas: texture_2d<f32>;
@group(0) @binding(2) var linear: sampler;

struct Varyings {
    @builtin(position) position: vec4f,
    @location(0) uv: vec2f,
    @location(1) emission: vec3f,
}

@vertex fn vertex(@location(0) position: vec3f, @location(1) uv: vec2f,
                  @location(2) emission: vec3f) -> Varyings {
    return Varyings(view_projection * vec4f(position, 1.), uv, emission);
}

@fragment fn fragment(v: Varyings) -> @location(0) vec4f {
    // Gamma-2 masks keep the faint bloom falloff smooth in an 8-bit texture.
    let mask = textureSample(atlas, linear, v.uv).r;
    return vec4f(v.emission * mask * mask, 1.);
}
