fn rot(p: vec2f, a: f32) -> vec2f {
    let c = cos(a);
    let s = sin(a);
    return vec2f(c*p.x-s*p.y, s*p.x+c*p.y);
}

fn polar(a: f32) -> vec2f {
    return vec2f(cos(a), sin(a));
}

fn up(xz: vec2f, y: f32) -> vec3f {
    return vec3f(xz.x, y, xz.y);
}

fn sq(x: f32) -> f32 {
    return x*x;
}

fn glow(eye: vec3f, ray: vec3f, stop: f32, pos: vec3f, r: f32) -> f32 {
    let p = pos-eye;
    let t = dot(p,ray);
    let d = p-ray*t;
    return exp(-dot(d,d)/(r*r)) * smoothstep(-1.15,0.45,(stop-t)/r);
}

// Project a glowing, finite 3D filament onto this camera ray.
fn streak(eye: vec3f, rd: vec3f, stop: f32, a: vec3f, b: vec3f, width: f32) -> f32 {
    let origin = a-eye;
    let axis = b-a;
    let v = axis-rd*dot(axis,rd);
    let u = origin-rd*dot(origin,rd);
    let h = clamp(-dot(u,v)/max(dot(v,v), 1e-7), 0.0, 1.0);
    let d = u+v*h;
    let depth = dot(origin+axis*h,rd);
    if (depth < 0.0 || depth > stop || dot(d,d) > 30.0*width*width) { return 0.0; }
    let f = dot(d,d)/(width*width);
    return exp(-f)+0.17*exp(-0.11*f);
}

fn glint(eye: vec3f, rd: vec3f, stop: f32, center: vec3f, r: f32) -> f32 {
    let pos = center-eye;
    let t = dot(pos, rd);
    let off = pos-rd*t;
    let d2 = dot(off, off);
    if (d2 > 64.0*r*r || t > stop || t < 0.0) { return 0.0; }
    let c = vec2f(length(off.xz), abs(off.y))/r;
    return exp(-d2/(r*r)) + 0.20*exp(-0.106*d2/(r*r))
         + 0.57*exp(-1.8*c.x*c.y-0.089*dot(c,c));
}

fn normal(p: vec3f, time: f32) -> vec3f {
    let e = vec2f(0.004, -0.004);
    let n = e.xyy*map(p+e.xyy,time).x + e.yyx*map(p+e.yyx,time).x
          + e.yxy*map(p+e.yxy,time).x + e.xxx*map(p+e.xxx,time).x;
    return n*inverseSqrt(max(1e-14, dot(n,n)));
}

fn trace(eye: vec3f, rd: vec3f, time: f32, lim: vec3f) -> vec2f {
    let span = boxRange(eye, rd, -lim, lim);
    var t = span.x;
    for (var i=0; i<168 && t<span.y; i++) {
        let d = map(eye + rd*t, time);
        if (d.x < 0.005) { return vec2f(t,d.y); }
        t += 0.86*d.x;
    }
    return vec2f(1e4, 0.0);
}

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

fn pulse(time: f32) -> f32 {
    let beat = fract(time*0.92);
    return exp(-sq((beat-0.25)/0.062)) + 0.57*exp(-sq((beat-0.46)/0.11));
}

fn local(p: vec3f, time: f32) -> vec3f {
    let q = up(rot(p.xz,0.53*sin(time*1.89)),p.y-0.18*sin(time*2.04));
    return q/(1.0+0.065*pulse(time));
}

// Bend the latitudes of an ellipsoid to form two polished, seamless lobes.
fn contour(p: vec3f) -> f32 {
    let x = p.x/2.54;
    let bend = 0.915*pow(x*x+0.004,0.315);
    let q = vec3f(x,p.y/2.08+0.34-bend,p.z/1.39);
    return (length(q)-1.0)*2.0;
}

fn map(p: vec3f, time: f32) -> vec2f {
    return vec2f(0.345*contour(local(p,time)),1.0);
}

fn seam(p: vec3f) -> f32 {
    let y = p.y;
    let zig = abs(fract(y*1.19+0.5)-0.5);
    let x = 0.17*sin(y*3.7)+0.74*(zig-0.27)+0.074*(noise2(vec2f(y*14.0,5.0))-0.5);
    let split = abs(p.x-x);
    let fork = abs(y-0.11-0.76*p.x+0.23*abs(fract(p.x*2.32)-0.5));
    return min(split,max(fork,max(-p.x,p.x-0.92)));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    let hit = trace(eye,rd,time,vec3f(3.37,3.14,3.13));
    let coral = vec3f(0.88,0.028,0.14);
    let honey = vec3f(1.0,0.73,0.18);
    var rgb = fxFloor(ro,rd,vec3f(0.19,0.018,0.041),0.225);
    let beat = pulse(time);
    if (hit.y>0.0) {
        let p = eye+rd*hit.x;
        let q = local(p,time);
        let n = normal(p,time);
        let v = reflect(rd,n);
        let rim = pow(1.0-abs(dot(rd,n)),2.0);
        let d = seam(q);
        let seal = sin(1.64*time)*2.66;
        let healing = 1.0-smoothstep(seal-0.46,seal+0.42,q.y);
        let world = normalize(vec3f(-0.49,0.76,0.51));
        let spec = pow(max(dot(v,world),0.0),24.0);
        let strip = exp(-sq(8.7*(v.x-0.61)))*smoothstep(-0.36,0.35,v.z);
        let nebula = fbm3(1.98*q+vec3f(0,-0.81*time,0));
        rgb = mix(vec3f(0.26,0.012,0.084),coral,0.52+0.49*dot(n,world)+0.26*beat);
        rgb += vec3f(0.39,0.022,0.16)*nebula*nebula;
        rgb *= mix(1.0-exp(-sq(d*18.0)),1.0,healing);
        rgb += honey*exp(-sq(d*20.0))*(0.13+1.18*healing+1.4*exp(-sq((seal-q.y)*2.91)));
        rgb += vec3f(1.0,0.65,0.74)*(0.79*rim + 0.90*spec + 0.44*strip);
    }
    rgb += honey*0.27*glow(eye,rd,hit.x+0.39,vec3f(0,-2.64,0),0.53);
    rgb += coral*(0.20+0.19*beat)*glow(eye,rd,hit.x,vec3f(0),2.88);
    for (var i=0; i<2; i++) {
        let side = 2.0*f32(i)-1.0;
        let a = time*1.31+3.14159*f32(i);
        var last = up(polar(a)*3.13,0.86*sin(a*2.0));
        var silk = 0.0;
        for (var j=1; j<=29; j++) {
            let f = f32(j)/29.0;
            let phi = a-f*2.78;
            let pt = up(polar(phi)*3.13,0.86*sin(phi*2.0)-0.29*f);
            silk = max(silk,streak(eye,rd,hit.x,last,pt,0.014+0.037*(1.0-f))*(1.0-f));
            if (j==1) { rgb += honey*glint(eye,rd,hit.x,last,0.12); }
            last = pt;
        }
        rgb += mix(honey,vec3f(1.0,0.32,0.48),0.44+0.42*side)*silk;
    }
    for (var i=0; i<28; i++) {
        let s = f32(i);
        let age = fract(s*0.61803 + time*0.29);
        let center = up(polar(s*2.477+time*0.5)*(2.81+0.63*sin(2.7*s)),age*6.64-3.41);
        let size = 0.065+0.117*hash21(vec2f(s,9));
        let u = up(polar(s+time*0.46),0)*size;
        let v = vec3f(0,size,0);
        let x = streak(eye,rd,hit.x,center-u,center+u,size*0.22);
        let y = streak(eye,rd,hit.x,center-v,center+v,size*0.22);
        rgb += mix(vec3f(1.0,0.29,0.48),honey,age)*max(x,y)*sin(3.14159*age);
    }
    return rgb;
}
