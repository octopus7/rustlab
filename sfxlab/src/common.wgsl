// Noise is a read-only, filtered 3D lattice shared by the effects.
@group(0) @binding(1) var volumeNoise: texture_3d<f32>;
@group(0) @binding(2) var volumeSampler: sampler;

fn studio(rd: vec3f) -> vec3f {
    return vec3f(0.018, 0.021, 0.033) + vec3f(0.022, 0.025, 0.031) * exp(-7.0 * abs(rd.y));
}

fn boxRange(ro: vec3f, rd: vec3f, lo: vec3f, hi: vec3f) -> vec2f {
    let inv = select(vec3f(1e8), 1.0 / rd, abs(rd) > vec3f(1e-8));
    let a = (lo - ro) * inv;
    let b = (hi - ro) * inv;
    let near = min(a, b);
    let far = max(a, b);
    return vec2f(max(max(near.x, near.y), max(near.z, 0.0)), min(min(far.x, far.y), far.z));
}

fn noise3(p: vec3f) -> f32 {
    let f = fract(p);
    let uv = floor(p) + f * f * (vec3f(3.0) - 2.0 * f) + vec3f(0.5);
    return textureSampleLevel(volumeNoise, volumeSampler, uv / 64.0, 0.0).r;
}

fn fbm3(p: vec3f) -> f32 {
    return 0.57 * noise3(p) + 0.29 * noise3(p.yzx * 2.03 + vec3f(17.7, 9.2, 7.2))
         + 0.14 * noise3(p.zxy * 4.11 + vec3f(29.6, 5.3, 7.6));
}

fn hash21(p: vec2f) -> f32 {
    var v = fract(p.xyx * 0.1031);
    v += vec3f(dot(v, v.yzx + vec3f(33.33)));
    return fract((v.x + v.y) * v.z);
}

fn noise2(p: vec2f) -> f32 {
    // Add offsets as integers before converting to float. Fusing a float
    // offset into the hash can give the same corner two different values.
    let i = vec2i(floor(p));
    let f = fract(p);
    let u = f * f * (vec2f(3.0) - 2.0 * f);
    let a = mix(hash21(vec2f(i)), hash21(vec2f(i + vec2i(1, 0))), u.x);
    let b = mix(hash21(vec2f(i + vec2i(0, 1))), hash21(vec2f(i + vec2i(1, 1))), u.x);
    return mix(a, b, u.y);
}

fn fbm(p: vec2f) -> f32 {
    var v = p;
    var sum = 0.0;
    var weight = 8.0 / 15.0;
    for (var i = 0; i < 4; i++) {
        sum += weight * noise2(v);
        v = mat2x2f(1.6, 1.2, -1.2, 1.6) * v + vec2f(3.4, 7.9);
        weight *= 0.5;
    }
    return sum;
}
