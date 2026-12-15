fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let light = vec3f(0.27, 0.31, 0.41) + vec3f(0.91, 0.78, 0.62) * max(dot(n, sun), 0.0);
    return vec4f(c.rgb * tile(uv).rgb * light, c.a);
}
