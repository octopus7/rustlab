fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let center = vec3f(0.08, 0.3, 0.0);
    let relative = ro - center;
    let radius = 0.16 + 0.025 * sin(time * 2.5);
    let b = dot(rd, relative);
    let discriminant = b * b - dot(relative, relative) + radius * radius;
    if (discriminant <= 0.0) { return studio(rd); }
    let normal = normalize(relative + rd * (-b - sqrt(discriminant)));
    let light = max(0.0, dot(normal, normalize(vec3f(1, 2, 1))));
    return vec3f(1.0, 0.36, 0.08) * (0.15 + 0.86 * light);
}
