// Light leaking from a pair of fittings onto the neighbouring turned wood.
fn heat_pair(p: vec3f, left: i32, right: i32) -> f32 {
    return min(distance(p, joint(left)), distance(p, joint(right)));
}

fn heat_spill(s: Skin) -> f32 {
    let ankle = heat_pair(s.p - vec3f(0.0, 0.102, 0.0), 4, 5) - 0.075;
    let knee = heat_pair(s.p, 6, 7) - 0.094;
    let wrist = heat_pair(s.p, 8, 9) - 0.084;
    let elbow = heat_pair(s.p, 12, 13) - 0.074;
    let shoulder = heat_pair(s.p, 14, 15) - 0.111;
    let belt = distance(s.p, joint(1) + vec3f(0.0, 0.081, 0.0)) - 0.135;
    let collar = distance(s.p, joint(2) + vec3f(0.0, 0.318, 0.0)) - 0.145;
    let band = distance(s.p, joint(3) + vec3f(0.0, 0.045, 0.0)) - 0.094;
    let limb = min(min(ankle, knee), min(wrist, elbow));
    let torso = min(min(shoulder, belt), min(collar, band));
    return exp(-24.0 * max(0.0, min(limb, torso)));
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 || s.paint.w > 2.5 {
        return vec4f(s.lit, 1.0);
    }

    // The wave starts at the gorget. Thin, distant pieces cool first.
    let dist = distance(s.p, joint(2) + vec3f(0.0, 0.22, 0.0));
    let front = smoothstep(-0.22, 0.26, 1.78 * s.k - dist);
    let power = s.k * (0.31 + 0.69 * front);
    let facing = clamp(dot(s.n, s.v), 0.0, 1.0);
    let rim = (1.0 - facing) * (1.0 - facing);
    let reflected = reflect(-s.v, s.n);

    if s.paint.w < 0.5 || s.paint.w > 1.5 {
        // Lacquer catches a narrow image of the hot trim. Timber gets diffuse bounce.
        let lacquer = s.paint.w > 1.5;
        let spill = select(heat_spill(s), 1.0, lacquer);
        let band = exp(-10.0 * abs(reflected.y + 0.24));
        let gloss = select(0.28, 1.0, lacquer) * (0.92 * rim + 0.55 * band);
        let warmth = vec3f(0.44, 0.042, 0.002) + vec3f(0.64, 0.13, 0.013) * gloss;
        let bounce = spill * power * power * warmth;
        return vec4f(s.lit * (1.0 - 0.18 * power) + bounce, 1.0);
    }

    // Machine marks must stay fixed on each link as the joints turn.
    let uv = 3.4 * s.local.xz + s.local.y * vec2f(3.9, -5.2) + s.paint.rg;
    let forge = tile(uv);
    let wave = sin(8.0 * s.t - dist * 6.6 + 4.4 * forge.r);
    let scale = forge.b * (1.0 - forge.g);
    let polish = 0.67 + 0.33 * forge.a - 0.40 * scale;
    let seam = smoothstep(0.26, 0.86, forge.g);
    let alloy = 0.92 + 0.10 * s.paint.r;
    let temp = min(1.09, power * alloy * (0.71 + 0.43 * forge.r + 0.21 * seam
        - 0.28 * scale + 0.041 * wave));

    // Red persists after the narrow amber and white bands have died away.
    let red = temp * temp;
    let amber = red * red;
    let bright = amber * amber;
    let incandescent = vec3f(1.32, 0.015, 0.001) * red
        + vec3f(2.18, 0.30, 0.010) * amber
        + vec3f(1.08, 0.57, 0.085) * bright;

    // The reflection moves with the viewer even when a link stops moving.
    let horizon = reflected.y - 0.34 + 0.065 * (forge.a - 0.5) + 0.045 * wave;
    let strip = exp(-96.0 * horizon * horizon);
    let bevel = smoothstep(0.028, 0.122, abs(s.local.y) / (length(s.local.xz) + 0.001));
    let white = bright * polish * (1.75 * rim + 0.88 * strip + 0.36 * bevel + 0.74 * seam);
    let edge = vec3f(5.5, 3.7, 1.82) * white;
    let body = s.lit * (1.0 - power * (0.51 + 0.28 * scale));
    return vec4f(body + incandescent + edge, 1.0);
}
