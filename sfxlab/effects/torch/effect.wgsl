// Model in decimetres. A circular row of fifteen pierced diamonds.
fn vent_distance(p: vec3f) -> f32 {
    let turns = atan2(p.x, p.z) * (15.0 / 6.2831853);
    let arc = abs(fract(turns + 0.5) - 0.5) * 0.32;
    return 0.77 * arc + 0.54 * abs(p.y - 1.819) - 0.068;
}

// Distances returned by the surface function are conservative bounds for
// sphere tracing, including inside the hollow bowl.
fn brass_and_coals(p: vec3f) -> vec2f {
    let r = length(p.xz);
    let q = vec2f(r, p.y);
    let base = max(r - 0.77, abs(p.y - 0.07) - 0.045) - 0.022;
    let bell = max(abs(p.y - 0.32) - 0.19, (r + 1.42 * p.y - 0.89) * 0.57) - 0.016;
    let stem = max(r - 0.151, abs(p.y - 0.931) - 0.51);
    var metal = min(base, min(bell, stem));
    metal = min(metal, length(q - vec2f(0.68, 0.159)) - 0.035);
    // A pair of turned collars at opposite ends of the stem.
    let collar = vec2f(r - 0.208, abs(p.y - 0.93) - 0.388);
    metal = min(metal, length(collar) - 0.070);
    metal = min(metal, length(collar + vec2f(0.039, 0.105)) - 0.035);
    metal = min(metal, max(r - 0.197, abs(collar.y) - 0.071));

    let globe = length(vec2f(r, 1.11 * (p.y - 2.22)));
    var shell = max(0.90 * (abs(globe - 0.935) - 0.050), p.y - 2.143);
    if (shell < 0.20 && abs(p.y - 1.819) < 0.33 && r > 0.42) {
        shell = max(shell, -vent_distance(p));
    }
    metal = min(metal, shell);
    metal = min(metal, length(q - vec2f(0.935, 2.167)) - 0.072);
    metal = min(metal, length(q - vec2f(0.949, 2.038)) - 0.038);

    var fuel = 0.90 * (globe - 0.847);
    if (fuel < 0.14 && p.y > 1.97) {
        let surface = 2.10 + 0.12 * (noise3(p * 6.7) - 0.5);
        fuel = max(fuel, 0.53 * (p.y - surface));
    }
    return select(vec2f(metal, 1.0), vec2f(fuel, 2.0), fuel < metal);
}

fn trace_brazier(ro: vec3f, rd: vec3f, limit: f32) -> vec2f {
    let span = boxRange(ro, rd, vec3f(-1.02, 0.0, -1.02), vec3f(1.02, 2.25, 1.02));
    var t = span.x;
    let end = min(span.y, limit);
    for (var i = 0; i < 64 && t < end; i++) {
        let d = brass_and_coals(ro + rd * t);
        if (d.x < 0.00095) {
            return vec2f(t, d.y);
        }
        t += d.x * 0.94;
    }
    return vec2f(limit, 0.0);
}

fn brass_normal(p: vec3f) -> vec3f {
    let e = vec2f(0.003, -0.003);
    return normalize(e.xyy * brass_and_coals(p + e.xyy).x
                   + e.yyx * brass_and_coals(p + e.yyx).x
                   + e.yxy * brass_and_coals(p + e.yxy).x
                   + e.xxx * brass_and_coals(p + e.xxx).x);
}

fn surface_color(p: vec3f, rd: vec3f, material: f32, flicker: f32, time: f32) -> vec3f {
    let mottling = fbm3(p * 8.2);
    if (material > 1.5) {
        let cracks = smoothstep(0.42, 0.69, mottling + 0.18 * noise3(p * 32.0));
        let pulse = noise3(p * 4.5 - vec3f(0.0, 2.5 * time, 0.0));
        let heat = (0.32 + 0.68 * cracks) * (0.8 + 0.44 * pulse);
        return vec3f(1.47, 0.54 * heat, 0.075 * heat) * heat;
    }

    let n = brass_normal(p);
    let refl = reflect(rd, n);
    let light_dir = normalize(vec3f(0.04, 2.92, 0.11) - p);
    let wear = 0.53 + 0.64 * mottling + 0.32 * noise3(p * 59.0);
    let lambert = max(0.0, dot(n, normalize(vec3f(-0.72, 0.86, 0.49))));
    let fresnel = pow(clamp(1.0 + dot(n, rd), 0.0, 1.0), 3.0);
    // Reflect the fire and two tall studio sources fixed in the room.
    let key = pow(max(0.0, dot(refl, normalize(vec3f(-0.86, 0.27, 0.40)))), 21.0);
    let edge = pow(max(0.0, dot(refl, normalize(vec3f(0.91, 0.09, -0.44)))), 36.0);
    let strip = exp(-43.0 * refl.x * refl.x) * abs(refl.z);
    let from_fire = pow(max(0.0, dot(refl, light_dir)), 6.0);
    let rim = smoothstep(1.97, 2.23, p.y);
    let warmth = (0.18 + 0.82 * rim) * max(0.0, dot(n, light_dir));
    let ao = 0.47 + 0.53 * smoothstep(0.02, 0.23, p.y);
    var result = vec3f(0.039, 0.030, 0.027) + vec3f(0.19, 0.102, 0.042) * lambert;
    result += vec3f(0.71, 0.405, 0.162) * (key + 0.78 * edge + 0.23 * strip);
    result += vec3f(0.21, 0.20, 0.21) * fresnel;
    result += vec3f(1.0, 0.50, 0.115) * flicker * (warmth + 0.55 * from_fire + 0.24 * rim);
    // Light leaking onto the inside walls of the perforations.
    let inside = max(0.0, -dot(n.xz, p.xz));
    result += vec3f(0.77, 0.24, 0.044) * inside * smoothstep(1.47, 1.82, p.y) * flicker;
    if (abs(p.y - 1.819) < 0.24 && length(p.xz) > 0.54) {
        result += vec3f(0.28, 0.081, 0.012) * exp(-23.0 * abs(vent_distance(p))) * flicker;
    }
    let rim_light = pow(max(0.0, dot(n, normalize(vec3f(0.36, 0.23, -1.0)))), 3.0);
    result += vec3f(0.21, 0.12, 0.042) * rim_light;
    return result * wear * ao;
}

fn torch_floor(p: vec2f, rd: vec3f, flicker: f32) -> vec3f {
    let r = length(p);
    let sky = studio(rd);
    let shade = smoothstep(0.73, 1.04, r);
    let roughness = 0.76 + 0.47 * noise3(vec3f(p * 10.0, 5.6));
    let falloff = exp(-0.079 * r * r);
    let spill = smoothstep(0.65, 2.35, r) * falloff * roughness * flicker;
    let reflection = exp(-19.0 * pow(abs(dot(p, vec2f(rd.z, -rd.x))), 2.0));
    let bounce = 0.15 * exp(-0.54 * r * r) * reflection * roughness;
    return sky * (0.31 + 0.69 * shade) + vec3f(0.20, 0.088, 0.027) * spill
        + vec3f(0.46, 0.17, 0.031) * bounce * shade;
}

// Sample the emission and extinction coefficients in a moving 3D gas.
fn combustion(p: vec3f, time: f32) -> vec4f {
    let h = (p.y - 2.06) / 3.66;
    let gust = vec2f(0.26 + 0.22 * sin(2.3 * time - 3.7 * h), 0.21 * cos(1.86 * time - 4.8 * h));
    let crosswind = p.xz / 0.84 - h * gust;
    let stream = vec3f(crosswind.x * 1.14, h * 3.62 - time * 3.7, crosswind.y * 1.14);
    let eddy = vec2f(noise3(stream + vec3f(4.75, 0.8, 3.15)), noise3(stream.zxy + vec3f(8.2, 5.6, 12.1)))
        - vec2f(0.5);
    let twist = noise3(stream * 2.26 + vec3f(eddy.x, eddy.y, 7.5)) - 0.5;
    let warped = crosswind + (0.32 + 1.06 * h) * eddy
        + vec2f(eddy.y, -eddy.x) * (0.54 + 1.13 * h) * twist;
    let flow = vec3f(2.89 * warped.x, h * 5.1 - time * 5.48, 2.89 * warped.y);
    let turbulence = fbm3(flow + vec3f(0.26 * time, eddy.x + eddy.y, 5.31)) - 0.5;
    let detail = noise3(flow * 2.81 + vec3f(2.7 * turbulence, 0.23 * time, 5.9)) - 0.5;
    let radius = length(warped + vec2f(eddy.y, -eddy.x) * (2.2 * turbulence));
    let heat = 0.941 - h + 0.13 * sin(3.1 * h) - radius
        + (1.23 + 0.34 * h) * turbulence + 0.22 * detail;
    let lift = smoothstep(0.0, 0.045, h) * (1.0 - smoothstep(0.80, 1.26, h));
    let root = 1.0 - smoothstep(0.82, 0.94, length(p.xz) - 2.5 * h) * (1.0 - smoothstep(0.0, 0.23, h));
    let fire = smoothstep(-0.058, 0.11, heat) * lift * root;
    let yellow = smoothstep(0.02, 0.56, heat);
    let white = smoothstep(0.21, 0.73, heat);
    let front = exp(-155.0 * (heat - 0.048) * (heat - 0.048));
    let density = fire * (0.91 + 2.48 * yellow + 0.69 * front);
    let emission = vec3f(2.19 - 0.42 * yellow, 0.156 + 1.39 * yellow, 0.014 + 0.88 * white);
    let soot = smoothstep(0.32, 0.91, h) * (1.0 - smoothstep(1.02, 1.42, h))
        * (1.0 - smoothstep(0.2, 1.18, radius)) * smoothstep(-0.11, 0.42, turbulence + 0.29 * detail);
    let smoke = 0.79 * soot * (1.0 - fire);
    return vec4f(emission * density + vec3f(0.34, 0.295, 0.26) * smoke, density + smoke);
}

// The distance between the camera ray and each short, glowing 3D segment
// gives a spark's intensity. Retain the depth of the nearest luminous trail.
fn torch_sparks(ro: vec3f, rd: vec3f, limit: f32, time: f32) -> vec4f {
    let span = boxRange(ro, rd, vec3f(-2.6, 2.06, -2.6), vec3f(3.0, 7.42, 2.6));
    if (span.x >= min(limit, span.y)) {
        return vec4f(0.0);
    }
    var rgb = vec3f(0.0);
    var nearest = limit;
    for (var i = 0; i < 27; i++) {
        let seed = f32(i);
        let cycle = time * (0.49 + 0.33 * hash21(vec2f(seed, 19.3))) + seed * 0.618034;
        let age = fract(cycle);
        let id = vec2f(seed, floor(cycle));
        let a = hash21(id + vec2f(7.7, 11.9));
        let b = hash21(id + vec2f(4.1, 32.7));
        let phase = 7.34 * age + 21.7 * a;
        let angle = 6.2831853 * hash21(id) + 0.6 * age + 0.24 * sin(phase);
        let radial = vec2f(cos(angle), sin(angle));
        let spread = 0.49 + 1.16 * b;
        let rise = 3.68 + 1.39 * a;
        let radius = 0.48 + 0.31 * b + spread * age;
        let center = radius * radial + vec2f(0.38 * age, 0.0);
        let head = vec3f(center.x, 2.18 + rise * age, center.y) - ro;
        let along = dot(head, rd);
        let side = head - rd * along;
        if (dot(side, side) > 0.14) { continue; }

        // Tangent to the ascending spiral, in the direction of motion.
        let turn = 0.6 + 1.7616 * cos(phase);
        let tangent = radial * spread + vec2f(-radial.y, radial.x) * (radius * turn) + vec2f(0.38, 0.0);
        let trail = vec3f(tangent.x, rise, tangent.y) * (0.012 + 0.020 * b);
        let planar = trail - rd * dot(rd, trail);
        let f = clamp(dot(side, planar) / max(1e-8, dot(planar, planar)), 0.0, 1.0);
        let offset = side - f * planar;
        let d2 = dot(offset, offset);
        let depth = along - f * dot(rd, trail);
        if (d2 < 0.019 && depth < limit && depth > 0.0) {
            let width = 0.011 + 0.010 * a;
            let intensity = exp(-d2 / (width * width)) + 0.19 * exp(-d2 / 0.0026);
            let burn = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.43, 1.0, age));
            let sparkle = 0.84 + 0.21 * sin(age * 33.0 + b * 7.7);
            rgb += vec3f(1.63, 0.72 + 0.35 * b, 0.17) * burn * intensity * (1.0 - 0.72 * f) * sparkle;
            nearest = min(nearest, depth);
        }
    }
    return vec4f(rgb, nearest);
}

// Integrate a soft spherical pool of scattered light up to the first surface.
fn scatter(offset: vec3f, rd: vec3f, limit: f32, radius: f32) -> f32 {
    let t = dot(offset, rd);
    let delta = offset - rd * t;
    return exp(-dot(delta, delta) / (radius * radius)) * smoothstep(-1.0, 1.0, (limit - t) / radius);
}

fn volume_color(ro: vec3f, rd: vec3f, limit: f32, time: f32, background: vec3f) -> vec3f {
    let spark = torch_sparks(ro, rd, limit, time);
    let span = boxRange(ro, rd, vec3f(-1.9, 2.06, -1.9), vec3f(2.1, 7.26, 1.9));
    let distance = min(span.y, limit) - span.x;
    if (distance <= 0.0) {
        return background + spark.xyz;
    }
    let count = min(144.0, ceil(distance / 0.038));
    let ds = distance / count;
    var transmittance = 1.0;
    var visibility = 1.0;
    var radiance = vec3f(0.0);
    for (var i = 0; i < i32(count); i++) {
        let t = span.x + (f32(i) + 0.5) * ds;
        let p = ro + rd * t;
        if (dot(p.xz, p.xz) > 3.61) { continue; }
        let gas = combustion(p, time);
        let extinction = exp(-gas.w * ds);
        radiance += transmittance * gas.xyz * ((1.0 - extinction) / max(0.00001, gas.w));
        transmittance *= extinction;
        if (t < spark.w) { visibility = transmittance; }
        if (transmittance < 0.003) { break; }
    }
    return radiance + transmittance * background + visibility * spark.xyz;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = ro * 10.0;
    let flicker = 0.84 + 0.34 * noise3(vec3f(2.1, time * 6.9, 5.2));
    var range_end = 1e4;
    if (rd.y < -0.0001 && eye.y > 0.0) {
        range_end = min(-eye.y / rd.y, range_end);
    }
    let hit = trace_brazier(eye, rd, range_end);
    let point = eye + hit.x * rd;
    var color = studio(rd);
    if (hit.y > 0.0) {
        color = surface_color(point, rd, hit.y, flicker, time);
    } else if (range_end < 1e4) {
        color = torch_floor(point.xz, rd, flicker);
    }
    color = volume_color(eye, rd, hit.x, time, color);
    let glow = 0.25 * scatter(vec3f(0.0, 2.77, 0.0) - eye, rd, hit.x, 1.25)
        + 0.18 * scatter(vec3f(0.22, 4.17, 0.0) - eye, rd, hit.x, 1.72);
    color += vec3f(1.0, 0.28, 0.051) * glow * flicker;
    return clamp(color, vec3f(0.0), vec3f(1.0));
}
