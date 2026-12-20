// A pillar with a hollow crown, a bent cotton wick and flowing beads of wax.
const POOL_Y = 0.236;
const WICK_END = vec3f(-0.007, 0.287, 0.004);

fn wax_join(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0);
    return min(a, b) - 0.25 * h * h / k;
}

fn wax_bead(p: vec3f, center: vec2f, end_y: f32, size: f32) -> f32 {
    let y = clamp(p.y, end_y, 0.241);
    let bulb = 1.0 - smoothstep(end_y, end_y + 1.7 * size, y);
    let radius = size * (0.68 + 0.36 * bulb + 0.70 * smoothstep(0.212, 0.241, y));
    return length(vec3f(p.xz - center, p.y - y)) - radius;
}

fn wax_distance(p: vec3f) -> f32 {
    let radius = length(p.xz);
    let wave = noise3(vec3f(p.xz * 19.0, 5.8)) - 0.5;
    let lip = 0.256 + 0.016 * wave + 0.0025 * sin(64.0 * p.x + 33.0 * p.z);
    let side = radius - 0.090 - 0.0018 * wave;
    let body = -wax_join(-side, p.y, 0.007);
    let crown = -wax_join(-body, lip - p.y, 0.013);
    let basin = min(0.063 + 0.006 * wave - radius, p.y - 0.222);
    var wax = -wax_join(-crown, -basin, 0.014);

    // Beads share a thin meandering film, thickening as they approach the lip.
    let q = p + 0.0013 * sin(p.y * vec3f(85.0, 0.0, 73.0) + p.zxx * vec3f(25.0, 0.0, 31.0));
    var bead = wax_bead(q, vec2f(-0.040, 0.079), 0.156, 0.009);
    bead = min(bead, wax_bead(q, vec2f(-0.026, 0.085), 0.197, 0.006));
    bead = min(bead, wax_bead(q, vec2f( 0.014, 0.087), 0.222, 0.010));
    bead = min(bead, wax_bead(q, vec2f( 0.057, 0.068), 0.125, 0.008));
    bead = min(bead, wax_bead(q, vec2f( 0.086, 0.019), 0.197, 0.010));
    bead = min(bead, wax_bead(q, vec2f( 0.078,-0.042), 0.146, 0.008));
    bead = min(bead, wax_bead(q, vec2f( 0.061,-0.064), 0.215, 0.008));
    bead = min(bead, wax_bead(q, vec2f(-0.009,-0.088), 0.134, 0.009));
    bead = min(bead, wax_bead(q, vec2f(-0.060,-0.066), 0.194, 0.008));
    bead = min(bead, wax_bead(q, vec2f(-0.085,-0.023), 0.174, 0.009));
    bead = min(bead, wax_bead(q, vec2f(-0.083, 0.032), 0.106, 0.007));
    wax = wax_join(wax, bead, 0.006);
    return wax;
}

fn wick_distance(p: vec3f) -> f32 {
    let t = clamp((p.y - POOL_Y) / (WICK_END.y - POOL_Y), 0.0, 1.0);
    let axis = mix(vec3f(0.0, POOL_Y, 0.0), WICK_END, t)
             + vec3f(0.020, 0.0, 0.007) * (t * (1.0 - t));
    return length(p - axis) - 0.0026;
}

fn candle_distance(p: vec3f) -> f32 {
    return min(wick_distance(p), wax_distance(p));
}

fn wax_normal(p: vec3f) -> vec3f {
    let e = vec2f(0.00045, -0.00045);
    return normalize(e.xyy * wax_distance(p + e.xyy) + e.yyx * wax_distance(p + e.yyx)
                   + e.yxy * wax_distance(p + e.yxy) + e.xxx * wax_distance(p + e.xxx));
}

// Estimate how much of the luminous envelope is visible above the rim.
fn wax_visibility(p: vec3f, toward: vec3f) -> f32 {
    var visible = 1.0;
    var t = 0.003;
    for (var i = 0; i < 10; i++) {
        let d = candle_distance(p + t * toward);
        visible = min(visible, 4.0 * d / t);
        t += max(0.001, d);
        if t > 0.089 || visible < 0.01 { break; }
    }
    return clamp(visible, 0.0, 1.0);
}

fn shade_wax(p: vec3f, rd: vec3f, lamp: vec3f, light: f32) -> vec3f {
    let n = wax_normal(p);
    let l = normalize(lamp - p);
    let key = normalize(vec3f(-0.52, 0.53, 0.71));
    let h = normalize(key - rd);
    let edge = clamp(dot(n, -rd), 0.0, 1.0);
    let fill = max(0.0, dot(n, key));
    let warm = exp(-10.0 * max(0.0, 0.250 - p.y)) * light;
    let grain = noise3(p * 315.0) + 0.48 * noise3(p * 41.0) - 0.74;
    let ao = clamp(wax_distance(p + n * 0.009) / 0.009, 0.0, 1.0);
    let foot = smoothstep(0.0, 0.036, p.y);

    // Warm transmitted light dominates the thin wall beneath the melt pool.
    var color = vec3f(0.365, 0.225, 0.16) * (0.58 + 0.48 * fill);
    color += vec3f(0.91, 0.502, 0.196) * warm + vec3f(0.107, 0.143, 0.126) * warm * warm;
    color *= (0.50 + 0.50 * edge) * (0.44 + 0.56 * ao) * (0.58 + 0.42 * foot);
    color += vec3f(0.11, 0.10, 0.093) * pow(max(0.0, dot(n, h)), 34.0);
    let facing = max(0.0, dot(n, l));
    if facing > 0.0 {
        let visible = wax_visibility(p + 0.0007 * n, l);
        let glint = pow(max(0.0, dot(n, normalize(l - rd))), 42.0);
        color += vec3f(0.65, 0.43, 0.25) * visible * light * (0.44 * facing + glint);
    }
    return color + vec3f(0.025 * grain);
}

fn wax_ripple(p: vec2f, time: f32) -> vec2f {
    let t = fract(time);
    let r = length(p);
    let wave = exp(-790.0 * abs(r - 0.012 * t)) * (1.0 - t);
    return p * (wave * 0.43 / max(0.0005, r));
}

fn shade_pool(p: vec3f, rd: vec3f, lamp: vec3f, time: f32) -> vec3f {
    let r = length(p.xz);
    let meniscus = smoothstep(0.052, 0.065, r);
    let ripple = vec2f(noise3(vec3f(p.xz * 97.0, time * 1.3)),
                       noise3(vec3f(p.zx * 71.0, time * 1.5))) - vec2f(0.5);
    let bubbles = wax_ripple(p.xz - vec2f(0.036, 0.030), time * 0.72)
                + wax_ripple(p.xz + vec2f(0.047, 0.014), time * 0.58 + 0.25)
                + wax_ripple(p.xz - vec2f(0.013, -0.051), time * 0.86 + 0.66);
    let tilt = ripple * 0.073 - 6.0 * meniscus * p.xz + bubbles;
    let n = normalize(vec3f(tilt.x, 1.0, tilt.y));
    let l = normalize(lamp - p);
    let reflected = reflect(rd, n);
    let shine = pow(max(0.0, dot(reflected, l)), 22.0);
    let base = normalize(vec3f(-p.x, 0.017, -p.z));
    let streak = pow(max(0.0, dot(reflected, base)), 40.0);
    let visible = wax_visibility(p + vec3f(0.0, 0.001, 0.0), l);
    let edge = smoothstep(0.013, 0.063, r);
    let pool = mix(vec3f(0.98, 0.495, 0.140), vec3f(0.665, 0.232, 0.042), edge);
    let glint = 0.59 * shine + 0.63 * streak + 0.15 * meniscus + 0.52 * length(bubbles);
    return pool * (0.49 + 0.51 * visible) + vec3f(1.0, 0.82, 0.46) * glint;
}

fn candle_ground(p: vec3f, sky: vec3f, light: f32) -> vec3f {
    let r = length(p.xz);
    let contact = 1.0 - 0.88 * exp(-39.0 * max(r - 0.089, 0.0));
    let penumbra = 0.5 + 0.5 * smoothstep(0.17, 0.45, r);
    let amber = vec3f(0.234, 0.116, 0.043) * exp(-4.8 * r) * light;
    let floor_rgb = (vec3f(0.042, 0.040, 0.050) + amber * penumbra) * contact;
    return mix(floor_rgb, sky, smoothstep(0.6, 3.8, r));
}

// Integrate emission and extinction along the part of the ray before the first solid.
fn flame_volume(ro: vec3f, rd: vec3f, stop: f32, time: f32, wind: vec2f, height: f32) -> vec4f {
    let bounds = boxRange(ro, rd, vec3f(-0.078, 0.256, -0.078), vec3f(0.078, 0.256 + height, 0.078));
    let span = min(stop, bounds.y) - bounds.x;
    if span <= 0.0 { return vec4f(0.0, 0.0, 0.0, 1.0); }
    let count = clamp(i32(ceil(span / 0.0023)), 12, 84);
    let step_len = span / f32(count);
    var transmission = 1.0;
    var glow = vec3f(0.0);

    for (var i = 0; i < count; i++) {
        let p = ro + rd * (bounds.x + (f32(i) + 0.5) * step_len);
        let h = clamp((p.y - 0.256) / height, 0.0, 1.0);
        let sway = vec2f(sin(5.6 * time - 6.4 * h), cos(4.1 * time - 5.7 * h));
        let axis = wind * h * h + 0.0065 * h * sway;
        let puff = noise3(p * vec3f(53.0, 32.0, 53.0) - vec3f(0.0, 5.4 * time, 0.0)) - 0.5;
        let base = max(0.0, 1.0 - 3.8 * h);
        let radius = (0.047 - 0.025 * h) * (1.0 - h) * sqrt(1.0 - base * base);
        let r = length(p.xz - axis);
        let inward = radius * (1.0 + 0.067 * puff) - r;
        let fill = smoothstep(-0.0015, 0.003, inward);
        let shell = exp(-abs(inward) * 500.0);
        let fade = smoothstep(0.0, 0.033, h) * (1.0 - smoothstep(0.89, 1.0, h));

        // A cooler pocket of vapor beneath the luminous soot envelope.
        let chamber = length(vec2f(r / 0.025, (h - 0.028) / 0.316));
        let soot = smoothstep(0.82, 1.17, chamber + 0.026 * puff);
        let amber = smoothstep(0.079, 0.218, h) * soot;
        let fuel = smoothstep(0.178, 0.397, h) * soot;
        let core = smoothstep(-0.001, 0.006, inward) * soot * (1.0 - smoothstep(0.68, 0.96, h));
        let blue = mix(vec3f(0.028, 0.038, 0.118), vec3f(0.089, 0.44, 1.41), soot);
        let gold = mix(vec3f(1.5, 0.58, 0.067), vec3f(1.34, 1.36, 1.13), core);
        let emission = mix(blue, gold, amber);
        let density = (shell * 34.0 + fill * (41.0 - 38.0 * soot + 99.0 * fuel)) * fade;
        let alpha = 1.0 - exp(-density * step_len);
        let fringe = exp(-135.0 * abs(inward)) * amber * fade;
        glow += transmission * (emission * alpha + vec3f(6.9, 1.92, 0.28) * fringe * step_len);
        transmission *= 1.0 - alpha;
        if transmission < 0.004 { break; }
    }
    return vec4f(glow, transmission);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let wind = vec2f(0.017 * sin(1.92 * time) + 0.008 * sin(4.81 * time),
                     0.011 * cos(2.64 * time) + 0.006 * cos(3.76 * time));
    let flutter = noise3(vec3f(time * 7.2, 3.15, 6.85)) - 0.5;
    let height = 0.193 + 0.014 * flutter + 0.004 * sin(3.4 * time);
    let lamp = vec3f(0.18 * wind.x, 0.256 + 0.415 * height, 0.18 * wind.y);
    let light = 1.0 + 0.125 * flutter;
    var stop = 1e4;
    var color = studio(rd);

    if rd.y < -0.0001 && ro.y > 0.0 {
        stop = -ro.y / rd.y;
        color = candle_ground(ro + stop * rd, color, light);
        let t = (POOL_Y - ro.y) / rd.y;
        let pool = ro + t * rd;
        if t > 0.0 && length(pool.xz) < 0.070 {
            stop = t;
            color = shade_pool(pool, rd, lamp, time) * light;
        }
    }

    let bounds = boxRange(ro, rd, vec3f(-0.11, 0.0, -0.11), vec3f(0.11, 0.298, 0.11));
    var t = bounds.x;
    let limit = min(bounds.y, stop);
    for (var i = 0; i < 96 && t < limit; i++) {
        let p = ro + rd * t;
        let d = candle_distance(p);
        if d < 0.00019 {
            stop = t;
            if wick_distance(p) < 0.0002 {
                let ember = exp(-165.0 * length(p - WICK_END));
                color = vec3f(0.034, 0.016, 0.011) + vec3f(1.74, 0.337, 0.021) * ember * light;
            } else {
                color = shade_wax(p, rd, lamp, light);
            }
            break;
        }
        t += max(0.00052, 0.84 * d);
    }

    let along = max(0.0, dot(lamp - ro, rd));
    let radial = length(ro + along * rd - lamp);
    let visibility = smoothstep(-0.115, 0.115, stop - along);
    let haze = vec3f(0.142, 0.058, 0.017) * exp(-5.6 * radial)
             + vec3f(0.417, 0.134, 0.018) * exp(-18.6 * radial);
    color += haze * visibility * light;
    let flame = flame_volume(ro, rd, stop, time, wind, height);
    return clamp(flame.rgb + color * flame.a, vec3f(0.0), vec3f(1.0));
}
