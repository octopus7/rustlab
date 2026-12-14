// A votive for the autumn shrine. Model space is in tenths of a scene unit.
fn join_wax(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - k * 0.25 * h * h;
}

fn drip(p: vec3f, center: vec2f, low: f32, width: f32) -> f32 {
    let h = clamp(p.y - low, 0.0, 3.87 - low);
    let d = vec3f(p.xz - center, p.y - low - h);
    return length(d) - width * (0.71 + 0.26 * exp(-34.0 * h * h)
        + 0.33 * smoothstep(3.5, 4.0, low + h));
}

fn wax(p: vec3f, r: f32) -> f32 {
    let rim = smoothstep(0.42, 0.79, r);
    let lip = 3.87 + rim * (0.18 + 0.10 * sin(6.0 * p.x + 2.0 * p.z)
             + 0.065 * cos(8.0 * p.z - p.x * 3.0));
    let side = r - 0.795 + 0.010 * sin(7.0 * p.x + 1.9 * p.y + 6.4 * p.z);
    let profile = vec2f(side, (p.y - lip) * 0.72);
    var d = length(max(vec2f(0), profile)) + min(max(profile.x, profile.y), 0.0) - 0.053;
    d = max(d, 0.62 - p.y);
    if (r > 0.48 && p.y > 1.6) {
        var drops = drip(p, vec2f(-0.465, 0.689), 2.02, 0.127);
        drops = min(drops, drip(p, vec2f(-0.232, 0.803), 3.34, 0.108));
        drops = min(drops, drip(p, vec2f(0.349, 0.762), 2.88, 0.158));
        drops = min(drops, drip(p, vec2f(0.829, 0.179), 2.47, 0.091));
        drops = min(drops, drip(p, vec2f(-0.814, -0.165), 3.04, 0.154));
        drops = min(drops, drip(p, vec2f(0.592, -0.585), 3.31, 0.105));
        drops = min(drops, drip(p, vec2f(-0.173, -0.815), 2.29, 0.135));
        drops = min(drops, drip(p, vec2f(0.036, -0.842), 3.72, 0.109));
        d = join_wax(d, drops, 0.14);
    }
    return d;
}

// Local coordinates around the centre line of one of eight chased petals.
fn petal(p: vec3f, r: f32, inner: bool) -> vec3f {
    let t = atan2(p.x, p.z) * 1.27323954 + select(0.50, 0.0, inner);
    let a = (fract(t) - 0.5) * 0.78539816;
    let x = r * sin(a);
    let offset = vec2f(r * cos(a), p.y) - select(vec2f(1.385, 0.877), vec2f(1.08, 1.127), inner);
    let axis = select(vec2f(0.832, 0.555), vec2f(0.381, 0.925), inner);
    let y = dot(offset, axis);
    let z = dot(offset, vec2f(-axis.y, axis.x)) - 0.35 * y * y - 0.64 * x * x;
    return vec3f(x, y, z);
}

fn leaf_width(q: vec3f, inner: bool) -> f32 {
    return select(0.453, 0.399, inner) - q.y * q.y * select(0.675, 0.741, inner);
}

fn leaf(q: vec3f, inner: bool) -> f32 {
    let edge = abs(q.x) - leaf_width(q, inner);
    return max(0.64 * edge, 0.71 * abs(q.z) - 0.035) - 0.021;
}

fn relic(p: vec3f) -> vec2f {
    // IDs: 1 beeswax, 2 wick, 3 bronze, 4 enamel, 5 and 6 lotus petals.
    let r = length(p.xz);
    var hit = vec2f(wax(p, r), 1.0);
    if (p.y > 3.63) {
        let k = clamp(p.y - 3.76, 0.0, 0.64);
        let w = vec3f(p.x + 0.31 * k * k, p.y - 3.76 - k, p.z + 0.07 * k);
        if (length(w) - 0.039 < hit.x) { hit = vec2f((length(w) - 0.039) * 0.78, 2.0); }
    }
    if (p.y > 2.15) {
        return vec2f(min(hit.x, p.y - 1.95), hit.y);
    }
    let q = vec2f(r, p.y);
    let foot = max(r - 1.37, abs(p.y - 0.12) - 0.10) - 0.051;
    let plinth = max(r - 1.26, abs(p.y - 0.47) - 0.22) - 0.025;
    let roll = length(vec2f(r - 1.29, abs(p.y - 0.36) - 0.122)) - 0.061;
    let fillet = length(q - vec2f(1.08, 0.728)) - 0.12;
    let ridge = length(q - vec2f(1.416, 0.096)) - 0.041;
    let stand = min(min(foot, plinth), min(min(roll, ridge), fillet));
    if (stand < hit.x) { hit = vec2f(stand, select(3.0, 4.0, stand == plinth && p.y < 0.48)); }
    let outer = leaf(petal(p, r, false), false);
    let inner = leaf(petal(p, r, true), true);
    if (outer < hit.x) { hit = vec2f(outer, 5.0); }
    if (inner < hit.x) { hit = vec2f(inner, 6.0); }
    return hit;
}

fn normal_at(p: vec3f) -> vec3f {
    let e = vec2f(0.004, -0.004);
    return normalize(e.xyy * relic(p + e.xyy).x + e.yyx * relic(p + e.yyx).x +
                     e.yxy * relic(p + e.yxy).x + e.xxx * relic(p + e.xxx).x);
}

// Local occlusion in the creases under the drips and between the petals.
fn relief(p: vec3f, n: vec3f) -> f32 {
    let small = clamp(relic(p + 0.077 * n).x / 0.062, 0.0, 1.0);
    let large = clamp(relic(p + 0.213 * n).x / 0.15, 0.0, 1.0);
    return (0.45 + 0.28 * small + 0.27 * large) * (0.27 + 0.73 * smoothstep(0.0, 0.11, p.y));
}

fn shade_relic(p: vec3f, rd: vec3f, id: f32, lamp: vec3f, light: f32) -> vec3f {
    let n = normal_at(p);
    let r = length(p.xz);
    let v = reflect(rd, n);
    let l = normalize(lamp - p);
    let bounce = 0.57 + 0.43 * dot(n, normalize(vec3f(-0.75, 0.49, 0.39)));
    let edge = pow(clamp(1.0 + dot(n, rd), 0.0, 1.0), 2.5);
    let polish = pow(max(0.0, dot(l, v)), 14.0);
    let patina = fbm3(p * 8.8);
    if (id < 1.5) {
        let depth = max(0.0, 4.14 - p.y);
        let melt = smoothstep(3.64, 3.9, p.y) * (1.0 - smoothstep(0.38, 0.62, r));
        let sss = exp(-vec3f(0.86, 1.68, 3.93) * depth);
        let hot = sss * vec3f(1.04, 0.457, 0.109) * light;
        let ao = 0.29 + 0.71 * smoothstep(0.91, 2.11, p.y);
        let ambient = vec3f(0.54, 0.491, 0.444) * (0.27 + 0.85 * bounce);
        let gloss = pow(max(dot(v, normalize(vec3f(-0.9, 0.31, 0.31))), 0.0), 18.0);
        var col = ambient + hot * (0.87 + 0.51 * dot(l, n));
        col += vec3f(0.98, 0.73, 0.41) * (0.18 * edge + 0.27 * gloss + 0.29 * polish);
        col *= 0.924 + 0.112 * patina + noise3(p * 43.0) * 0.042;
        let meniscus = exp(-pow((r - 0.395) * (r - 0.395) * 218.0, 1.4));
        let liquid = vec3f(0.52, 0.19, 0.031) + vec3f(1.0, 0.68, 0.29)
            * (0.28 * meniscus + polish + 0.37 * r + 0.026 * patina);
        // Leave headroom for the light scattered around the wick.
        let body = mix(col * relief(p, n), liquid, melt) * ao;
        return body / (vec3f(1.0) + 0.39 * max(vec3f(0.0), body - vec3f(0.57)));
    }
    if (id < 2.5) {
        return vec3f(0.031, 0.014, 0.012) + vec3f(1.0, 0.252, 0.046)
            * smoothstep(4.26, 4.42, p.y) * (0.4 + 1.2 * patina);
    }
    let key = pow(max(dot(v, normalize(vec3f(-0.77, 0.45, 0.28))), 0.0), 20.0);
    let cool = pow(max(dot(v, normalize(vec3f(0.46, 0.42, -0.84))), 0.0), 10.0);
    let strip = exp(-39.0 * (v.x + 0.05) * (v.x + 0.05)) * abs(v.z);
    let grazing = max(0.0, dot(n, l));
    let amber = vec3f(1.0, 0.63, 0.255);
    var metal = vec3f(0.231, 0.109, 0.043) * (0.21 + bounce);
    metal += amber * (0.27 * grazing + 0.67 * key + 0.38 * strip + 0.96 * polish * light);
    metal += vec3f(0.46, 0.54, 0.61) * (0.48 * cool + 0.44 * edge);
    let enamel = vec3f(0.018, 0.141, 0.171) * (0.54 + 0.87 * bounce)
        + vec3f(0.21, 0.51, 0.64) * (0.39 * key + 0.6 * cool + 0.44 * edge + 0.19 * strip)
        + amber * (0.5 * polish * light);
    if (id == 4.0) {
        let arc = abs(fract(atan2(p.x, p.z) * 3.8197186 + 0.5) - 0.5);
        let cut = abs(arc * 0.18 + abs(p.y - 0.36) - 0.068);
        metal = mix(metal, enamel, smoothstep(0.004, 0.018, cut));
    }
    if (id >= 5.0) {
        let inner = id == 6.0;
        let q = petal(p, r, inner);
        let width = leaf_width(q, inner);
        let margin = width - abs(q.x);
        let veins = abs(fract((q.y - 1.1 * abs(q.x)) * 5.0 + 0.5) - 0.5);
        let ink = max(1.0 - smoothstep(0.025, 0.049, abs(q.x)), 1.0 - smoothstep(0.019, 0.043, abs(margin - 0.122)));
        let rim = 1.0 - smoothstep(0.047, 0.077, margin);
        let surface = enamel * (0.84 + 0.24 * smoothstep(0.02, 0.20, veins));
        let fine_gold = metal + amber * (0.15 + 0.23 * rim + 0.47 * polish);
        metal = mix(surface, fine_gold, max(rim, ink));
        metal *= 0.58 + 0.42 * smoothstep(-0.5, 0.59, q.y);
    }
    return metal * (0.75 + 0.37 * patina + 0.11 * noise3(p * 56.0)) * relief(p, n);
}

// Integrate the wax vapour and the burning envelope separately. Blue
// emission appears where fresh air enters at the rim of the flame.
fn votive_fire(p: vec3f, time: f32, height: f32) -> vec4f {
    let h = (p.y - 4.185) / height;
    let flutter = sin(time * 5.1 - h * 3.2) + 0.42 * sin(time * 10.14 - h * 5.0);
    let eddy = noise3(vec3f(p.xz * 2.4, h * 4.5 - time * 5.2)) - 0.5;
    let bend = vec2f(0.178 * flutter, 0.112 * sin(4.2 * time - 3.8 * h));
    let center = vec2f(-0.105, -0.036) + h * h * (bend + vec2f(0.36 * eddy, 0.0));
    let radial = length((p.xz - center) * vec2f(0.94, 1.07));
    let width = 0.56 * sqrt(max(0.0, h * (1.0 - h))) * (1.22 - h) + 0.041 * eddy;
    let sdf = radial - width;
    let envelope = smoothstep(0.0, 0.086, h) * (1.0 - smoothstep(0.88, 1.02, h));
    let blue = (1.0 - smoothstep(0.10, 0.31, h)) * exp(-470.0 * sdf * sdf);
    let wax_gas = smoothstep(0.196 + eddy * 0.09, 0.325, h + radial * 0.36);
    let bright = smoothstep(-0.005, 0.14, -sdf) * (1.0 - smoothstep(0.5, 1.02, h));
    let density = (1.0 - smoothstep(-0.043, 0.064, sdf)) * wax_gas * (4.1 + 2.5 * bright);
    let emit = mix(vec3f(1.78, 0.413, 0.029), vec3f(1.65, 1.36, 0.93), bright);
    return vec4f(emit * density + vec3f(0.07, 0.67, 1.95) * 3.24 * blue, density + 3.43 * blue) * envelope;
}

fn dust(eye: vec3f, rd: vec3f, stop: f32, time: f32) -> vec3f {
    var result = vec3f(0.0);
    for (var i = 0; i < 25; i++) {
        let fi = f32(i);
        let seed = hash21(vec2f(fi, 7.3));
        let age = fract(time * (0.091 + 0.082 * seed) + fi * 0.618034);
        let angle = 6.28318 * hash21(vec2f(fi, 5.47)) + 0.87 * age;
        let radius = 0.87 + hash21(vec2f(fi, 0.41)) * 2.37;
        let pos = vec3f(cos(angle) * radius, 1.32 + 5.12 * age, sin(angle) * radius)
                + 0.15 * sin(vec3f(1.0, 1.4, 2.2) * time + vec3f(fi * 7.23));
        let t = dot(pos - eye, rd);
        let offset = (eye - pos) + t * rd;
        let d2 = dot(offset, offset);
        if (t >= stop || d2 > 0.03) { continue; }
        let shimmer = sin(3.1415926 * age) * (0.48 + 0.33 * sin(time * 2.17 + 4.78 * fi));
        let spark = exp(-d2 / (0.00014 + 0.00039 * seed)) + 0.078 * exp(-d2 / 0.0061);
        result += vec3f(1.0, 0.667, 0.24) * spark * shimmer;
    }
    return result;
}

fn candle(ro: vec3f, rd: vec3f, time: f32) -> vec4f {
    let eye = ro * 10.0;
    let lamp = vec3f(-0.11 + 0.05 * sin(time * 5.2), 4.79, -0.03 + 0.06 * sin(time * 4.39));
    let flicker = noise3(vec3f(time * 6.1, 11.34, 4.36)) - 0.5;
    let light = 1.0 + 0.157 * flicker + 0.027 * sin(7.6 * time);
    let height = 2.02 + 0.32 * flicker + 0.119 * sin(4.79 * time);
    let box = boxRange(eye, rd, vec3f(-2.28, 0.0, -2.28), vec3f(2.28, 4.46, 2.28));
    var stop = 1e4;
    var rgb = studio(rd);
    if (rd.y < -0.00001) {
        stop = -eye.y / rd.y;
        let ground = (eye + rd * stop).xz;
        let r = length(ground);
        let bounce = exp(-0.095 * r * r) * (0.76 + 0.39 * fbm(ground * 4.1));
        let shadow = smoothstep(1.28, 2.68, r);
        rgb = (rgb + vec3f(0.18, 0.084, 0.029) * light * bounce) * shadow;
    }
    var t = box.x;
    for (var i = 0; i < 136 && t < min(stop, box.y); i++) {
        let p = eye + t * rd;
        let h = relic(p);
        if (h.x < 0.0028) {
            stop = t;
            rgb = shade_relic(p, rd, h.y, lamp, light);
            break;
        }
        t += 0.82 * h.x;
    }
    let span = boxRange(eye, rd, vec3f(-0.76, 4.185, -0.55), vec3f(0.64, 6.60, 0.55));
    let dz = min(span.y, stop) - span.x;
    if (dz > 0.0) {
        let count = ceil(dz / 0.022);
        let step_length = dz / count;
        var emission = vec3f(0.0);
        var transmission = 1.0;
        for (var i = 0; i < i32(count); i++) {
            let p = eye + rd * (span.x + step_length * (f32(i) + 0.5));
            let gas = votive_fire(p, time, height);
            let att = exp(-gas.w * step_length);
            emission += transmission * gas.rgb * ((1.0 - att) / max(1e-6, gas.w));
            transmission *= att;
        }
        rgb = emission + transmission * rgb;
    }
    let d = dot(lamp - eye, rd);
    let off = (eye + d * rd - lamp) * vec3f(1.0, 0.77, 1.0);
    let d2 = dot(off, off);
    let glow = 0.31 * exp(-d2 * 2.14) + 0.16 * exp(-d2 * 0.39) + 0.054 * exp(-d2 * 0.12);
    rgb += vec3f(1.0, 0.382, 0.057) * glow * light * smoothstep(-1.01, 0.1, stop - d);
    return vec4f(clamp(rgb, vec3f(0.0), vec3f(1.0)), stop);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    // Two subpixel rays smooth the fine metalwork without blurring the flame.
    let shift = (dpdx(rd) + 0.78 * dpdy(rd)) * 0.246;
    var rgb = vec3f(0.0);
    var stop = 1e4;
    for (var k = -1; k <= 1; k += 2) {
        let hit = candle(ro, normalize(rd + f32(k) * shift), time);
        rgb += hit.xyz * 0.5;
        stop = min(stop, hit.w);
    }
    return rgb + dust(ro * 10.0, rd, stop, time);
}
