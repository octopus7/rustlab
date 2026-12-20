// The cut plane is shared across joints. The fine chips stay on each moving
// part while the broader undulations cross from one piece to the next.
fn dissolveFront(k:f32)->f32 {
    return 3.25 * (k - 0.31) - 0.17 + 0.41 * smoothstep(0.92, 1.0, k);
}
fn contact(p:vec3f,k:f32)->f32 {
    let d=dot(p, vec3f(0.21, 1.0, 0.16))-dissolveFront(k);
    return smoothstep(-0.18,0.15,d);
}
fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 {
        return vec4f(s.lit, 1.0);
    }
    let sweep = dot(s.p, vec3f(0.21, 1.0, 0.16));
    let front = dissolveFront(s.k);
    if sweep > front + 0.59 {
        return vec4f(s.lit, 1.0);
    }
    if sweep < front - 0.32 || s.k >= 1.0 {
        return vec4f(0.0);
    }

    let swell = tri(s.p * 0.93, s.n);
    let chip = tri(s.local * 1.63 + vec3f(0.31, 0.16, 0.57), s.n);
    let seams = smoothstep(0.17, 0.83, max(chip.g, swell.g * 0.77));
    let relief = dot(vec3f(swell.r, chip.b, chip.a) - vec3f(0.5), vec3f(0.33, 0.14, 0.064));
    let depth = sweep - front + relief - 0.039 * seams;
    if depth < 0.0 {
        return vec4f(0.0);
    }

    // Violet light seeps through the seams in front of the white-gold lip.
    // Stagger the pulse by chip ID so illumination travels through the cracks.
    let wake = 1.0 - smoothstep(0.075, 0.29, depth);
    let coal = 1.0 - smoothstep(0.01, 0.154, depth);
    let lip = 1.0 - smoothstep(0.004, 0.027, depth);
    let pulse = 0.86 + 0.14 * sin(17.0 * s.t + 12.0 * chip.b - 32.0 * depth);
    let fresnel = 1.0 - clamp(abs(dot(s.n, s.v)), 0.0, 1.0);
    let glow = pulse * (0.73 + 0.54 * chip.a + 0.27 * fresnel * fresnel);
    let veil = vec3f(0.032, 0.006, 0.065) * (0.25 + chip.b);
    let undercoat = mix(s.lit, veil, wake * 0.88);
    let veins = vec3f(0.62, 0.045, 1.63) * wake * seams;
    let halo = vec3f(0.48, 0.021, 0.82) * coal + vec3f(2.86, 0.22, 0.047) * coal * coal * coal;
    let core = vec3f(4.6, 3.25, 1.32) * lip;
    let strength = smoothstep(0.12, 0.33, s.k);
    return vec4f(mix(s.lit, undercoat + glow * (veins + halo + core), strength), 1.0);
}
