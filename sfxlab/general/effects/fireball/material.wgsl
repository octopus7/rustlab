// The fragments retain a warm, fractured crust as the fire recedes.
fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let mineral = tile(uv);
    let sky = vec3f(0.24, 0.31, 0.44) + vec3f(0.86, 0.74, 0.63) *
              max(0.0, dot(n, normalize(vec3f(-0.64, 0.65, -0.4))));
    let bounce = max(0.0, dot(n, normalize(vec3f(0.0, 1.7, 0.0) - p)));
    let stone = c.rgb * (0.29 + 0.56 * mineral.r + 0.28 * mineral.g);
    let heat = fx.x * (bounce * 0.39 + mineral.a * (0.5 + mineral.b));
    return vec4f(stone * sky + vec3f(2.21, 0.32, 0.022) * heat, c.a);
}
