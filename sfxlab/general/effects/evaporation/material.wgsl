fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 || s.paint.w > 2.5 {
        return vec4f(s.lit, 1.0);
    }

    // Height orders the release of steam. The uneven drying line and residual
    // beads stay registered to each piece of wood as the figure moves.
    let water = tri(s.local * 1.48 + vec3f(0.39, 0.71, 0.17), s.n);
    let height = saturate(s.p.y / 1.76);
    let reserve = 0.56 * water.r + 0.44 * (1.0 - height);
    let loss = 1.32 * smoothstep(0.11, 3.32, s.t) - 0.13;
    let depth = reserve - loss;
    let film = smoothstep(-0.044, 0.044, depth);
    let bead = smoothstep(0.13, 0.67, water.g + 4.1 * min(depth, 0.0));
    let meniscus = 4.0 * film * (1.0 - film);

    let axis = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(s.n.y) > 0.94);
    let tangent = normalize(cross(axis, s.n));
    let bitangent = cross(s.n, tangent);
    let slope = (water.ba - vec2f(0.5)) * (0.79 + 0.95 * bead + 0.31 * meniscus);
    let normal = normalize(s.n + slope.x * tangent - slope.y * bitangent);
    let grazing = pow(1.0 - saturate(dot(normal, s.v)), 3.4);
    let ray = reflect(-s.v, normal);
    let sky = smoothstep(-0.19, 0.41, ray.y);
    let glint = pow(saturate(dot(ray, normalize(vec3f(-0.6, 0.78, 0.22)))), 68.0);

    // Darkened grain beneath a thin film, with tiny silver highlights that
    // retreat to the last surviving drops after the wood has dried.
    let porosity = select(0.37, 1.0, s.paint.w < 0.5);
    let grain = s.lit * (vec3f(1.0) - porosity * vec3f(0.54, 0.40, 0.31));
    let sky_reflection = vec3f(0.34, 0.64, 0.87) * (0.045 + 0.43 * grazing) * (0.38 + sky);
    let specular = vec3f(0.95, 1.0, 1.04) * glint * (0.81 + bead);
    let flecks = vec3f(0.46, 0.76, 0.91) * bead * (0.035 + 0.67 * sky * sky);
    let wet = mix(s.lit, grain + sky_reflection + specular + flecks, max(film, bead));
    let sheen = vec3f(0.16, 0.28, 0.31) * meniscus * (0.17 + sky);
    return vec4f(mix(s.lit, wet + sheen, s.k), 1.0);
}
