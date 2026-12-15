struct Environment {
    camera: mat4x4f,
    sun: mat4x4f,
    eye: vec4f,
    right: vec4f,
    up: vec4f,
    sight: vec4f,
    flash: vec4f,
    anchors: array<vec4f,8>,
    lights: array<vec4f,8>,
}
@group(0) @binding(0) var<uniform> scene:Environment;
