fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let stone = tile(uv + vec2f(0.32, 0.71));
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let facing = max(0.0, dot(n, sun) + 0.43 * (stone.g - 0.5));
    let sky = vec3f(0.15, 0.20, 0.30) * (0.81 + 0.42 * n.y);
    let key = vec3f(1.3, 1.04, 0.75) * facing;
    let relief = max(0.12, 1.58 * stone.r + 0.51 * stone.b + 0.88 * (stone.g - 0.5));
    let rim = pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 3.0);
    let ground = 0.44 + 0.56 * smoothstep(0.0, 0.21, p.y);
    let edge = vec3f(0.33, 0.18, 0.08) * rim * (0.19 + facing);
    let heat = vec3f(2.6, 0.67, 0.093) * fx.x * (stone.a * stone.a + rim * 0.21);
    let albedo = c.rgb * relief * (sky + key);
    return vec4f((albedo + edge) * ground + heat, c.a);
}
