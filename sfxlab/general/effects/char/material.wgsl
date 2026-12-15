// Each turned piece carries its own grain as the joints rotate. Blend into
// end grain near the axis so tiny pins and rounded caps don't pinch.
fn char_grain(p: vec3f, cut: f32) -> vec4f {
    let offset = vec2f(0.138, 0.723) + cut * vec2f(1.7, 3.1);
    let angle = atan2(p.z, p.x + 0.000001) * 0.15915494;
    let side = tile(vec2f(angle, 1.93 * p.y) + offset);
    let cap = tile(2.73 * p.xz + offset);
    return mix(cap, side, smoothstep(0.012, 0.043, length(p.xz)));
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 { return vec4f(s.lit, 1.0); }
    let grain = char_grain(s.local, s.paint.w);
    let focus = joint(2) + vec3f(-0.109, 0.17, 0.025);
    let range = length((s.p - focus) * vec3f(1.04, 0.84, 1.0));
    let front = 1.49 * s.k - range + 0.32 * (grain.a - 0.5) - 0.048;
    let cover = smoothstep(-0.072, 0.087, front) * smoothstep(0.0, 0.17, s.k);
    let cooling = smoothstep(2.02, 3.26, s.t);
    let fresh = (1.0 - smoothstep(0.02, 0.22, abs(front))) * (1.0 - cooling);

    // Preserve the brass fittings, enamel and gems beneath a trace of soot.
    if s.paint.w >= 0.5 {
        let soot = select(0.59, 0.14, s.paint.w > 2.5);
        let patina = s.lit * (1.0 - soot * (0.83 + 0.25 * grain.g));
        let glint = vec3f(0.11, 0.016, 0.002) * (fresh + (1.0 - cooling) * grain.a);
        return vec4f(mix(s.lit, patina + glint, cover), 1.0);
    }

    let light = clamp(dot(s.lit / max(s.paint.rgb, vec3f(0.079)), vec3f(0.4, 0.45, 0.15)), 0.12, 1.6);
    let rim = 1.0 - clamp(dot(s.n, s.v), 0.0, 1.0);
    let plates = vec3f(0.031, 0.029, 0.031) * (0.13 + 1.32 * grain.g);
    let ash = vec3f(0.168, 0.154, 0.143) * grain.b * grain.b * (0.65 + 0.62 * cooling);
    let coal = (plates + ash) * (0.34 + 0.89 * light)
        + vec3f(0.079, 0.093, 0.129) * rim * rim * grain.g;

    // Heat breathes in patches under the crust. The cracks stay stationary
    // while the glow retreats to a few bright cores, then dies out.
    let phase = 12.0 * grain.a + 5.2 * range + 9.0 * s.local.y;
    let pulse = 0.115 * sin(phase + 5.2 * s.t) + 0.054 * sin(2.4 * phase - 9.1 * s.t);
    let heat = smoothstep(0.25, 0.73, grain.a + pulse + 0.32 * fresh - 0.24 * cooling);
    let core = grain.r * (0.082 + 0.97 * heat) * (1.0 - 0.95 * cooling);
    let ember = vec3f(2.82, 0.135, 0.006) * core * core
        + vec3f(1.26, 0.54, 0.058) * smoothstep(0.68, 1.06, core)
        + vec3f(0.34, 0.016, 0.001) * core;
    let edge = vec3f(0.42, 0.043, 0.002) * fresh * (0.22 + grain.b + grain.r);
    let scorched = mix(s.lit, coal, smoothstep(-0.10, 0.12, front));
    return vec4f(mix(s.lit, scorched + ember + edge, cover), 1.0);
}
