// Longitudinal coordinate in metres and lateral coordinate in half-widths.
// The lava accelerates over the two shelves, then fans out on the plain.
fn arrival(s: f32) -> f32 {
    return 0.053 + 0.244 * s - 0.154 * smoothstep(0.9, 2.0, s) -
        0.098 * smoothstep(3.3, 4.6, s) + 0.123 * pow(max(0.0, s - 6.35), 1.65);
}

fn lavaAge(uv: vec2f, fx: vec4f, t: f32) -> f32 {
    let banks = uv.y * uv.y * (0.21 + 0.17 * smoothstep(5.8, 7.9, uv.x));
    let fingers = 0.085 * (tile(uv.yx * vec2f(0.25, 0.081) + fx.w).g - 0.5);
    return t - arrival(uv.x) - banks - fx.w - fingers;
}

fn cooling(uv: vec2f, t: f32) -> f32 {
    let t0 = 2.12 + uv.x * 0.085 - 0.38 * uv.y * uv.y;
    return smoothstep(t0, t0 + 1.26, t);
}

fn currentUV(uv: vec2f, t: f32, phase: f32) -> vec2f {
    // Integrate the decreasing flow rate so the folds freeze in place.
    let dt = clamp(t - 2.23, 0.0, 1.42);
    let time = min(t, 3.65) - 0.5 * dt * dt / 1.42;
    let bank = uv.y * uv.y;
    let lag = 0.091 * bank + 0.031 * cos(2.83 * uv.x + 5.38 * uv.y);
    let run = time * (0.52 - 0.098 * bank);
    return vec2f(0.29 * uv.y + 0.035 * sin(1.57 * uv.x + time), 0.281 * uv.x + lag - run) + phase;
}

fn warp(local: vec3f, uv: vec2f, fx: vec4f, t: f32) -> vec3f {
    if fx.x < 1.5 || fx.x > 3.5 {
        return local;
    }
    let k = cooling(uv, t);
    let age = lavaAge(uv, fx, t);
    let st = currentUV(uv, t, fx.w);
    let slab = tile(st);
    let swells = tile(st * 0.53 + vec2f(0.27, 0.14));
    let depth = sqrt(max(0.0, 1.0 - uv.y * uv.y));
    let edge = 1.0 - smoothstep(0.82, 1.0, abs(uv.y));
    let leading = smoothstep(-0.032, 0.157, age);
    let root = smoothstep(fx.y, fx.y + 0.22, uv.x);
    let tip = 1.0 - smoothstep(fx.z - 0.41, fx.z, uv.x);
    let toe = exp(-34.0 * (age - 0.17) * (age - 0.17));
    let folds = 0.066 * (slab.r - 0.5) + 0.105 * (swells.g - 0.5);
    let wave = 0.037 * sin(19.9 * st.y + 3.9 * swells.g) + 0.029 * sin(41.0 * st.y);
    let volume = select(1.0, 0.73, fx.x > 2.5);
    let thickness = volume * (0.1 + 0.242 * depth + 0.061 * toe + folds + wave)
        * (1.0 - 0.37 * k) * (1.0 - 0.3 * smoothstep(6.41, 8.41, uv.x));
    let flood = leading * edge * root * tip;
    let h = mix(-0.19, thickness, flood);
    return local + vec3f(0.0, h, 0.0);
}

fn radiant(k: f32) -> vec3f {
    let b = clamp(k, 0.0, 1.18);
    let r = b * b;
    let g = r * r * r;
    return vec3f(0.91 * r + 2.49 * r * r, 0.431 * g + 0.026 * r * r, 0.022 * g * g);
}

fn rock(p: vec3f, n: vec3f, v: vec3f) -> vec3f {
    let blend = n * n;
    let st = p.xz * 0.44;
    let a = tile(st) * blend.y + tile(p.yz * 0.44) * blend.x + tile(p.xy * 0.44) * blend.z;
    let b = tile(2.84 * st + vec2f(0.37, 0.56) + 0.34 * p.y);
    let relief = 0.16 + 0.47 * a.b + 0.37 * b.b;
    let nn = normalize(n + 0.69 * vec3f(a.b - 0.5, 0.041, b.b - 0.5));
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let diffuse = max(dot(nn, sun), 0.0);
    let wet = pow(max(0.0, dot(reflect(-v, nn), sun)), 26.0);
    let ambient = vec3f(0.042, 0.055, 0.085) * (0.58 + 0.42 * max(0.0, nn.y));
    let surface = (ambient + vec3f(0.157, 0.139, 0.121) * diffuse) * relief * relief;
    return surface + vec3f(0.18, 0.15, 0.13) * wet * b.b;
}

fn shade(p: vec3f, local: vec3f, n: vec3f, v: vec3f, uv: vec2f, c: vec4f, fx: vec4f, t: f32) -> vec4f {
    if fx.x < 1.5 {
        let isTalus = fx.x > 0.5;
        let channel = select(uv, fx.yz, isTalus);
        let variation = select(1.0, fx.w, isTalus);
        let soil = mix(vec3f(0.065, 0.06, 0.069), vec3f(0.031, 0.032, 0.039), tile(p.xz * 0.167).b);
        let base = rock(p, n, v) * variation;
        let albedo = mix(base + 0.63 * soil, base, smoothstep(0.0, 0.32, p.y));
        let near = exp(-1.68 * max(0.0, abs(channel.y) - 0.87));
        let age = t - arrival(channel.x);
        let heat = smoothstep(-0.25, 0.14, age) * (1.0 - 0.88 * cooling(vec2f(channel.x, 0.63), t));
        let side = normalize(vec3f(0.626 * channel.y, -0.35, -0.78 * channel.y));
        let bounce = 0.13 + 0.75 * max(dot(n, side), 0.0);
        let highlight = pow(max(0.0, dot(reflect(-v, n), side)), 7.2);
        let warmth = vec3f(0.73, 0.079, 0.002) * near * heat *
            (bounce + 1.21 * highlight) * (0.31 + 0.82 * tile(p.xz * 0.39).b);
        return vec4f(albedo + warmth, c.a);
    }
    if fx.x < 3.5 {
        let age = lavaAge(uv, fx, t);
        let cool = cooling(uv, t);
        let bank = abs(uv.y);
        let st = currentUV(uv, t, fx.w);
        let lip = 1.0 - smoothstep(0.016, 0.23, p.y - local.y);
        let rolled = st + vec2f(0.037 * lip, -0.082 * lip);
        let sheetA = tile(rolled);
        let sheetB = tile(1.91 * st + vec2f(0.013 * sheetA.g, 0.021 * sheetA.r));
        let grain = tile(4.12 * st + 0.134);
        let eddy = tile(st * 0.47 + vec2f(0.54, 0.29));
        let leading = 1.0 - smoothstep(0.023, 0.42, age);
        let folds = 0.58 * sheetA.r + 0.27 * sheetB.r + 0.15 * grain.r;
        let cracks = max(sheetA.a, 0.66 * sheetB.a);
        let current = 0.52 * sheetA.g + 0.21 * sheetB.g + 0.27 * eddy.g;
        let liquid = 0.257 + 0.981 * current + 0.53 * (folds - 0.5)
            - 0.35 * bank * bank + 0.186 * cracks + 0.046 * leading - 0.219 * lip;
        let temperature = liquid - 0.457 * cool + 0.28 * cool * cracks;
        let exposure = smoothstep(0.271, 0.566, temperature + 0.21 * cracks);
        let crust = rock(local, n, v) * (0.22 + 0.94 * folds);
        let under = vec3f(0.063, 0.0041, 0.001) * (1.0 - 0.84 * cool);
        let vein = cool * cracks * (0.52 + 0.36 * grain.g);
        let hot = radiant(max(temperature * exposure, vein));
        let skin = crust + under + hot;
        return vec4f(skin, c.a * smoothstep(-0.044, 0.013, age));
    }
    if fx.x < 4.5 {
        let rockFace = rock(local * 0.33 + vec3f(fx.y), n, v);
        let fissures = tile(local.xz * 0.31 + vec2f(fx.y));
        let underside = 1.0 - smoothstep(-0.61, 0.64, uv.y);
        let edge = smoothstep(0.67, 1.05, uv.x + 0.24 * (fissures.g - 0.5));
        let heat = 0.61 * underside + 0.18 * edge + 0.47 * fissures.a * edge;
        return vec4f(rockFace + radiant(heat * (1.0 - 0.56 * fx.z)), c.a);
    }
    let speck = tile(local.xz * 0.05 + vec2f(fx.y));
    return vec4f(radiant(0.98 + 0.29 * speck.g - 0.36 * fx.z), c.a);
}
