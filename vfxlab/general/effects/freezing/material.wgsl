// Freeze along the moving bones first. A straight distance from the palm
// would let the wave jump to the chest when the hand crosses the torso.
fn freezing_bone(p: vec3f, a: vec3f, b: vec3f, start: f32, finish: f32) -> vec2f {
    let axis = b - a;
    let u = clamp(dot(p - a, axis) / max(dot(axis, axis), 0.00001), 0.0, 1.0);
    return vec2f(distance(p, a + u * axis), mix(start, finish, u));
}

fn freezing_arrival(p: vec3f) -> f32 {
    let wrist = joint(8);
    let tip = joint(10) + 0.78 * (joint(10) - wrist);
    let elbow = joint(12);
    let shoulder = joint(14);
    let hand = freezing_bone(p, tip, wrist, 0.035, 0.115);
    let lower = freezing_bone(p, wrist, elbow, 0.115, 0.267);
    let upper = freezing_bone(p, elbow, shoulder, 0.267, 0.42);
    let close = select(hand, lower, lower.x < hand.x);
    let arm = select(close, upper, upper.x < close.x);
    let across = 0.42 + 0.406 * distance(p, shoulder);
    let down = 0.59 + 0.323 * distance(p, joint(1));
    let body = min(min(across, down), 0.923);
    return mix(arm.y + 0.21 * arm.x, body, smoothstep(0.074, 0.132, arm.x));
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 { return vec4f(s.lit, 1.0); }

    // The outer rime stays on its rigid part. View parallax shifts the
    // second layer of fractures slightly beneath the polished surface.
    let uvw = s.local * 2.52 + s.paint.w * vec3f(0.22, 0.43, 0.17);
    let frost = tri(uvw, s.n);
    let buried = tri(uvw * 0.56 + vec3f(0.64, 0.27, 0.72) + 0.016 * s.v, s.n);
    let fern = smoothstep(0.045, 0.94, frost.r);
    let plate = frost.ba - vec2f(0.5);
    let advance = 0.068 * fern + 0.029 * frost.g + 0.059 * plate.x + 0.032 * plate.y;
    let depth = s.k - freezing_arrival(s.p) + advance;
    let onset = smoothstep(0.0, 0.095, s.k);
    let coverage = smoothstep(-0.026, 0.032, depth) * onset;
    let front = smoothstep(-0.073, 0.0, depth) * (1.0 - smoothstep(0.0, 0.086, depth))
        * onset * (1.0 - smoothstep(0.924, 1.0, s.k));

    // Keep the original light and contact shadows visible through blue ice.
    let luma = vec3f(0.23, 0.65, 0.12);
    let light = clamp(dot(s.lit, luma) / (dot(s.paint.rgb, luma) + 0.043), 0.0, 1.32);
    let n = normalize(s.n + 0.41 * vec3f(plate.x, plate.y, 0.62 * plate.y - 0.57 * plate.x));
    let key = normalize(vec3f(-0.49, 0.79, 0.37));
    let sky = clamp(dot(n, key) * 0.51 + 0.48, 0.0, 1.0);
    let rim = pow(1.0 - clamp(abs(dot(n, s.v)), 0.0, 1.0), 2.4);
    let milk = clamp(0.22 * buried.b + 0.28 * frost.a + 0.46 * sky + 0.2 * light, 0.0, 1.0);
    var ice = mix(vec3f(0.003, 0.034, 0.152), vec3f(0.118, 0.57, 0.97), milk * milk);
    ice *= 0.67 + light * 0.39;
    ice += s.lit * vec3f(0.092, 0.19, 0.25);
    ice += vec3f(0.04, 0.29, 0.43) * (0.59 * buried.r + 0.84 * buried.g);
    ice *= vec3f(0.66,0.71,0.81);
    ice += vec3f(0.33, 0.85, 1.12) * (0.42 * frost.g + 0.73 * fern) * (0.36 + 0.81 * sky);

    // A hard glint, the broader sky reflection, and a pale grazing edge.
    let refl = reflect(-s.v, n);
    let glint = pow(clamp(dot(refl, key), 0.0, 1.0), 58.0);
    let streak = 1.0 - smoothstep(0.0, 0.16, abs(refl.y - 0.44 - 0.13 * refl.z));
    ice += vec3f(0.72, 0.94, 1.0) * (1.76 * glint + 0.28 * streak) * (1.0 - fern * 0.55);
    ice += vec3f(0.29, 0.89, 1.38) * rim * (0.55 + 0.64 * buried.a);

    let leading = vec3f(0.31, 1.06, 1.72) * front * (0.37 + fern + 0.32 * frost.g);
    return vec4f(mix(s.lit, ice, coverage) + leading, 1.0);
}
