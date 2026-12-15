// A sloping front travels down through the lee side first. Keep its height
// continuous across joints, with channels and pockets cut by the grain bed.
fn sandFront(k: f32) -> f32 {
    return 2.35 - 2.92 * clamp((k - 0.56) / 0.44, 0.0, 1.0);
}

fn sandFoot(p: vec2f) -> vec2f {
    let a = p - joint(4).xz;
    let b = p - joint(5).xz;
    return select(a, b, dot(b, b) < dot(a, a));
}

fn sandExposure(p: vec3f) -> f32 {
    return p.y + dot(p.xz, vec2f(0.52, 0.31));
}

fn contact(p: vec3f, k: f32) -> f32 {
    let level=mix(-0.73,sandExposure(p),smoothstep(0.084,0.29,p.y));
    return smoothstep(-0.14,0.14,sandFront(k)-level);
}

fn deform(s: Skin) -> vec3f {
    let h = s.p.y;
    let sweep = smoothstep(-0.38, 0.10, sandExposure(s.p) - sandFront(s.k));
    let loose = sweep * smoothstep(0.56, 0.73, s.k) * smoothstep(0.13, 0.37, h);
    let slip = tile(s.p.xy * 1.43 + s.p.z * vec2f(0.81, -0.57)).r;
    let drift = vec3f(0.124, -0.097, 0.063) * loose * (0.34 + slip);

    // Spread the lowest rings of each foot into a sloped deposit. This keeps
    // the sediment on the ground and gives it a silhouette from every angle.
    let base = smoothstep(0.68, 0.94, s.k) * (1.0 - smoothstep(0.088, 0.26, h));
    let slope = 1.0 - smoothstep(0.0, 0.122, h);
    let radial = sandFoot(s.p.xz) + vec2f(0.047, 0.012) * slope;
    let spread = radial * vec2f(1.05, 2.17) * slope * (0.93 + 0.16 * slip);
    return drift + base * vec3f(spread.x, -0.20 * h, spread.y);
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 { return vec4f(s.lit, 1.0); }
    let mineral = tri(s.local * 2.28, s.n);
    let layer = tri(s.p * 1.34, s.n);
    let grain = mineral.g - 0.49;
    let height = sandExposure(s.p);
    let rough = 0.53 * (layer.r - 0.50) + 0.20 * grain + 0.15 * (mineral.r - 0.5);
    let front = sandFront(s.k);
    let level = mix(-0.73, max(0.0, height + rough), smoothstep(0.084, 0.29, s.p.y));
    if level > front { return vec4f(0.0); }

    let encrust = 0.115 + 0.209 * (1.80 - height) - rough * 0.32;
    let sand = smoothstep(encrust - 0.059, encrust + 0.043, s.k) * smoothstep(0.0, 0.14, s.k);
    let deposit = smoothstep(0.68, 0.94, s.k) * (1.0 - smoothstep(0.09, 0.24, s.p.y));
    let radial = sandFoot(s.p.xz);
    let mound = normalize(vec3f(radial.x, 0.28, radial.y));
    let normal = normalize(mix(s.n, mound, deposit));
    let sun = normalize(vec3f(-0.52, 0.79, 0.34));
    let key = max(0.0, 0.21 + 0.79 * dot(normal, sun));
    let rim = pow(1.0 - abs(clamp(dot(normal, s.v), -1.0, 1.0)), 3.0);
    let tone = clamp(0.16 + 0.65 * layer.b + 0.28 * (layer.r - 0.5) + 0.77 * grain, 0.0, 1.0);
    let albedo = mix(vec3f(0.42, 0.158, 0.044), vec3f(1.02, 0.78, 0.405), tone);
    let ambient = vec3f(0.25, 0.245, 0.28) + vec3f(0.078 * normal.y);
    let light = ambient + vec3f(0.94, 0.82, 0.65) * key + vec3f(0.27, 0.23, 0.15) * rim;
    let fleck = smoothstep(0.895, 0.983, mineral.a) * smoothstep(0.44, 0.79, mineral.g);
    let sparkle = 0.64 + 0.36 * sin(7.8 * s.t + 33.0 * mineral.r + 7.0 * dot(normal, s.v));
    let edge = (1.0 - smoothstep(0.0, 0.128, front - level)) * (1.0 - deposit);
    let quartz = vec3f(1.0, 0.82, 0.50) * (fleck * sparkle * (0.44 + key) + edge * (0.14 + mineral.g * 0.46));
    let contact = 0.54 + 0.46 * smoothstep(0.0, 0.062, s.p.y);
    let color = (albedo * light * (1.0 + 0.69 * grain) + quartz) * contact;
    return vec4f(mix(s.lit, color, sand), 1.0);
}
