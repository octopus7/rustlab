// Ray distances are in world units. Opaque geometry stops the volume integration.
struct WoodHit {
    t: f32,
    normal: vec3f,
    grain: vec2f,
    rings: f32,
}

// Capped cylinders, with a local axial coordinate and an angle for the bark.
fn splitLog(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f, radius: f32, seed: f32) -> WoodHit {
    let axis = normalize(b - a);
    let h = length(b - a);
    let origin = ro - a;
    let start = dot(origin, axis);
    let along = dot(rd, axis);
    let delta = rd - axis * along;
    let offset = origin - axis * start;
    let m = dot(delta, delta);
    let n = dot(delta, offset);
    let k = dot(offset, offset) - radius * radius;
    let disc = n * n - m * k;
    var hit = WoodHit(100.0, vec3f(0), vec2f(0), -1.0);
    if (disc < 0.0) { return hit; }

    let t = (-n - sqrt(disc)) / max(m, 1e-8);
    let y = start + t * along;
    if (y > 0.0 && y < h && t > 0.0) {
        hit.t = t;
        hit.normal = normalize(offset + delta * t);
        let right = normalize(cross(axis, vec3f(0, 1, 0)));
        let angle = atan2(dot(hit.normal, right), dot(hit.normal, cross(right, axis)));
        hit.grain = vec2f(y / h + seed, angle);
    } else if (abs(along) > 0.00001) {
        let end = select(0.0, h, along < 0.0);
        let cap = (end - start) / along;
        let radial = length(offset + delta * cap) / radius;
        if (cap > 0.0 && radial < 1.0) {
            hit.t = cap;
            hit.normal = -sign(along) * axis;
            hit.rings = radial;
        }
    }
    return hit;
}

fn charredWood(hit: WoodHit, p: vec3f, light: vec3f, flicker: f32) -> vec3f {
    let r = length(p.xz);
    let facing = max(dot(normalize(light - p), hit.normal), 0.0);
    let heat = (1.0 - smoothstep(0.06, 0.264, r)) * flicker;
    let grain = fbm(hit.grain * vec2f(7.0, 6.1));
    let scale = noise3(p * 98.0);
    let splinter = fbm(hit.grain * vec2f(13.4, 12.0) + vec2f(grain, 0.0));
    let rough = 0.39 * grain + 0.36 * scale + 0.25 * splinter;
    let crack = 1.0 - smoothstep(0.0, 0.092, abs(splinter - 0.43) + 0.15 * (0.47 - grain));
    var surface = 0.04 + 0.68 * rough * rough + 0.22 * smoothstep(0.64, 0.91, splinter);
    var sparks = 0.96 * crack + 0.78 * smoothstep(0.54, 0.79, rough);
    if (hit.rings >= 0.0) {
        let rings = sin(hit.rings * 44.0 + scale * 2.6);
        surface = 0.15 + 0.043 * rings + scale * 0.096 + 0.14 * smoothstep(0.87, 1.0, hit.rings);
        sparks = scale * 0.9 + 0.19 * rings;
    }
    let coal = heat * (0.04 + sparks * 1.1 + facing * 0.25);
    let key = 0.37 * smoothstep(0.45, 0.99, hit.normal.y) + 2.7 * facing * flicker;
    return surface * (vec3f(0.24, 0.165, 0.12) + key * vec3f(1.0, 0.39, 0.095))
         + vec3f(1.39, 0.135, 0.008) * coal + vec3f(0.31, 0.31, 0.05) * coal * coal;
}

struct Surface {
    t: f32,
    color: vec3f,
}

fn firePit(ro: vec3f, rd: vec3f, time: f32, flicker: f32) -> Surface {
    var result = Surface(100.0, studio(rd));
    let light = vec3f(0.021 * sin(4.0 * time), 0.18, 0.029 * cos(5.0 * time));
    if (rd.y < -0.0001) {
        result.t = -ro.y / rd.y;
        let floorPos = (ro + result.t * rd).xz;
        let r = length(floorPos);
        if (r < 1.65) {
            let rock = fbm(floorPos * 22.0);
            let ash = noise2(floorPos * 160.0);
            let fuel = noise2(floorPos * 79.0 + vec2f(ash * 1.42));
            let rough = 0.49 * rock + 0.33 * ash + 0.18 * fuel;
            let bounce = flicker * 0.57 * exp(-5.42 * r) * (0.23 + 4.5 * rough * rough);
            let bed = 1.0 - smoothstep(0.139, 0.316, r + 0.085 * (0.5 - rock));
            let coals = bed * (0.43 * smoothstep(0.45, 0.7, rough) + 1.03 * smoothstep(0.46, 0.78, fuel));
            let warm = vec3f(1.0, 0.31, 0.068) * bounce + vec3f(1.5, 0.26, 0.01) * flicker * coals;
            result.color = mix(vec3f(0.05, 0.042, 0.05) * rough + warm, result.color, smoothstep(0.55, 1.61, r));
        }
    }
    let bounds = boxRange(ro, rd, vec3f(-0.4, 0, -0.4), vec3f(0.4, 0.214, 0.4));
    if (bounds.x > bounds.y) { return result; }

    // Irregular ring of low stones with a warm inner face and a contact shadow.
    let floorXZ = (ro + rd * result.t).xz;
    var shadow = 0.0;
    for (var i = 0; i < 15; i++) {
        let a = f32(i) * 0.418879 + 0.12;
        let seed = hash21(vec2f(f32(i), 29.0));
        let center = vec3f(cos(a), 0.0, sin(a)) * (0.307 + 0.045 * seed) + vec3f(0.0, 0.008, 0.0);
        let size = vec3f(0.043 + 0.014 * seed, 0.022 + 0.021 * seed, 0.043 + 0.015 * (1.0 - seed));
        let delta = (floorXZ - 1.038 * center.xz) / size.xz;
        shadow = max(shadow, 1.0 - smoothstep(0.93, 1.65, length(delta)));
        let q = (ro - center) / size;
        let v = rd / size;
        let b = dot(q, v);
        let c = dot(v, v);
        let disc = b * b - c * (dot(q, q) - 1.0);
        if (disc > 0.0) {
            let t = (-b - sqrt(disc)) / c;
            if (t > 0.0 && t < result.t) {
                let pos = ro + t * rd;
                let n = normalize((pos - center) / (size * size));
                let grit = 0.55 * noise3(pos * 111.0) + 0.45 * noise3(pos * 212.0);
                let key = max(0.0, dot(normalize(light - pos), n) + 0.54 * (grit - 0.47));
                result.t = t;
                result.color = (vec3f(0.057, 0.045, 0.047) + flicker * key * vec3f(0.72, 0.26, 0.075))
                    * (0.56 + grit) * smoothstep(-0.024, 0.016, pos.y);
            }
        }
    }
    var wood = WoodHit(result.t, vec3f(0), vec2f(0), -1.0);
    for (var i = 0; i < 7; i++) {
        let angle = f32(i) * 0.8976 + 0.14;
        let seed = hash21(vec2f(f32(i), 5.7));
        let radial = vec3f(cos(angle), 0, sin(angle));
        let radius = 0.029 + 0.012 * seed;
        let a = radial * (0.232 + 0.032 * seed) + vec3f(0.0, 0.85 * radius, 0.0);
        let b = radial * (-0.052 + 0.025 * seed) + vec3f(0.0, 0.123 + 0.043 * sin(angle * 3.0), 0.0)
              + vec3f(-radial.z, 0.0, radial.x) * 0.041;
        let d = length(floorXZ - a.xz);
        shadow = max(shadow, 1.0 - smoothstep(radius, radius + 0.05, d));
        let hit = splitLog(ro, rd, a, b, radius, seed * 38.0);
        if (hit.t < wood.t) { wood = hit; }
    }
    if (wood.t < result.t) {
        result.t = wood.t;
        result.color = charredWood(wood, ro + rd * wood.t, light, flicker);
    }
    if (abs(ro.y + result.t * rd.y) < 0.0001) { result.color *= 1.0 - 0.81 * shadow; }
    return result;
}

// The fire narrows with height. The warped field scrolls upwards at three
// velocities so tongues stretch, detach and cool, even when seen from above.
fn campHeat(p: vec3f, time: f32) -> f32 {
    let ascent = p - vec3f(0.029, 0.39, 0.018) * time;
    let v = ascent * vec3f(6.0, 4.3, 6.0);
    let bend = vec2f(fbm3(v), fbm3(v + vec3f(17.0, 9.0, 2.0))) - vec2f(0.5);
    let q = p.xz + bend * (0.12 + 0.56 * p.y) + vec2f(0.048, 0.016) * p.y;
    let w = vec3f(q.x * 16.0, (p.y - time * 0.48) * 7.0, q.y * 16.0);
    let crease = fbm3(w) - 0.5;
    let folds = fbm3(w * vec3f(1.54, 1.22, 1.54) + vec3f(2.9 * crease, time * 0.69, 2.6 * bend.x)) - 0.5;
    let twist = q + vec2f(crease, folds) * 0.132;
    let fine = noise3(w * 2.7 + vec3f(3.1 * crease, time, 2.7 * folds)) - 0.5;
    let height = p.y - 0.064;
    let core = 0.50 - height - 2.54 * length(twist);
    let outer = 0.206 - height - 2.81 * abs(length(q) - 0.107);
    return max(core, outer) + 0.43 * crease + 0.28 * folds + 0.09 * fine - 0.55 * abs(bend.y) * p.y;
}

fn cinders(ro: vec3f, rd: vec3f, limit: f32, time: f32) -> vec3f {
    var light = vec3f(0);
    for (var i = 0; i < 54; i++) {
        let seed = hash21(vec2f(f32(i), 6.4));
        let angle = f32(i) * 2.399963;
        let age = fract(seed + time * (0.41 + 0.45 * hash21(vec2f(angle, 0.3))));
        let height = age * 0.68 + 0.095;
        let radius = 0.045 + 0.17 * seed;
        let p = radius * vec3f(cos(angle), 0, sin(angle))
              + vec3f(0.038 * sin(14.0 * age + angle) + 0.105 * age, height, 0.06 * sin(8.0 * age + angle));
        let t = dot(p - ro, rd);
        if (t < limit) {
            let v = ro + rd * t - p;
            let d = length(v * vec3f(1.0, 0.43, 1.0));
            let intensity = (1.0 - smoothstep(0.50, 1.0, age)) * smoothstep(0.0, 0.12, age);
            light += intensity * (vec3f(1.52, 0.69, 0.19) * (1.0 - smoothstep(0.0, 0.0029, d))
                    + vec3f(0.57, 0.12, 0.02) * exp(-310.0 * d));
        }
    }
    return light;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let flicker = 0.81 + 0.33 * noise3(vec3f(4.6, time * 5.4, 0.8));
    let hit = firePit(ro, rd, time, flicker);
    let bound = boxRange(ro, rd, vec3f(-0.409, 0.015, -0.409), vec3f(0.409, 0.78, 0.409));
    let end = min(bound.y, hit.t);
    let center = vec3f(0.0, 0.191, 0.0);
    let nearPoint = ro + rd * min(dot(center - ro, rd), hit.t);
    let glow = exp(-8.9 * length((nearPoint - center) * vec3f(1, 0.83, 1))) * flicker;
    var color = hit.color + vec3f(0.92, 0.22, 0.015) * glow;
    if (bound.x >= end) { return color; }

    let stepSize = (end - bound.x) / 64.0;
    var transmission = 1.0;
    var radiance = vec3f(0.0);
    for (var i = 0; i < 64; i++) {
        let p = ro + rd * (bound.x + stepSize * (f32(i) + 0.5));
        let radius = length(p.xz);
        if (radius > 0.325) { continue; }
        let fade = 1.0 - smoothstep(0.226, 0.317, radius);
        let d = campHeat(p, time);
        let body = smoothstep(-0.019, 0.073, d) * smoothstep(0.051, 0.121, p.y) * fade;
        let alpha = 1.0 - exp(-stepSize * 30.0 * body);
        let soot = smoothstep(0.36, 0.5, p.y) * (1.0 - smoothstep(0.56, 0.77, p.y));
        let smoke = smoothstep(-0.49, -0.11, d) * fade * soot * stepSize;
        let fire = vec3f(1.45, 0.082 + 1.12 * smoothstep(-0.009, 0.222, d), 0.01 + 0.77 * smoothstep(0.105, 0.386, d));
        radiance += transmission * (alpha * fire + smoke * vec3f(0.68, 0.49, 0.46));
        transmission *= 1.0 - alpha;
        if (transmission < 0.014) { break; }
    }
    return radiance + color * transmission + cinders(ro, rd, hit.t, time);
}
