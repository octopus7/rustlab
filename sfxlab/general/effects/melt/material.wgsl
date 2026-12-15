// Brass flows down from the lower lip of each ring. Use piece coordinates to pin
// the lobes during a swing, and world gravity to keep the ends pointing down.
fn meltMetal(s: Skin) -> bool {
    return s.paint.w > 0.5 && s.paint.w < 1.5;
}

fn meltLip(s: Skin) -> vec2f {
    let q = s.local.xz;
    let r = length(q);
    let angle = atan2(q.y, q.x + 0.000001);
    let tide = s.t * 5.4 + 1.8 * sin(2.0 * angle + 15.0 * r);
    let lobe = 0.5 + 0.5 * cos(5.0 * angle + 1.1 * sin(3.0 * angle) + 33.0 * r);
    let stream = smoothstep(0.38, 1.0, lobe) * (0.72 + 0.28 * sin(tide));
    // Large collar, belt and brow rings run up the torso. The smaller bands
    // run down each limb. Leave their opposite edges attached to the wood.
    let skirt = s.local.y * (1.0 - 2.0 * smoothstep(0.075, 0.093, r));
    let lower = smoothstep(-0.0027, 0.0027, skirt);
    return vec2f(stream, lower);
}

fn deform(s: Skin) -> vec3f {
    if !meltMetal(s) || s.k <= 0.0 { return vec3f(0.0); }
    let lip = meltLip(s);
    let size = smoothstep(0.011, 0.074, length(s.local.xz));
    let soft = smoothstep(0.12, 0.98, s.k);
    let fall = soft * (0.017 + 0.136 * lip.x) * size * (0.11 + 0.89 * lip.y);
    let axis = mix(joint(1).xz, joint(3).xz, smoothstep(0.95, 1.67, s.p.y));
    let radial = s.p.xz - axis;
    let bulge = (0.007 * soft * size + 0.21 * fall) * radial / max(0.05, length(radial));
    return vec3f(bulge.x, -fall, bulge.y);
}

fn coat(s: Skin) -> vec4f {
    if !meltMetal(s) || s.k <= 0.0 { return vec4f(s.lit, 1.0); }
    let lip = meltLip(s);
    // Scroll vertically through the deformed geometry without sliding the
    // channels around the ring. Both projections meet on smooth normals.
    let y = 3.35 * s.p.y + s.t * (0.41 + 0.18 * lip.x);
    let a = tile(vec2f(3.6 * s.local.z + 0.74 * s.local.x, y));
    let b = tile(vec2f(3.6 * s.local.x - 0.68 * s.local.z, y + 0.37));
    let flow = mix(a, b, smoothstep(0.27, 0.82, abs(s.n.z)));
    let slag = smoothstep(0.16, 0.89, flow.g);
    let wet = smoothstep(0.10, 0.88, s.k + 0.18 * (flow.r - 0.45));
    let current = 0.5 * flow.r + 0.28 * lip.x + 0.22 * lip.y;
    let heat = clamp(0.19 + 0.77 * current - 0.34 * slag, 0.0, 1.0);

    // Liquid facets pick up two narrow studio reflections above the dark
    // horizon. Cooler oxide islands break up both reflections.
    let delta = flow.ba - vec2f(0.5);
    let n = normalize(s.n + vec3f(delta.x, delta.y, -delta.x) * 0.81);
    let ray = reflect(-s.v, n);
    let edge = pow(1.0 - clamp(abs(dot(n, s.v)), 0.0, 1.0), 2.0);
    let stripe = 1.0 - smoothstep(0.01, 0.125, abs(ray.y - 0.45 - 0.23 * ray.x));
    let glint = 1.0 - smoothstep(0.0, 0.09, abs(ray.y + 0.32));
    let shine = (stripe + 0.44 * glint + 0.55 * edge) * (1.0 - slag * 0.88);
    let hot = vec3f(0.31, 0.022, 0.004) + heat * vec3f(2.27, 0.25, 0.012)
        + pow(heat, 3.0) * vec3f(1.92, 1.41, 0.29);
    let brass = mix(hot, vec3f(0.13, 0.025, 0.009) + 0.33 * s.lit, 0.85 * slag);
    let molten = brass + shine * vec3f(2.04, 1.46, 0.65);
    return vec4f(mix(s.lit, molten, wet), 1.0);
}
