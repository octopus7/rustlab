// Each channel is two crossed ribbons. U traverses the channel and V records
// when its segment is reached by the descending leader. A second wave front
// runs back toward the cloud after the first connection to the ground.
fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    // A wider sampling footprint on the finer forks avoids isolated hot
    // pixels when the projected diameter of a streamer drops below a pixel.
    let across = (uv.x - 0.5) * fx.z + 0.5;
    let profile = tile(vec2f(across, 4.75 * uv.y - t * 0.53));
    let reached = 1.0 - smoothstep(fx.x - 0.018, fx.x + 0.024, uv.y);
    let tip = 1.0 - smoothstep(0.0, 0.052, abs(fx.x - uv.y));
    let returnWave = 1.0 - smoothstep(0.0, 0.18, abs(fx.y - uv.y));
    let head = tip * 2.3 + returnWave * 1.9;
    let incidence = abs(dot(n, v));
    let core = profile.r * vec3f(0.91, 0.98, 1.05);
    let sheath = profile.g * vec3f(0.072, 0.15, 0.39);
    let haze = profile.b * vec3f(0.008, 0.024, 0.078);
    let emission = core * (0.82 + 0.36 * profile.a) + sheath + haze;
    let energy = (1.0 + head) * (0.18 + 0.82 * incidence);
    let margin = 1.0 - smoothstep(0.36, 0.5, abs(uv.x - 0.5));
    return vec4f(c.rgb * emission * energy, c.a * reached * margin);
}
