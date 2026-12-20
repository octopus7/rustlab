// A solid bed of sintered clinker. Both the silhouette and the normals
// come from the same scalar field, independent of the camera.
fn clinker(p: vec3f) -> f32 {
    let lump = fbm3(p * vec3f(22.0, 24.0, 22.0) + vec3f(12.5, 4.1, 8.4));
    let grit = noise3(p * 106.0);
    let mound = 1.0 - smoothstep(0.245, 0.382, length(p.xz) + (grit - 0.5) * 0.024);
    return p.y - mound * (0.039 + 0.112 * (lump - 0.5) + 0.012 * (grit - 0.5));
}

fn hitClinker(ro: vec3f, rd: vec3f, stop: f32) -> f32 {
    let slab = boxRange(ro, rd, vec3f(-0.44, 0.0, -0.44), vec3f(0.44, 0.102, 0.44));
    var t = slab.x;
    var before = t;
    let end = min(slab.y, stop);
    for (var i = 0; i < 116 && t < end; i++) {
        let p = ro + rd * t;
        let d = clinker(p);
        if (d < 0.0) {
            // Refine the first crossing so a single step cannot flatten an edge.
            for (var j = 0; j < 4; j++) {
                let mid = 0.5 * (before + t);
                if (clinker(ro + rd * mid) < 0.0) {
                    t = mid;
                } else {
                    before = mid;
                }
            }
            return t;
        }
        before = t;
        t += max(0.0016, 0.22 * d);
    }
    return stop;
}

fn clinkerNormal(p: vec3f) -> vec3f {
    let e = vec2f(1.0, -1.0) * 0.0015;
    return normalize(e.xyy * clinker(p + e.xyy) + e.yyx * clinker(p + e.yyx)
                   + e.yxy * clinker(p + e.yxy) + e.xxx * clinker(p + e.xxx));
}

// A network of fissures crosses the basalt under the fire.
fn fissure(uv: vec2f) -> f32 {
    let grid = floor(uv);
    var nearest = vec2f(9.0);
    for (var i = -1; i <= 1; i++) {
        for (var j = -1; j <= 1; j++) {
            let tile = grid + vec2f(f32(i), f32(j));
            let offset = vec2f(hash21(tile), hash21(tile + vec2f(19.2, 3.9)));
            let r = uv - tile - vec2f(0.06) - 0.88 * offset;
            let d = dot(r, r);
            nearest = vec2f(min(nearest.x, d), min(nearest.y, max(nearest.x, d)));
        }
    }
    return 1.0 - smoothstep(0.0, 0.145, nearest.y - nearest.x);
}

fn groundLight(p: vec3f, rd: vec3f, time: f32, solid: bool) -> vec3f {
    let r = length(p.xz);
    let glow = exp(-5.9 * r);
    let ripple = noise3(vec3f(p.xz * 6.5, time * 2.3));
    let stone = fbm3(p * 29.0 + vec3f(22.7, 5.1, 39.1));
    let speckle = noise3(p * 236.0);
    let rough = 0.56 * stone + 0.44 * speckle;
    let charcoal = vec3f(0.026, 0.022, 0.029) + vec3f(0.047, 0.043, 0.044) * rough;
    var normal = vec3f(0.0, 1.0, 0.0);
    if (solid) {
        normal = clinkerNormal(p);
    }
    let incoming = normalize(vec3f(0.0, 0.23, 0.0) - p);
    let incidence = max(dot(incoming, normal), 0.0);
    let glint = pow(max(0.0, dot(reflect(rd, normal), incoming)), 7.0);
    let radiance = glow * (0.7 + 0.6 * ripple) * (0.27 + 3.3 * rough * rough) * (0.65 + 2.0 * incidence + glint);
    var color = charcoal + vec3f(1.0, 0.243, 0.038) * radiance;
    if (r < 0.57) {
        let fissures = fissure(p.xz * 22.1 + vec2f(stone, speckle) * vec2f(0.32, 0.068));
        let bed = 1.0 - smoothstep(0.263, 0.47, r + (0.5 - stone) * 0.084);
        let ash = smoothstep(0.35, 0.85, rough + 0.2 * ripple);
        let heat = bed * (0.98 * fissures + 0.65 * ash) * (0.65 + 0.62 * ripple);
        let molten = vec3f(0.93, 0.69, 0.26)
                   * smoothstep(vec3f(0.19, 0.52, 0.82), vec3f(0.86, 1.42, 1.89), vec3f(heat));
        color = color * (1.0 - 0.72 * bed) + molten;
    }
    return mix(color, studio(rd), smoothstep(0.84, 2.5, r));
}

// Search a short ray segment for an ember. The closest approach in
// ellipsoid space gives a continuous streak even between volume samples.
fn spark(p: vec3f, rd: vec3f, time: f32, halfStep: f32) -> f32 {
    let wind = vec2f(0.17 * sin(2.3 * time), 0.13 * cos(1.7 * time));
    let axis = p.xz + wind * p.y;
    let column = floor(axis * 12.5);
    let speed = 0.27 + 0.29 * hash21(column + vec2f(22.3, 38.7));
    let altitude = (p.y - speed * time) * 7.0;
    let id = column + floor(altitude) * vec2f(17.0, 29.0);
    let seed = hash21(id);
    let offset = vec3f(hash21(id + vec2f(6.0, 2.0)), hash21(id - vec2f(4.0, 3.0)),
                       hash21(id + vec2f(5.0, 12.0))) - vec3f(0.5);
    let q = vec3f(axis.x * 12.5, altitude, axis.y * 12.5);
    let d = (fract(q) - vec3f(0.5) - 0.48 * offset) / vec3f(12.5, 7.0, 12.5);
    let stretch = vec3f(1.0, 0.17 + 0.22 * seed, 1.0);
    let dir = vec3f(rd.x + rd.y * wind.x, rd.y, rd.z + rd.y * wind.y) * stretch;
    let delta = d * stretch;
    let t = -dot(delta, dir) / dot(dir, dir);
    if (abs(t) >= halfStep) {
        return 0.0;
    }
    let dist = length(delta + dir * t);
    let strength = 1.0 - smoothstep(0.0002, 0.00235, dist);
    let envelope = smoothstep(0.025, 0.12, p.y) * (1.0 - smoothstep(0.58, 0.92, p.y))
                 * (1.0 - smoothstep(0.24, 0.49, length(p.xz)));
    return envelope * smoothstep(0.48, 0.92, seed) * (strength + 0.22 * exp(-dist * 334.0));
}

fn turbulence(p: vec3f) -> f32 {
    return 0.65 * noise3(p) + 0.35 * noise3(p.yzx * 2.36 + vec3f(17.7, 9.2, 7.2));
}

// RGB is the local source color and alpha is extinction per world unit.
fn plume(p: vec3f, time: f32) -> vec4f {
    // The slower rising eddies roll a second, faster flow into ribbons.
    let radius = length(p.xz);
    let q = p * vec3f(6.1, 4.25, 6.1) - vec3f(0.0, 1.53 * time, 0.0);
    let eddy = vec3f(turbulence(q), noise3(q + vec3f(7.6, 17.0, 31.1)),
                     turbulence(q + vec3f(1.2, 8.6, 13.7))) - vec3f(0.5);
    let lift = smoothstep(0.0, 0.38, p.y);
    let u = p + (0.152 + 0.152 * lift) * eddy * vec3f(1.0, 0.61, 1.0);
    // Compress radial motion to keep adjacent tongues distinct through the depth.
    let shear = (u.xz * 0.63 + p.xz * 0.37) * (0.61 + 0.132 / (0.085 + radius));
    let ribbon = vec3f(shear.x, u.y, shear.y);
    let flow = ribbon * vec3f(15.9, 8.3, 15.9) - vec3f(0.0, 4.2 * time, 0.0);
    let roll = vec3f(noise3(flow + vec3f(23.0, 3.2, 7.2)), noise3(flow),
                     noise3(flow + vec3f(14.1, 21.4, 11.3))) - vec3f(0.5);
    let curl = noise3(ribbon * vec3f(27.0, 12.5, 27.0) - vec3f(0.0, 6.4 * time, 0.0)) - 0.5;
    let v = u + roll * (0.076 + 0.045 * lift) + vec3f(0.037, 0.019, -0.042) * curl;
    let wisp = turbulence(v * vec3f(17.2, 7.5, 17.2) - vec3f(0.0, 5.8 * time, 0.0)) - 0.5;
    let shell = vec3f(p.xz * (0.34 / (0.125 + radius)), p.y);
    let fine = (shell + 0.044 * roll.xzy + 0.143 * eddy.xzy) * vec3f(42.7, 42.7, 20.0);
    let grain = noise3(fine - vec3f(0.0, 0.0, 9.9 * time)) - 0.5;

    // The main column entrains three smaller plumes at the rim.
    let core = 0.32 - length(v.xz) - 0.448 * v.y;
    let lobeA = 0.144 - length(v.xz - vec2f(-0.217, -0.06)) - 0.366 * v.y;
    let lobeB = 0.121 - length(v.xz - vec2f(0.219, 0.088)) - 0.248 * v.y;
    let lobeC = 0.136 - length(v.xz - vec2f(0.072, -0.216)) - 0.335 * v.y;
    let shape = max(max(core, lobeA), max(lobeB, lobeC));
    let fuel = shape + 0.149 * roll.y + 0.19 * wisp + 0.067 * grain + 0.062 * curl;
    let burn = smoothstep(-0.008, 0.051, fuel)
             * (1.0 - smoothstep(0.28, 0.425, radius)) * (1.0 - smoothstep(0.56, 0.76, p.y));
    let tongues = smoothstep(-0.03, 0.18, wisp + 0.49 * roll.y + 0.74 * max(0.0, shape));
    let temp = smoothstep(0.023, 0.212, fuel + 0.087 * wisp - 0.136 * roll.x + 0.068 * grain - 0.06 * (1.0 - burn));
    let light = vec3f(3.64 + 1.9 * temp, 0.184 + 3.6 * temp * temp, 0.027 + 1.28 * temp * temp * temp);
    let flame = burn * (0.2 + 0.8 * tongues) * (13.4 + 22.0 * temp);
    let drifting = smoothstep(0.0, 0.43, 0.58 * eddy.y + 0.64 * roll.x + 0.39 * wisp + 0.11);
    let smoke = 3.75 * drifting * (1.0 - smoothstep(0.185, 0.458, length(u.xz)))
              * smoothstep(0.07, 0.42, p.y) * (1.0 - smoothstep(0.61, 1.05, p.y));
    let haze = mix(vec3f(0.73, 0.116, 0.029), vec3f(0.11, 0.095, 0.12), smoothstep(0.2, 0.76, p.y));
    let soot = smoothstep(0.128, 0.457, roll.z - 0.53 * roll.y - 0.86 * grain - 0.53 * curl)
             * smoothstep(-0.097, 0.056, shape) * (1.0 - smoothstep(0.36, 0.73, p.y));
    let dust = 22.4 * soot;
    let sigma = flame + smoke + dust;
    let veil = 1.0 - smoothstep(0.378, 0.45, radius);
    return vec4f((light * flame + haze * smoke + vec3f(0.33, 0.024, 0.008) * dust) / max(sigma, 0.0001), sigma * veil);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let floorT = min(1000.0, ro.y / max(-rd.y, 0.00001));
    let surfaceT = hitClinker(ro, rd, floorT);
    var bg = studio(rd);
    if (surfaceT < 1000.0) {
        bg = groundLight(ro + rd * surfaceT, rd, time, surfaceT < floorT);
    }
    let span = boxRange(ro, rd, vec3f(-0.5, 0.0, -0.5), vec3f(0.5, 1.05, 0.5));
    let travel = min(span.y, surfaceT) - span.x;
    if (travel <= 0.0) {
        return clamp(bg, vec3f(0.0), vec3f(1.0));
    }
    // Each group spans one ember test and three front-to-back density samples.
    let groups = i32(ceil(travel / 0.0198));
    let stepSize = travel / (3.0 * f32(groups));
    let jitter = 0.51 * (hash21(floor(3072.0 * (rd.xy + rd.z * vec2f(0.42, -0.97)))) - 0.5);
    var transmission = 1.0;
    var light = vec3f(0.0);
    var peak = 0.0;
    for (var i = 0; i < groups; i++) {
        let mid = ro + rd * (span.x + (3.0 * f32(i) + 1.5) * stepSize);
        let fleck = spark(mid, rd, time, 1.5 * stepSize);
        light += transmission * vec3f(4.4, 1.81, 0.25) * fleck;
        if (dot(mid.xz, mid.xz) > 0.214) {
            continue;
        }
        for (var j = -1; j <= 1; j++) {
            let pos = mid + rd * ((f32(j) + jitter) * stepSize);
            let sample = plume(pos, time);
            let absorption = 1.0 - exp(-sample.a * stepSize);
            light += transmission * absorption * sample.rgb;
            // A fourth moment preserves the hottest strands without taking
            // a noisy maximum over the samples.
            let hot = sample.g * sample.g;
            peak += transmission * absorption * hot * hot;
            transmission *= 1.0 - absorption;
        }
        if (transmission < 0.004) {
            break;
        }
    }
    let crisp = smoothstep(0.0, 97.0, peak);
    let fire = light * mix(vec3f(0.85, 0.83, 0.71), vec3f(1.20, 1.29, 1.52), crisp);
    return clamp(vec3f(1.0) - exp(-fire) * (vec3f(1.0) - transmission * bg), vec3f(0.0), vec3f(1.0));
}
