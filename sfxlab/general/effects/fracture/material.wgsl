// Follow the chest even when the target turns or leans. The first fault is
// offset towards the visible shoulder, on the front of the rib cage.
fn fracture_frame() -> mat3x3f {
    let shoulder = normalize(joint(14) - joint(15));
    let axis = (joint(14) + joint(15)) * 0.5 - joint(2);
    let front = normalize(cross(axis, shoulder));
    return mat3x3f(shoulder, normalize(cross(shoulder, front)), front);
}

fn fracture_delta(p: vec3f, basis: mat3x3f) -> vec3f {
    return transpose(basis) * (p - joint(2)) - vec3f(-0.053, 0.189, 0.133);
}

fn deform(s: Skin) -> vec3f {
    let d = length(fracture_delta(s.p, fracture_frame()));
    let travel = 2.55 * (s.t - 0.395) - d;
    let kick = 1.0 - smoothstep(0.0, 0.19, abs(travel));
    let spall = 1.0 - smoothstep(0.0, 0.23, abs(travel - 1.50));
    let recoil = 1.0 - smoothstep(0.0, 0.18, abs(travel + 0.125));
    return s.n * s.k * (0.017 * kick + 0.010 * spall - 0.009 * recoil);
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 {
        return vec4f(s.lit, 1.0);
    }
    let delta = fracture_delta(s.p, fracture_frame());
    let dist = length(delta);

    // The center of the map has a fan of ten radial faults. Further from the
    // blow, map the fractures in piece space so that they flex with each limb.
    let contact = tile(vec2f(0.5) + delta.xy * 0.99);
    let plates = tri(s.local * 1.23 + vec3f(0.22, 0.73, 0.15), s.n);
    let tex = mix(contact, plates, smoothstep(0.155, 0.238, dist));
    let travel = 2.55 * (s.t - 0.395) - dist + (tex.b - 0.5) * 0.084;
    let spread = smoothstep(-0.051, 0.019, travel);
    let retreat = smoothstep(0.0, 0.27, s.k * 1.33 - dist * 0.30 - tex.b * 0.30);
    let stress = 1.0 - smoothstep(0.02, 0.42, abs(travel - 0.05));
    let aftershock = 1.0 - smoothstep(0.02, 0.56, abs(travel - 1.50));
    let pulse = stress + 0.76 * aftershock;

    let edge = smoothstep(0.18, 0.47, tex.r);
    let fissure = smoothstep(0.60, 0.86, tex.r + pulse * 0.12);
    let bevel = (tex.g - 0.5) * 2.0;
    let key = max(dot(s.n, vec3f(-0.46, 0.74, 0.49)), 0.0);
    let rim = pow(1.0 - clamp(dot(s.n, s.v), 0.0, 1.0), 3.0);
    let albedo = mix(vec3f(0.026, 0.038, 0.054), vec3f(0.18, 0.26, 0.34), tex.b * tex.b);
    let grain = 0.62 + 0.76 * tex.a;
    var shell = albedo * (0.31 + 0.95 * key) * grain + vec3f(0.13, 0.21, 0.29) * rim;
    shell += s.lit * select(0.16, 0.49, s.paint.w > 0.5);
    shell = mix(shell, vec3f(0.009, 0.004, 0.003), 0.93 * edge);
    shell += max(0.0, bevel) * vec3f(0.67, 0.47, 0.27) * grain;
    shell += max(0.0, -bevel) * vec3f(0.036, 0.065, 0.11) * grain;

    // Bright, narrow filaments over a dark recess, with a cooler bevel on
    // the shadowed side. Their heat subsides before the shell comes away.
    let heat = 1.0 - smoothstep(1.65, 3.12, s.t);
    let tip = smoothstep(0.87, 1.0, tex.r);
    let core = mix(vec3f(1.63, 0.345, 0.040), vec3f(3.7, 1.92, 0.45), tip);
    let glow = vec3f(0.44, 0.12, 0.021) * (edge + 0.17) * tex.r;
    shell += (core * fissure + glow) * (0.09 + heat * (0.49 + tex.b * 0.56 + 1.52 * pulse));
    shell += vec3f(1.10, 0.53, 0.14) * pulse * (0.05 + 0.61 * edge);
    return vec4f(mix(s.lit, shell, s.k * spread * retreat), 1.0);
}
