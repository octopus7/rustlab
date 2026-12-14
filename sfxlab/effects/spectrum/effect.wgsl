fn rot(p: vec2f, a: f32) -> vec2f {
    let c = cos(a);
    let s = sin(a);
    return vec2f(c*p.x-s*p.y, s*p.x+c*p.y);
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
    for (var i=0; i<100 && t<span.y; i++) {
        let d = map(eye + rd*t, time);
        if (d.x < 0.0035) { return vec2f(t,d.y); }
        t += 0.88*d.x;
    }
    return vec2f(1e4, 0.0);
}

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

fn axis(time: f32) -> f32 {
    return 0.39+0.23*sin(1.47*time);
}

fn local(p: vec3f, t: f32) -> vec3f {
    return up(rot(p.xz,axis(t)),p.y-0.28*cos(t*2.13));
}

fn world(p: vec3f, t: f32) -> vec3f {
    return up(rot(p.xz,-axis(t)),p.y+0.28*cos(t*2.13));
}

fn face(q: vec3f) -> f32 {
    return max(abs(q.x)*0.8660254+q.y*0.5,-q.y);
}

fn map(p: vec3f, time: f32) -> vec2f {
    let q = local(p,time);
    let v = face(q)-1.13;
    let z = abs(q.z)-0.94;
    let edge = max(abs(q.x)-1.84,q.y-2.08);
    let chamfer = 0.7071*(v+z+0.14);
    return vec2f(max(edge,max(max(v,z),chamfer))-0.031,1.0);
}

fn hue(i: f32) -> vec3f {
    let angle = vec3f(0,-2.094395,2.094395);
    return vec3f(0.075) + 0.925*pow(vec3f(0.5)+0.5*cos(angle+vec3f(i*0.777)),vec3f(2.0));
}

fn beam(eye: vec3f, rd: vec3f, time: f32, p: vec3f, q: vec3f, stop: f32, width: f32) -> f32 {
    return streak(eye,rd,stop,world(p,time),world(q,time),width);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    let hit = trace(eye,rd,time,vec3f(2.83,2.94,2.94));
    let start = vec3f(-3.87,-1.07,0);
    let entry = vec3f(-1.33,0,0);
    let leave = vec3f(1.05,0.46,0);
    let ice = vec3f(0.53,0.79,1.0);
    var rgb = studio(rd);
    if (hit.y>0.0) {
        let p = eye+rd*hit.x;
        let q = local(p,time);
        let n = normal(p,time);
        let v = reflect(rd,n);
        let refracted = refract(rd,n,0.69);
        let ray = local(p+refracted,time)-q;
        let hull = min(abs(1.13-face(q)),abs(0.94-abs(q.z)));
        let depth = abs(q.z);
        let bevel = smoothstep(0.033,0.089,hull);
        let shine = pow(1.0-abs(dot(rd,n)),3.0);
        let soft = 0.43*pow(max(0.0,dot(v,normalize(vec3f(0.59,0.67,0.59)))),12.0);
        let stripe = exp(-sq((q.x+0.49*q.y+0.42+0.26*sin(time))*7.8));
        let rim = exp(-sq((face(q)-1.024)*29.0));
        let facets = abs(cos(atan2(q.x,q.y)*3.0+0.46))*smoothstep(0.04,0.94,length(q.xy));
        rgb = vec3f(0.051,0.098,0.197)+ice*(0.11*facets+0.24*stripe+soft+0.34*shine);
        rgb += hue(2.6*ray.x+time)*(0.16+0.52*bevel+0.07*depth);
        rgb += ice*(0.75*bevel+0.73*rim);
        rgb += vec3f(0.74,0.89,1.0)*1.00*beam(eye,rd,time,entry,leave,1e4,0.061);
        rgb += ice*0.34*glow(eye,rd,1e4,world(leave,time),0.94);
    } else if (rd.y < -0.001) {
        let base = eye-rd*(eye.y+2.13)/rd.y;
        let p = local(base,time);
        let r = length(p.xz);
        let triangle = face(p.xzy);
        let cut = exp(-sq((triangle-1.34-0.16*sin(time*2.4))*34.0));
        let spectrum = hue(2.12*p.z+time);
        let refracted = exp(-sq((triangle-1.29)/0.24));
        rgb += ice*(0.18*exp(-0.42*r*r)+0.75*cut);
        rgb += spectrum*(0.21*refracted+0.17*exp(-sq((r-1.41)/0.74)));
    }
    let white = vec3f(0.86,0.99,1.0);
    rgb += white*1.24*beam(eye,rd,time,start,entry,hit.x,0.078);
    rgb += white*glint(eye,rd,hit.x+0.25,world(start,time),0.125);
    rgb += ice*glow(eye,rd,hit.x+0.61,world(entry,time),0.57);
    for (var i=0; i<7; i++) {
        let f = f32(i);
        let color = hue(f);
        let end = vec3f(3.87,2.17-0.69*f+0.17*cos(time*1.58+0.46*f),0.43*(f-3.0)+0.23*sin(f+time*1.28));
        let p = leave+vec3f(0,0.043*(3.0-f),0.043*(f-3.0));
        let streaks = beam(eye,rd,time,p,end,hit.x,0.064);
        rgb += color*1.2*streaks;
        rgb += color*0.145*beam(eye,rd,time,p,end,hit.x,0.21);
        let tip = world(end,time);
        rgb += color*(glint(eye,rd,hit.x,tip,0.113)+0.33*glow(eye,rd,hit.x,tip,0.42));
        for (var j=0; j<5; j++) {
            let a = fract(f*0.617+time*0.59+f32(j)*0.20);
            let point = mix(p,end,a) + vec3f(0,0.12*sin(f*32.1+a*5.9),0.16*cos(f+a));
            rgb += color*glint(eye,rd,hit.x,world(point,time),0.041)*sin(a*3.141593);
        }
    }
    return rgb;
}
