// The paired fracture walls share UV.x = 1. Their exposed interiors radiate
// more strongly than the old crust and cool after the parent shears apart.
fn shade(p: vec3f, local: vec3f, n: vec3f, v: vec3f, uv: vec2f,
         c: vec4f, fx: vec4f, t: f32) -> vec4f {
    let axis = abs(local);
    let w = pow(axis, vec3f(4.0));
    let a = w / max(dot(w, vec3f(1.0)), 0.000001);
    let q = local * 0.46 + 0.23;
    let m = tile(q.yz) * a.x + tile(q.zx) * a.y + tile(q.xy) * a.z;
    let dir = normalize(p - fx.xyz);
    let wind = normalize(vec3f(0.86, -0.34 - 0.11 * t, 0.1));
    let hot = smoothstep(-0.28, 0.99, dot(dir, wind) * 0.73 + dot(n, wind) * 0.27);
    let rim = pow(1.0 - saturate(dot(dir, v) * 0.75 + abs(dot(n, v)) * 0.25), 4.0);
    let sun = saturate(dot(n, vec3f(-0.64, 0.65, -0.4)));
    let base = (0.31 + m.g) * (0.43 + m.a) * vec3f(0.064, 0.071, 0.096);
    let albedo = c.rgb * base * (0.45 + 1.25 * sun);
    let pockets = smoothstep(0.36, 0.72, m.b + hot * 0.13 + uv.y * 0.34);
    let magma = smoothstep(0.17, 0.93, m.r) * (0.11 + pockets) * (0.29 + hot);
    let wall = uv.x * pockets * (0.16 + uv.y * 1.5) * (1.27 - m.g);
    let exposed = wall * (0.24 + 0.76 * exp(-1.52 * max(0.0, t - 0.88)));
    let red = vec3f(2.13, 0.126, 0.007) * (magma + exposed + hot * (0.058 + 0.28 * (1.0 - m.g)));
    let core = vec3f(2.6, 0.89, 0.16) * (rim * (0.13 + hot) + 0.81 * magma * exposed);
    return vec4f(albedo + fx.w * (red + core), c.a);
}
