// Reconstruct the tangent slope of each water cap, with a bounded
// denominator to keep the steepest edges legible at a distance.
fn wetnessSlope(texel: vec4f) -> vec2f {
    let slope = texel.rg * 2.0 - vec2f(1.0);
    return slope * inverseSqrt(max(0.37, 1.0 - dot(slope, slope)));
}

fn wetnessShine(r: vec3f, direction: vec3f, power: f32) -> f32 {
    return pow(saturate(dot(r, normalize(direction))), power);
}

fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 {
        return vec4f(s.lit, 1.0);
    }
    let n2 = s.n * s.n;
    let w = n2 * n2 / max(0.001, dot(n2, n2));

    // Small beads cling to the rigid parts even as the limbs swing.
    let q = s.local * 2.43 + vec3f(0.54, 0.32, 0.11);
    let x = tile(vec2f(q.z, -q.y));
    let y = tile(q.xz);
    let z = tile(vec2f(q.x, -q.y + 0.57));
    let still = w.x * x + w.y * y + w.z * z;
    let a = wetnessSlope(x) * w.x;
    let b = wetnessSlope(y) * w.y;
    let c = wetnessSlope(z) * w.z;
    let pinned = vec3f(b.x + c.x, -a.y - c.y, a.x + b.y);

    // Larger drops flow along gravity, slowing as the film drains.
    let fall = 0.41 * s.t - 0.037 * s.t * s.t;
    let runX = tile(vec2f(s.p.z * 1.93 + 0.26, -s.p.y * 1.07 - fall));
    let runZ = tile(vec2f(s.p.x * 1.76, -s.p.y * 1.17 - 1.22 * fall + 0.39));
    let vx = wetnessSlope(runX) * w.x;
    let vz = wetnessSlope(runZ) * w.z;
    let stream = vec3f(vz.x, -0.69 * (vx.y + vz.y), vx.x);
    let thickness = w.x * runX.a + w.z * runZ.a + w.y * still.a;
    let bead = saturate(max(still.b, w.x * runX.b + w.z * runZ.b) * 1.27);
    let damp = 0.64 * still.a + 0.36 * thickness;
    let amount = s.k * smoothstep(0.27, 0.76, damp + 0.92 * s.k - 0.39 + bead * 0.31);

    let bend = 0.92 * pinned + 1.12 * stream;
    let n = normalize(s.n + bend - s.n * dot(s.n, bend));
    let r = reflect(-s.v, n);
    let through = refract(-s.v, n, 0.7502);
    let rim = pow(1.0 - saturate(dot(n, s.v)), 4.0);
    let fresnel = 0.036 + 0.78 * rim;
    let tint = vec3f(0.40, 0.81, 1.0);

    // Preserve the grain beneath the film. Oblique travel through a
    // bead absorbs more light, while the lower lip focuses the skylight.
    let wood = 1.0 - step(0.5, s.paint.w);
    let depth = (0.14 + 0.51 * wood + 0.37 * bead) / max(0.52, -dot(through, s.n));
    let transmission = exp(-depth * vec3f(1.43, 1.06, 0.72));
    let lens = smoothstep(0.03, 0.32, -bend.y) * bead * (0.82 + 0.35 * through.y);
    let core = s.lit * transmission + tint * (0.55 * lens + 0.033 * bead);

    // A broad blue sky, a narrow horizon, and two opposing softboxes.
    let horizon = exp(-95.0 * (r.y - 0.21) * (r.y - 0.21));
    let sky = mix(vec3f(0.028, 0.071, 0.14), vec3f(0.41, 0.92, 1.46),
        smoothstep(-0.12, 0.45, r.y));
    let sheen = sky + vec3f(0.63, 1.42, 2.11) * horizon;
    let gloss = 1.25 - 0.53 * damp + 0.41 * bead;
    let key = wetnessShine(r, vec3f(-0.51, 0.82, 0.24), 97.0 * gloss);
    let edge = wetnessShine(r, vec3f(0.26, 0.47, -0.89), 55.0 * gloss);
    let strip = wetnessShine(normalize(vec3f(r.x, r.y * 0.27, r.z) + vec3f(0.0001)),
        vec3f(-0.17, 0.16, 0.96), 116.0);
    let highlights = vec3f(1.64, 2.04, 2.37) * key + tint * (1.49 * edge + 0.86 * strip);
    let reflected = sheen * (fresnel + 0.065 + 0.16 * bead) + highlights;
    return vec4f(mix(s.lit, core * (1.0 - fresnel) + reflected, amount), 1.0);
}
