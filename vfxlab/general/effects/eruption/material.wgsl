// Negative fx.x selects a pool (-4), reservoir (-3), basalt (-2), or free clot (-1).
// Positive fx.x is a stream radius. Its other parameters are launch velocity
// up and out, and the elapsed time since the leading parcel was released.
fn warp(local: vec3f, uv: vec2f, fx: vec4f, t: f32) -> vec3f {
    if fx.x < -3.5 {
        let a = 6.283185 * uv.x;
        let edge = 0.89 + 0.16*sin(3.0*a+fx.y) + 0.11*cos(5.0*a-3.6*fx.y) + 0.057*sin(7.0*a-4.9*fx.y);
        return local * vec3f(edge, 1.0, edge);
    }
    if fx.x < -2.5 {
        let r = length(local.xz);
        let ripple = sin(19.0 * r - 19.0 * t) + sin(11.0 * local.x - 8.2 * local.z + 15.0 * t);
        return local + vec3f(0.0, 0.031 * ripple + 0.081 * cos(12.0*t) * exp(-2.0*r), 0.0);
    }
    if fx.x < 0.0 {
        return local;
    }
    let age = max(0.0, fx.w + local.y);
    let seed = fx.y * 13.1 + fx.z * 9.3;
    let h = local.y;
    let az = 6.283185 * uv.x;
    let pulse = sin(21.3*h + seed) + 0.64*cos(38.1*h - seed) + 0.39*sin(57.7*h + 2.2*seed);
    // The vent loses pressure during each packet, so the slower trailing
    // fluid feeds the lower column rather than hovering at the old apex.
    let velocity = vec2f(fx.z, fx.y) * (1.0 + vec2f(0.19, 0.34) * (h/1.12));
    let speed = velocity - vec2f(0.0, 9.81*age);
    let side = normalize(vec2f(speed.y, -speed.x));
    let head = 1.0 - smoothstep(0.013, 0.155, -h);
    let breakup = smoothstep(0.68, 1.51, age);
    let uneven = 0.084*sin(3.0*az + 23.0*h - seed) + 0.085*cos(2.0*az - 18.0*h + seed);
    let beads = mix(1.0, smoothstep(-0.67, 0.57, pulse), breakup);
    let neck = max(0.035, 0.71 + 0.215*pulse + uneven + 0.21*head);
    let radius = fx.x * neck * beads * smoothstep(0.0, 0.029, age) * (1.0 - 0.79*smoothstep(0.75, 1.97, age));
    let drift = min(age, 1.04) * (0.16 + 0.47*fx.x);
    let x = velocity.x*age + drift*(sin(8.0*h + seed) + 0.45*cos(21.0*h - seed));
    let y = age * (velocity.y - 4.905*age) + 0.19*drift*pulse;
    let z = drift * (cos(12.0*h - seed) - 0.52*sin(28.0*h + seed));
    return vec3f(vec2f(x, y) + side*local.x*radius, z + local.z*radius);
}

// A red incandescent skin under a fractured crust. Small hot windows go
// through gold into pale yellow while most of the surface stays orange.
fn eruptionLava(heat: f32) -> vec3f {
    let h = clamp(heat, 0.0, 1.48);
    let h2 = h*h;
    return vec3f(2.68*h2*h, 0.34*h2*h2*h, 0.021*h2*h2*h2*h);
}

// Rotation in the emitter's XYZ order, applied to a rounded drop normal.
fn eruptionSpin(n: vec3f, angles: vec3f) -> vec3f {
    let s = sin(angles);
    let c = cos(angles);
    let x = vec3f(n.x, c.x*n.y - s.x*n.z, s.x*n.y + c.x*n.z);
    let y = vec3f(c.y*x.x + s.y*x.z, x.y, c.y*x.z - s.y*x.x);
    return vec3f(c.z*y.x - s.z*y.y, s.z*y.x + c.z*y.y, y.z);
}

fn shade(p: vec3f, local: vec3f, n: vec3f, v: vec3f, uv: vec2f, c: vec4f, fx: vec4f, t: f32) -> vec4f {
    let light = max(0.0, dot(n, normalize(vec3f(-0.64, 0.65, -0.4))));
    let r = length(p.xz);
    if fx.x < -3.5 {
        let q = local.xz*vec2f(0.31, 0.22) + vec2f(fx.y, 0.2*fx.y);
        let raft = tile(q + 0.05*c.x);
        let grain = tile(2.3*q);
        let heat = fx.z - 0.63*sqrt(c.x) + 0.31*raft.r + 0.28*grain.g - 0.39*raft.b
            - 0.13*length(local.xz) - 0.37*smoothstep(0.66, 0.99, length(local.xz));
        let rock = vec3f(0.027, 0.022, 0.026)*(0.22 + 0.74*grain.b + 0.39*light);
        return vec4f(rock + eruptionLava(heat), c.a);
    }
    if fx.x < -2.5 {
        let flow = 0.64*p.xz - 0.13*t*normalize(p.xz + vec2f(0.0001));
        let crust = tile(flow);
        let heat = 0.76 + 0.3*c.x + 0.46*crust.r - 0.53*crust.b - 0.16*crust.a;
        return vec4f(eruptionLava(heat + 0.29*(1.0 - smoothstep(0.06, 1.31, r))), c.a);
    }
    if fx.x < -1.5 {
        let st = (p.xz + vec2f(0.28, 0.71)*p.y) * 0.98 + vec2f(fx.y);
        let crust = tile(st);
        let facing = max(0.0, dot(n, normalize(vec3f(-p.x, 0.89-p.y, -p.z))));
        let rock = (0.24 + 0.77*crust.b + 0.22*crust.g - 0.18*crust.a)*fx.z;
        let ambient = (vec3f(0.011, 0.015, 0.023) + vec3f(0.045, 0.038, 0.033)*light)*rock;
        let warmth = (1.0 - smoothstep(1.03, 2.33, r))*c.x;
        let glow = pow(crust.r, 2.0) * (0.21 + 0.85*crust.g) * warmth;
        let reflected = vec3f(0.66, 0.097, 0.008) * (0.68*facing*facing + 0.068*crust.b) * rock * warmth;
        return vec4f(ambient + reflected + eruptionLava(glow), c.a);
    }
    let jet = fx.x > 0.0;
    let age = select(fx.w, max(0.0, fx.w + local.y), jet);
    let seed = fx.y*2.7 + select(0.0, fx.z*0.65, jet);
    let scale = select(0.38, max(0.33, c.z * 0.93), jet);
    let base = vec2f(uv.x, uv.y*scale) + vec2f(seed, seed*0.27);
    let wave = tile(base + vec2f(0.036*age, 0.23*age));
    let st = vec2f(uv.x + 0.09*wave.g + 0.034*sin(10.0*uv.y + seed), uv.y*scale*0.37 + 0.065*age);
    let hot = tile(st + vec2f(seed, 0.29));
    let glaze = tile(2.0*st + vec2f(-0.039*age, 0.113*age));
    let crust = tile(base * vec2f(1.0, 1.3) + vec2f(0.0, 0.083*age));
    let cooling = smoothstep(0.48, 2.32, age);
    var norm: vec3f;
    if jet {
        // A rounded cross section remains smooth while the ballistic tangent
        // bends over. It picks up a narrow, moving reflection at grazing angles.
        let tangent = vec2f(fx.z, fx.y) * (1.0 + vec2f(0.19, 0.34)*(local.y/1.12)) - vec2f(0.0, 9.81*age);
        let side = normalize(vec2f(tangent.y, -tangent.x));
        let crossSection = 6.283185*uv.x + 0.42*(hot.g-0.5);
        let nx = side.x*cos(crossSection);
        let nz = sin(crossSection);
        norm = vec3f(nx*cos(c.y)-nz*sin(c.y), side.y*cos(crossSection), nx*sin(c.y)+nz*cos(c.y));
    } else {
        norm = eruptionSpin(normalize(local*vec3f(1.0, 0.7, 1.0)), vec3f(c.yz, fx.z));
    }
    let facing = min(1.0, abs(dot(norm,v)));
    let flow = 0.55*(hot.g-0.5) + 0.32*(wave.g-0.5) + 0.21*(glaze.g-0.5);
    let center = 0.21*(1.0 - smoothstep(0.0, 3.9, r+0.12*p.y));
    let oxide = cooling*0.36*(crust.b + 0.17*glaze.b - 0.76*crust.r);
    let h = 0.88*c.x + center + flow + 0.059*wave.r - 0.29*(1.0-facing) - oxide - 0.18*cooling;
    let basalt = vec3f(0.018, 0.017, 0.024) * (0.48 + light) * (0.31 + 0.77*hot.b);
    let wet = pow(max(0.0, 1.0 - abs(facing + 0.22*(glaze.g-0.5) - 0.68)), 17.0);
    let sheen = vec3f(1.14, 0.25, 0.047)*(0.19 + hot.g)*wet*(1.0 - 0.81*cooling);
    return vec4f(eruptionLava(h) + basalt + sheen, c.a);
}
