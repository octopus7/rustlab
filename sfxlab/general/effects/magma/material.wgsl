// The red fringe persists after the yellow core has cooled.
fn blackbody(temp: f32) -> vec3f {
    let k = clamp(temp, 0.0, 1.16);
    let k2 = k * k;
    let k4 = k2 * k2;
    return vec3f(0.93 * k2 + 2.51 * k4, 0.424 * k4 * k2 + 0.014 * k4, 0.019 * k4 * k4 * k4);
}

fn ringWave(pos: vec2f, center: vec2f, age: f32) -> f32 {
    let d = length(pos - center) - age * 1.92;
    return exp(-4.1 * d * d) * cos(14.0 * d) * smoothstep(-0.09, 0.2, age) *
        (1.0 - smoothstep(0.21, 1.21, age));
}

fn warp(local: vec3f, uv: vec2f, fx: vec4f, t: f32) -> vec3f {
    if fx.x > 0.5 {
        return local;
    }
    let at = local.xz;
    let age = t - uv.y;
    let geode = tile(at * 0.236);
    let rise = smoothstep(-0.39, -0.07, age + 0.28 * geode.r);
    let boiling = smoothstep(-0.03, 0.31, age) * (1.0 - 0.54 * smoothstep(2.8, 4.12, t));
    let cell = tile(at * 0.228 + vec2f(t * 0.073, -t * 0.061));
    let ripple = ringWave(at, vec2f(-0.71, -0.36), t - 1.35)
        + ringWave(at, vec2f(1.36, 0.17), t - 1.89)
        + ringWave(at, vec2f(-1.98, 0.54), t - 2.08)
        + ringWave(at, vec2f(0.61, -1.24), t - 2.52)
        + ringWave(at, vec2f(-0.83, 0.95), t - 3.34);
    let wave = 0.019 * sin(6.1 * at.x + 3.31 * at.y - 5.25 * t) + 0.039 * ripple
        + 0.127 * (cell.g - 0.5) + 0.034 * (cell.a - 0.5);
    let h = -0.045 + rise * (0.067 + 0.041 * geode.b) +
        boiling * (0.114 + wave) - 0.217 * smoothstep(0.868, 1.0, uv.x);
    return vec3f(at.x, h, at.y);
}

fn basalt(n: vec3f, v: vec3f, st: vec2f, stone: vec4f) -> vec3f {
    let grit = tile(st * 3.21);
    let bump = normalize(n + vec3f(stone.b - 0.47, 0.02, grit.b - 0.46) * 0.84);
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let diffuse = max(0.0, dot(bump, sun));
    let gloss = pow(max(0.0, dot(reflect(-v, bump), sun)), 24.0);
    let grain = (0.15 + 0.85 * stone.b) * (0.4 + 0.69 * grit.b);
    let ambient = vec3f(0.026, 0.032, 0.048) * (0.65 + 0.35 * bump.y);
    return (ambient + vec3f(0.102, 0.093, 0.082) * diffuse) * grain
        + vec3f(0.156, 0.138, 0.113) * gloss * grit.g;
}

fn shade(p: vec3f, local: vec3f, n: vec3f, v: vec3f, uv: vec2f, c: vec4f, fx: vec4f, t: f32) -> vec4f {
    if fx.x < 0.5 {
        let st = p.xz * 0.236;
        let fixedRock = tile(st);
        let age = t - uv.y;
        let melt = smoothstep(-0.028, 0.29, age + 0.31 * (fixedRock.g - 0.5));
        let front = smoothstep(-0.45, -0.04, age + 0.38 * fixedRock.r);
        let cool = smoothstep(2.81, 4.06, t);
        let speed = (t - 0.38 * cool) * 0.029;
        let buoyancy = tile(st * 0.67 + vec2f(0.13, -0.08) * t);
        let eddies = (buoyancy.gb - 0.5) * 0.072;
        let stream = st + vec2f(-p.z, p.x) * 0.45 * speed - speed * normalize(p.xz + vec2f(0.8, 0.49));
        let liquid = tile(stream + eddies + 0.017 * vec2f(sin(2.4 * t), cos(1.8 * t)));
        let glass = tile(stream * 1.84 + eddies.yx * 0.75 + vec2f(0.0, speed));
        let heat = 0.654 + 0.858 * (liquid.g - 0.5) + 0.176 * liquid.r +
            0.241 * (glass.g - 0.5) + 0.127 * (liquid.a - 0.5) + 0.21 * (buoyancy.g - 0.5);
        let slag = smoothstep(0.24, 0.46 + 0.29 * cool, heat + 0.12 * glass.r);
        let core = heat * slag - 0.21 * cool + 0.17 * glass.r * cool;
        let hotEdge = 1.0 - smoothstep(0.79, 1.01, uv.x + 0.1 * (fixedRock.g - 0.55));
        let fissure = (0.05 + 0.94 * pow(fixedRock.r, 1.65)) * front;
        let thermal = mix(fissure, core, melt * hotEdge);
        let coal = basalt(n, v, st, fixedRock);
        let bounce = vec3f(0.057, 0.004, 0.001) * melt * (1.0 - cool * 0.8);
        return vec4f(coal + bounce + blackbody(thermal), c.a * smoothstep(-0.003, 0.018, p.y));
    }
    if fx.x < 2.5 {
        let st = local.xz * 0.88 + vec2f(0.44, 0.21) * local.y + vec2f(fx.y, 1.7 * fx.y);
        let stone = tile(st);
        let rock = basalt(n, v, st, stone);
        let shore = fx.x > 1.5;
        let glow = fx.z * select(1.0, 0.43, shore);
        let slope = (1.0 - max(n.y, 0.0)) * 0.31;
        let edge = smoothstep(0.76, 1.09, uv.x + 0.17 * (stone.b - 0.5));
        let waterline = 1.0 - smoothstep(-0.36, 0.71, uv.y + 0.37 * (stone.b - 0.5));
        let faceLight = max(0.0, dot(n, normalize(vec3f(-p.x, -0.5, -p.z))));
        let veins = pow(stone.r, 2.22) * smoothstep(0.23, 0.72, stone.g) * (0.26 + 0.47 * uv.x);
        let erosion = 0.52 * waterline + 0.12 * edge + 0.79 * veins;
        let incandescent = blackbody(erosion * glow);
        let rimWarmth = vec3f(0.33, 0.042, 0.003) * glow * (slope + 0.23 * edge + 0.63 * faceLight) * stone.b;
        return vec4f(rock * fx.w + incandescent + rimWarmth, c.a * smoothstep(-0.003, 0.008, p.y));
    }
    // The balloon cools and darkens on top. Its stretched rim stays bright.
    let st = vec2f(local.x - local.z * 0.34, local.z + local.y * 0.77) * 0.231 + vec2f(fx.y);
    let coat = tile(st);
    let grain = tile(local.xz * 0.37 + local.y * vec2f(0.23, 0.16) + vec2f(fx.y, 0.19 * t));
    let bubble = fx.x < 3.5;
    let spatter = fx.x > 4.5;
    let axis = normalize(local + vec3f(0.0, 0.001, 0.0));
    let facing = clamp(dot(v, axis), 0.0, 1.0);
    let rim = 1.0 - facing;
    let skin = smoothstep(0.26, 0.67, coat.g + 0.2 * coat.r - 0.19 * local.y);
    let temp = select(0.59 + 0.19 * fx.z, 0.31 + 0.42 * skin, bubble)
        + 0.39 * (coat.g - 0.45) + 0.08 * coat.a + 0.074 * rim
        + select(0.27 * (grain.g - 0.5) + 0.14 * grain.r, 0.113, spatter);
    let glint = pow(clamp(dot(axis, normalize(vec3f(-0.4, 0.78, 0.53))), 0.0, 1.0), 27.0);
    return vec4f(blackbody(temp) + vec3f(1.06, 0.35, 0.051) * glint, c.a);
}
