fn restoreBand(d: f32, width: f32) -> f32 {
    let a = d / width;
    return exp(-a * a);
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 || s.t >= 3.28 {
        return vec4f(s.lit, 1.0);
    }

    // Wrap the fractures around each turned piece so they stay attached in motion.
    let uv = vec2f(atan2(s.local.z, s.local.x + 0.000001) / 6.2831853,
                   s.local.y * 1.82) + s.paint.w * vec2f(2.71, 3.68);
    let texel = tile(uv);
    let timber = s.paint.w < 0.5;
    let split = select(0.0, texel.r, timber);
    let grain = texel.b;
    let wear = texel.a;
    let rim = pow(1.0 - saturate(dot(s.n, s.v)), 2.4);

    // The preview supplies its own dry, chipped wood. Keep the fittings intact.
    let value = dot(s.lit, vec3f(0.32, 0.57, 0.11));
    let ash = vec3f(0.50, 0.62, 0.63) * value * (0.56 + 0.50 * wear + 0.47 * grain);
    let worn = mix(s.lit, ash, 0.75 + wear * 0.24) * (1.0 - 0.94 * split);
    let lip = vec3f(1.0, 0.76, 0.48) * texel.g * (0.021 + value * 0.44);
    let damaged = select(s.lit, worn + lip, timber);

    // A little curvature keeps the front coherent across the joints. The end
    // of the sweep clears the tallest piece even as the target crouches.
    let progress = clamp((s.t - 0.48) / 2.47, 0.0, 1.0);
    let height = mix(-0.22, joint(3).y + 0.60, progress);
    let curl = 0.062 * sin(6.6 * s.p.z + 3.1 * s.p.x - 4.1 * s.t);
    let edge = height - s.p.y + curl + (wear - 0.5) * 0.088 + (grain - 0.5) * 0.024;
    let closed = smoothstep(-0.028, 0.023, edge);
    let settle = 1.0 - smoothstep(2.90, 3.28, s.t);
    var color = mix(damaged, s.lit, closed);

    // Liquid gold runs ahead through open cracks. It cools to amber, then
    // the original illuminated grain shows through without any residual tint.
    let wick = smoothstep(-0.43, -0.048, edge + 0.23 * (wear - 0.5));
    let seal = wick * (1.0 - smoothstep(0.07, 0.54, edge));
    let glint = 0.70 + 0.30 * sin(31.0 * s.t + wear * 24.0 + s.p.y * 13.0);
    color += split * seal * (0.68 + glint) * vec3f(3.5, 1.20, 0.10);
    let crest = restoreBand(edge, 0.015 + 0.009 * grain);
    let thread = restoreBand(edge - 0.064, 0.006);
    let corona = restoreBand(edge, 0.098);
    color += vec3f(4.4, 2.32, 0.57) * (crest + 0.43 * thread);
    color += vec3f(1.13, 0.41, 0.039) * corona * (0.49 + grain + rim);
    color += vec3f(0.19, 0.79, 0.39) * rim * restoreBand(edge - 0.18, 0.22);
    return vec4f(mix(s.lit, color, s.k * settle), 1.0);
}
