// fx.xyz is the centre of mass. Positive w heats the stone, negative w
// selects the detached shock. Keep mineral features in rotating local space.
fn shade(p: vec3f, local: vec3f, n: vec3f, v: vec3f, uv: vec2f,
         c: vec4f, fx: vec4f, t: f32) -> vec4f {
    let view = saturate(abs(dot(n, v)));
    if fx.w < 0.0 {
        let flow = vec2f(uv.x - t * 0.82, uv.y * 3.0);
        let a = tile(flow);
        let b = tile(vec2f(uv.x * 0.66 - t * 0.93, uv.y * 7.0 + a.b * 0.065));
        let hot = smoothstep(0.18, 0.82, a.b * 0.57 + b.b * 0.43);
        let veil = smoothstep(0.32, 0.62, hot + a.r * 0.21 - uv.x * 0.20);
        let edge = pow(1.0 - view, 4.8);
        let nose = 1.0 - smoothstep(0.14, 0.61, uv.x);
        let bow = (0.18 + 0.33 * hot + 0.53 * nose) * edge;
        let rays = veil * (0.019 + 0.25 * edge) * (0.48 + b.g);
        let temperature = saturate(edge * 0.71 + hot * 0.34 + nose * 0.25);
        let light = mix(vec3f(2.1, 0.16, 0.012), vec3f(6.4, 2.72, 0.67), temperature * temperature);
        let fade = 1.0 - smoothstep(0.38 + 0.16 * hot, 0.99, uv.x);
        return vec4f(c.rgb * light * (bow + rays) * fade, c.a);
    }

    let q = local * 0.79;
    let axis = abs(local);
    let w = pow(axis, vec3f(6.0));
    let weights = w / max(dot(w, vec3f(1.0)), 0.00001);
    let m = tile(q.yz) * weights.x + tile(q.zx) * weights.y + tile(q.xy) * weights.z;
    let dir = normalize(p - fx.xyz);
    let front = dot(dir, vec3f(-0.836, -0.540, 0.096));
    let pressure = smoothstep(-0.42, 0.99, front);
    let facing = saturate(dot(n, vec3f(-0.67, 0.69, -0.34)));
    let glint = pow(saturate(dot(n, normalize(v + vec3f(-0.67, 0.69, -0.34)))), 18.0);
    let ash = (0.21 + 0.94 * m.g) * (0.24 + 1.38 * m.a) * (0.46 + m.b);
    let diffuse = vec3f(0.021, 0.028, 0.040) + vec3f(0.093, 0.102, 0.119) * facing;
    let rim = pow(1.0 - saturate(dot(dir, v)), 3.0);
    let rock = c.rgb * (diffuse * ash + 0.17 * glint);
    let stress = smoothstep(0.31, 0.74, m.b + pressure * 0.25 + 0.027 * sin(t * 17.0 + q.y * 8.0));
    let fissures = smoothstep(0.085, 0.94, m.r) * stress;
    let furnace = smoothstep(0.42, 1.08, pressure + 0.61 * (m.b - 0.45));
    let heat = (0.83 + 0.26 * m.a) * fx.w;
    let seams = vec3f(3.84, 0.42, 0.019) * fissures * (0.36 + 1.67 * pressure);
    let lava = vec3f(1.53, 0.095, 0.004) * furnace * (0.16 + 0.86 * (1.0 - m.g));
    let glow = vec3f(0.98, 0.103, 0.014) * rim * (0.18 + pressure * 1.9);
    let molten = vec3f(2.79, 1.24, 0.18) * furnace * (fissures + rim * rim);
    return vec4f(rock + heat * (seams + lava + glow + molten), c.a);
}
