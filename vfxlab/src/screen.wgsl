struct Frame {
    size: vec2f,
    time: f32,
    distance: f32,
    yaw: f32,
    pitch: f32,
}

@group(0) @binding(0) var<uniform> frame: Frame;

@vertex
fn vs_main(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    let corners = array(vec2f(-1, -1), vec2f(3, -1), vec2f(-1, 3));
    return vec4f(corners[i], 0, 1);
}

@fragment
fn fs_main(@builtin(position) pixel: vec4f) -> @location(0) vec4f {
    let p = (pixel.xy - 0.5 * frame.size) * vec2f(1, -1) / min(frame.size.x, frame.size.y);
    let horizontal = vec3f(sin(frame.yaw), 0, cos(frame.yaw));
    let back = horizontal * cos(frame.pitch) + vec3f(0.0, sin(frame.pitch), 0.0);
    let right = vec3f(horizontal.z, 0, -horizontal.x);
    let up = cross(back, right);
    let origin = vec3f(0, 0.30, 0) + frame.distance * back;
    let ray = normalize(p.x * right + p.y * up - 1.75 * back);
    return vec4f(effect(origin, ray, frame.time), 1.0);
}
