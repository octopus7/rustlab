fn coat(s: Skin) -> vec4f {
    // The first seam opens on the near shoulder. Smaller deposits meet it
    // across the breastplate and along the moving arm.
    let sternum = mix(joint(2), (joint(14) + joint(15)) * 0.5, 0.58);
    let mantle = min(distance(s.p, joint(15)) - 0.052,
                     distance(s.p, joint(14)) + 0.026);
    let limb = min(distance(s.p, joint(13)) + 0.076,
                   distance(s.p, joint(9)) + 0.096);
    let along = min(min(mantle, limb), distance(s.p, sternum) - 0.008);
    let reach = s.k * 0.248 - 0.032;
    if (s.k <= 0.0 || along > reach + 0.075) {
        return vec4f(s.lit, 1.0);
    }

    let ore = tri(s.local * 2.14, s.n);
    let depth = reach - along + (ore.b - 0.5) * 0.112;
    let coverage = smoothstep(-0.014, 0.019, depth) * smoothstep(0.0, 0.32, s.k);
    let front = 1.0 - smoothstep(0.0, 0.028, abs(depth));

    // The two packed slopes change discontinuously across cut faces.
    // Reflect a broad lavender light and a moving narrow strip of gold.
    let slope = ore.rg * 2.0 - vec2f(1.0);
    let n = normalize(s.n + vec3f(slope.x, slope.y, -0.37 * slope.x) * 0.53);
    let ray = reflect(-s.v, n);
    let rim = pow(1.0 - saturate(dot(s.v, n)), 3.0);
    let skylight = smoothstep(-0.45, 0.85, ray.y);
    let strip = abs(ray.x + 0.32 * ray.z - 0.68 * sin(4.4 * s.t));
    let flash = 1.0 - smoothstep(0.008, 0.075, strip);
    let body = mix(vec3f(0.034, 0.004, 0.092), vec3f(0.56, 0.063, 1.05),
                   smoothstep(0.15, 0.89, ore.b));
    let polish = vec3f(0.34, 0.19, 0.66) * (rim + 0.31 * skylight);
    let gold = vec3f(1.75, 0.67, 0.22) * ore.a * (0.41 + 1.56 * front + flash);
    let gem = body * (0.55 + skylight) + polish + gold +
              vec3f(1.72, 1.21, 1.62) * flash * (0.21 + skylight);
    let replace = select(0.95, 0.53, s.paint.w > 0.5);
    let edge = vec3f(0.71, 0.25, 0.94) * front * smoothstep(0.0, 0.25, s.k);
    return vec4f(mix(s.lit, gem, coverage * replace) + edge, 1.0);
}
