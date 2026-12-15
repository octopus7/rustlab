fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 {
        return vec4f(s.lit, 1.0);
    }

    let center = joint(2) + vec3f(-0.065, 0.146, 0.023);
    let delta = s.p - center;
    let grain = tri(s.local * 2.47, s.n);
    // Propagate once across the chest. The last coals cool where they lit.
    let reach = mix(0.035, 0.655, smoothstep(0.06, 1.04, s.t));
    let reachCost = length(delta * vec3f(0.92, 1.06, 0.85));
    let front = reach - reachCost + (grain.r - 0.5) * 0.39;
    let lit = smoothstep(-0.063, 0.054, front);
    let edge = lit * (1.0 - smoothstep(0.026, 0.126, front));

    // Buoyant currents slide past the stationary pockets of hot resin.
    let flow = tri(delta * vec3f(3.2, 1.87, 3.2) - vec3f(0.0, 0.89 * s.t, 0.0), s.n).b;
    let flicker = 0.88 + 0.08 * sin(19.0 * s.t + 9.0 * delta.y)
        + 0.04 * sin(35.0 * s.t - 13.0 * delta.x);
    let breathing = smoothstep(0.31, 0.72, flow + 0.26 * (grain.r - 0.5));
    let flame = flicker * (1.0 - smoothstep(2.40, 3.30, s.t));
    let rim = pow(1.0 - clamp(dot(s.n, s.v), 0.0, 1.0), 2.0);
    let heat = s.k * lit * (0.22 + 0.78 * flame) * (0.31 + 0.69 * breathing);
    let bounce = vec3f(0.68, 0.095, 0.009) * heat * (0.46 + 1.71 * rim);
    if s.paint.w >= 0.5 {
        return vec4f(s.lit + bounce * (0.55 + 0.66 * rim), 1.0);
    }

    let resin = s.k * lit * (grain.g + 0.66 * grain.a) * (0.20 + 0.94 * breathing);
    let timber = s.lit * mix(vec3f(1.0), vec3f(0.94, 0.55, 0.31), s.k * lit);
    let line = vec3f(2.06, 0.34, 0.012) * s.k * edge * flame;
    let embers = mix(vec3f(1.33, 0.09, 0.006), vec3f(3.83, 0.94, 0.044), flame) * resin;
    return vec4f(timber + bounce + line + embers, 1.0);
}
