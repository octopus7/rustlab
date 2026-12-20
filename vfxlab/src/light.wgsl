// World-space primitives for luminous effects. No screen-space sprites or
// camera-specific offsets. Distances, stroke widths and velocities are in metres.
const fxTau = 6.28318530718;
const fxCenter = vec3f(0.0, 0.30, 0.0);

fn fxRotate(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn fxPolar(a: f32) -> vec2f {
    return vec2f(cos(a), sin(a));
}

// Signed sector coordinates + index. The index wraps at the negative X axis.
fn fxFold(q: vec2f, n: f32) -> vec3f {
    let k = round(atan2(q.y, q.x) * n / fxTau);
    return vec3f(fxRotate(-k * fxTau / n) * q, k - floor(k / n) * n);
}

fn fxBox(p: vec3f, radius: vec3f) -> f32 {
    let d = abs(p) - radius;
    return length(max(d, vec3f(0))) + min(max(d.x,max(d.y,d.z)),0.0);
}

fn fxRod(p: vec3f, a: vec3f, b: vec3f) -> f32 {
    let v = b - a;
    return length(p - a - v * clamp(dot(p-a,v) / max(dot(v,v), 1e-9), 0.0, 1.0));
}

fn fxPlane(ro: vec3f, rd: vec3f, normal: vec3f, h: f32) -> f32 {
    let d = dot(normal,rd);
    if abs(d)<1e-5 { return -1.0; }
    return (h-dot(normal,ro))/d;
}

// Surface depths. Endpoints are reversed on a miss.
fn fxBall(ro: vec3f, rd: vec3f, radius: f32) -> vec2f {
    let d = dot(ro,rd);
    let det = d*d - dot(ro,ro) + radius*radius;
    if det<0.0 {return vec2f(1,-1);}
    return -d+vec2f(-1,1)*sqrt(det);
}

// Closest approach, fractional position along the segment and ray depth.
fn fxTrail(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f) -> vec3f {
    let delta = a-ro;
    let v = b-a;
    let side = delta-rd*dot(delta,rd);
    let span = v-rd*dot(v,rd);
    let h = clamp(-dot(side,span)/max(1e-12,dot(span,span)),0.0,1.0);
    return vec3f(length(side+h*span),h,dot(delta+v*h,rd));
}

fn fxRay(delta: vec3f, rd: vec3f) -> f32 {
    return length(delta-rd*dot(delta,rd));
}

fn fxGlow(distance: f32, width: f32) -> f32 {
    let d = abs(distance)/width;
    return exp(-d*d) + 0.36*exp(-d*0.42) + 0.055*exp(-d*0.12);
}

// Four diffraction spikes aligned with the world up vector, with camera roll
// derived from the ray, never from a UV projected onto a display rectangle.
fn fxStar(delta: vec3f, rd: vec3f, w: f32) -> f32 {
    let perpendicular = normalize(vec3f(rd.z,0,-rd.x)+vec3f(1e-7,0,0));
    let d = abs(vec2f(dot(delta,perpendicular),dot(delta,cross(rd,perpendicular))))/w;
    let r = length(d);
    return 1.7*exp(-r*r) + 0.64*exp(-r*0.34)
        + 0.82*exp(-min(d.x,d.y)*3.4 - max(d.x,d.y)*0.126);
}

fn fxBrass(n: vec3f, rd: vec3f, tint: vec3f) -> vec3f {
    let r = reflect(rd,n);
    let fresnel = pow(1.0-clamp(-dot(n,rd),0.0,1.0),3.0);
    let edge = pow(max(0.0,dot(r, normalize(vec3f(-0.8,0.45,0.42)))),24.0);
    let strip = exp(-37.0*(r.x-0.32)*(r.x-0.32))*abs(r.z);
    let sky = 0.12 + 0.5*smoothstep(-0.16,0.55,r.y) + 0.32*exp(-26.0*abs(r.y+0.16));
    return tint*(sky+0.46*fresnel+0.51*strip+0.91*edge) + vec3f(0.49,0.43,0.32)*(edge+strip*strip);
}

// Ground bounce for the common studio. The base is independent of the view
// direction except for the light from the studio's horizon.
fn fxFloor(ro: vec3f, rd: vec3f, light: vec3f, radius: f32) -> vec3f {
    if rd.y>=-0.0001 { return studio(rd); }
    let p = ro.xz - rd.xz*ro.y/rd.y;
    let d = dot(p,p)/(radius*radius);
    return studio(rd) + light*exp(-d)*(0.72+0.38*noise3(vec3f(p*47.0,1)));
}
