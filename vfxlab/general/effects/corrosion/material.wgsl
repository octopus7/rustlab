fn coat(s: Skin) -> vec4f {
    if (s.paint.w < 0.5 || s.paint.w > 1.5 || s.k <= 0.0) {
        return vec4f(s.lit, 1.0);
    }

    // The local XZ plane spans the faces of the turned metal fittings.
    // Give the cylindrical edges a second, oblique projection.
    let q = s.local * 3.72 + s.paint.rgb * vec3f(0.57, 0.74, 1.34);
    let face = tile(q.xz + vec2f(0.73, -0.64) * q.y);
    let side = tile(vec2f(q.z - 0.45 * q.x, q.y + 0.37 * q.x) * 1.82);
    let oxide = mix(face, side, 0.24);
    let rust = smoothstep(0.84, 1.03, oxide.r + s.k * 0.89);
    let patina = smoothstep(0.44, 0.61, oxide.g + 0.075 * s.paint.r - 0.42 * (1.0 - s.k));
    let depth = max(face.b, side.b * 0.69) * smoothstep(0.29, 0.93, s.k);
    let relief = (oxide.a - 0.5) * 2.0;

    // Dense ferric oxide grades through orange ochre to pale copper salts.
    let grain = smoothstep(0.26, 0.73, oxide.r + relief * 0.27);
    let iron = mix(vec3f(0.17, 0.019, 0.005), vec3f(0.99, 0.255, 0.027), grain);
    let copper = mix(vec3f(0.013, 0.31, 0.21), vec3f(0.21, 1.06, 0.72), grain);
    let pigment = mix(iron, copper, patina);
    let key = saturate(dot(s.n, vec3f(-0.46, 0.76, 0.45)));
    let light = 0.5 + 0.54 * key + 0.12 * s.n.y;
    let grazing = pow(1.0 - saturate(dot(s.n, s.v)), 3.0);
    let crust = pigment * light * (1.0 + 0.85 * relief) + vec3f(0.044, 0.07, 0.074) * grazing;

    // Small torn lips expose a narrow glint around deep, dark cavities.
    let lip = smoothstep(0.11, 0.32, depth) * (1.0 - smoothstep(0.33, 0.53, depth));
    let edge = mix(vec3f(1.0, 0.49, 0.15), vec3f(0.5, 1.0, 0.78), patina);
    let rim = edge * lip * (0.1 + 0.44 * max(relief, 0.0) + 0.16 * grazing);
    let pits = mix(crust + rim, vec3f(0.013, 0.007, 0.006), smoothstep(0.35, 0.83, depth));
    let tarnished = s.lit * (1.0 - 0.43 * s.k);
    return vec4f(mix(tarnished, pits, rust * smoothstep(0.0, 0.22, s.k)), 1.0);
}
