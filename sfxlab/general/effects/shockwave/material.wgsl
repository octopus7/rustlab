// fx.x selects rock, compression front, or its broad ground shadow.
// fx.y offsets each pulse in the noise field, fx.z controls radial spread
// and fx.w measures the breakup of the pressure sheet.
fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if fx.x < 0.5 { return local; }
    let angle = uv.x * 6.2831853;
    let gust = tile(vec2f(uv.x * 3.0, fx.y + 0.13 * t + 0.08 * uv.y));
    let eddy = tile(vec2f(uv.x, fx.y + 0.077 * t + 0.11 * uv.y));
    let swell = sin(angle * 3.0 - 0.88 * t + fx.y * 6.0) * 0.022
        + sin(angle * 9.0 + 1.23 * t - fx.y * 8.0) * 0.010
        + sin(angle * 17.0 - 1.67 * t) * 0.005;
    let ripples = swell + 0.033 * (gust.r - 0.5) + 0.046 * (eddy.r - 0.5);
    let dilation = 1.0 + ripples * (0.87 + fx.w * 0.62) - uv.y * fx.z;
    let height = local.y * (0.23 + gust.r * 0.81 + eddy.r * 0.61 + gust.b * 0.27);
    return vec3f(local.x * dilation, height, local.z * dilation);
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    if fx.x < 0.5 {
        let grain = tile(uv * 0.93);
        let facing = max(0.0, dot(n, sun));
        let rim = pow(1.0 - clamp(abs(dot(n,v)), 0.0, 1.0), 3.0);
        let sunlit = vec3f(1.38,1.12,0.79) * facing + vec3f(0.20,0.27,0.41);
        let stone = c.rgb * sunlit * (0.38 + grain.a * 0.88 + grain.b * 0.37);
        return vec4f(stone + vec3f(0.56,0.34,0.17) * rim * facing, c.a);
    }
    let cloud = tile(vec2f(5.0 * uv.x, 0.51 * uv.y + fx.y - 0.31 * t));
    let grit = tile(vec2f(20.0 * uv.x, uv.y + fx.y - t * 0.53));
    let mass = tile(vec2f(uv.x, 0.077 * t + fx.y + 0.11 * uv.y));
    let pockets = tile(vec2f(uv.x * 2.0, fx.y * 2.0 - 0.127 * t + uv.y * 0.12));
    let density = mass.r * 0.59 + pockets.r * 0.41 + (cloud.g - 0.5) * 0.20
        + (grit.g - 0.5) * 0.18 + 0.069 * sin(18.84956 * uv.x + 2.0 * t);
    let torn = smoothstep(0.12 + fx.w * 0.36, 0.55 + fx.w * 0.19, density);
    let d = uv.y + (cloud.g - 0.5) * 0.101 + (grit.g - 0.5) * 0.044
        + (mass.g - 0.5) * 0.077;
    let fade = smoothstep(0.0, 0.042, uv.y) * (1.0 - smoothstep(0.51, 1.0, uv.y));
    if fx.x > 1.5 {
        let shadow = smoothstep(0.08, 0.53, d) * fade;
        return vec4f(c.rgb, c.a * shadow * (0.25 + 0.75 * torn));
    }
    // Two close ridges lead a broader torn sheet of condensation. Keep the
    // continuous leading edge legible where the plume breaks into tatters.
    let primary = 1.0 - smoothstep(0.005, 0.018 + 0.069 * mass.r, abs(d - 0.107));
    let echo = 1.0 - smoothstep(0.007, 0.037, abs(d - (0.18 + cloud.r * 0.13)));
    let spray = smoothstep(0.22, 0.93, cloud.r * 0.46 + cloud.g * 0.31 + grit.b * 0.41);
    let veil = (1.0 - smoothstep(0.1, 0.89, d)) * spray;
    let broad = 1.0 - smoothstep(0.0, 0.11, abs(d - 0.115));
    let strength = (0.39 + 0.61 * cloud.g) * (0.51 + 0.49 * grit.g);
    let light = 0.55 + 0.53 * max(dot(normalize(local.xz), sun.xz), 0.0);
    let color = mix(vec3f(0.62,0.51,0.42), c.rgb, 0.21 + 0.79 * broad)
        * (0.51 + 0.57 * strength + 0.74 * primary + 0.37 * echo) * light;
    let alpha = strength * (0.78 * primary + 0.47 * echo + 0.36 * broad) + 0.72 * veil;
    return vec4f(color, c.a * fade * min(alpha, 1.0) * mix(0.03, 1.0, torn));
}
