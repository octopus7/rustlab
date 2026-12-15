fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 || s.paint.w > 2.5 {
        return vec4f(s.lit, 1.0);
    }

    // Local coordinates keep the leaflets attached as each wooden part pivots.
    // Stagger the pattern between pieces using the mannequin's wood grain key.
    let ivy = tri(s.local * vec3f(1.84, -1.84, 1.84)
        + vec3f(0.28, 0.57, 0.13) + s.paint.w * vec3f(0.72, 0.28, 0.93), s.n);
    let front = 1.99 * s.k - 0.17 - s.p.y + 0.63 * (ivy.a - 0.5);
    let cover = smoothstep(-0.11, 0.12, front) * smoothstep(0.0, 0.18, s.k);
    let fresh = 1.0 - smoothstep(0.02, 0.36, abs(front));
    let wood = 1.0 - step(0.5, s.paint.w);
    let moss = smoothstep(0.39, 0.68, ivy.a) * wood;
    let stem = smoothstep(0.12, 0.72, ivy.r);
    let blade = smoothstep(0.08, 0.46, ivy.g);
    let ink = max(stem, blade) * mix(0.63, 1.0, wood);

    let sun = 0.47 + 0.63 * max(0.0, dot(s.n, vec3f(-0.48, 0.81, 0.33)));
    let rim = pow(1.0 - saturate(dot(s.n, s.v)), 2.6);
    let value = saturate(0.65 * ivy.g + 0.45 * ivy.a);
    let bark = mix(s.lit, vec3f(0.035, 0.126, 0.019) * sun, 0.69 * moss);
    let green = mix(vec3f(0.009, 0.084, 0.041), vec3f(0.175, 0.65, 0.028), value * value);
    let shoot = mix(vec3f(0.044, 0.215, 0.018), green, blade);
    let surface = mix(bark, shoot * sun + vec3f(0.064, 0.25, 0.043) * rim, ink);

    // Young tips and the fine ribs catch a travelling pulse of yellow sap.
    let pulse = 0.5 + 0.5 * sin(s.p.y * 14.0 - s.t * 8.0 + 4.0 * ivy.a);
    let sap = ivy.b * ink * (0.28 + 0.44 * pulse * pulse + 1.45 * fresh);
    let glow = vec3f(0.56, 1.08, 0.082) * (sap + fresh * 0.39 * (moss + ink));
    return vec4f(mix(s.lit, surface + glow, cover), 1.0);
}
