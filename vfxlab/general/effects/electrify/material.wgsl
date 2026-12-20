fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 {
        return vec4f(s.lit, 1.0);
    }

    // Pin the channels to each moving part. Only the charge travels.
    let field = tri(s.local * 1.78 + vec3f(0.185, 0.341, 0.732), s.n);
    let source = joint(2) + vec3f(0.0, 0.18, 0.0);
    let path = distance(s.p, source);
    let phase = 20.5 * s.t - 11.3 * path + 3.2 * field.a;
    let surge = smoothstep(-0.45, 0.95, sin(phase));
    let split = smoothstep(-0.3, 0.83, sin(1.63 * phase - 2.4));
    let charge = s.k * (1.0 - smoothstep(0.16, 0.71, path - 1.14 * s.k));

    // Brass fittings conduct between strikes. Wood retains its warm grain
    // beneath the indigo spill, especially in the gaps between channels.
    let brass = 1.0 - smoothstep(0.2, 0.5, abs(s.paint.w - 1.0));
    let rim = 1.0 - saturate(dot(s.v, s.n));
    let bias = 0.26 + 0.74 * surge;
    let edge = (0.07 + 0.25 * bias) * rim * rim;
    let corona = field.b * (0.17 + 0.61 * bias);
    let line = field.r * (0.29 + 0.71 * surge);
    let forks = field.g * (0.13 + 0.87 * split);
    let base = s.lit * mix(vec3f(1.0), vec3f(0.49, 0.65, 0.93), charge);
    let spill = vec3f(0.17, 0.078, 1.1) * (edge + corona);
    let arc = vec3f(1.08, 2.9, 5.6) * line + vec3f(1.14, 0.54, 3.2) * forks;
    let socket = vec3f(0.12, 0.62, 1.6) * brass * bias * (0.11 + 1.3 * rim);
    return vec4f(base + charge * (spill + arc + socket), 1.0);
}
