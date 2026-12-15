// uv.x records the instant the source crossed the strip. Deform only
// the spent trail, lifting it as the temperature falls.
fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    let dt = clamp(t - uv.x, 0.0, fx.y);
    let v = uv.y - 0.5;
    let phase = 32.0 * uv.x + 8.2 * t + fx.x;
    let eddy = sin(phase) + 0.51 * cos(1.73 * phase + v);
    let wind = vec3f(-0.34 * dt, 0.56 * dt + 0.18 * eddy, 0.19 * cos(phase + v));
    return local + wind * dt * fx.z;
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let dt = t - uv.x;
    let life = saturate(dt / fx.y);
    let field = vec2f(uv.x * 1.73 + t * 0.71, uv.y * 0.29 - t * 0.21) + vec2f(fx.x);
    let curl = tile(field).rg - vec2f(0.5);
    let mask = tile(field * vec2f(1.14, 1.57) + 0.21 * curl + vec2f(t * 0.37, fx.x));
    let threads = tile(field * vec2f(2.78, 1.32) - 0.13 * curl + vec2f(t * 0.76)).b;
    let offset = fx.z * (curl.x * 0.74 + (threads - 0.5) * 0.17);
    let d = abs(uv.y * 2.0 - 1.0 + offset);
    let border = 1.0 - smoothstep(0.68, 1.0, abs(uv.y * 2.0 - 1.0));
    let gaps = (mask.a - 0.5) * 1.64 + (threads - 0.5) * 1.17;
    let fuel = 0.93 - d + gaps * fx.z - 0.58 * life;
    let head = smoothstep(0.0, 0.057 * fx.z, dt);
    let taper = smoothstep(0.0, 0.13, uv.x) * (1.0 - smoothstep(fx.w - 0.07, fx.w, uv.x));
    let edge = smoothstep(-0.04, 0.36, fuel) * border;
    let glow = smoothstep(0.02, 0.94, fuel) * (1.0 - life);
    let color = vec3f(0.73 + 0.27 * glow, 0.048 + 0.96 * glow, 0.019 + glow * glow);
    let alpha = head * taper * edge * (1.0 - smoothstep(0.14, 1.0, life));
    return vec4f(c.rgb * color, c.a * alpha);
}
