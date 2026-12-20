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

// Fold the ray into one sector for each rotating whorl of sepals and petals.
fn petal(p: vec3f, j: f32, time: f32) -> vec3f {
    let theta = atan2(p.z,p.x) + 0.34*j + 0.095*time;
    let a = (fract(theta*1.4323945 + 0.5)-0.5)*0.6981317;
    let lift = 0.267 + j*0.225 + 0.193*sin(time*2.16-j*0.47);
    let v = rot(vec2f(length(p.xz)*cos(a)-0.18, p.y+1.95-j*0.108), -lift);
    let u = v.x/(3.52-0.58*j);
    let x = sin(a)*length(p.xz);
    let width = min(0.322*max(0.0,v.x+0.18), (3.54-0.64*j)*u*(1.0-u));
    let edge = max(abs(x)-width, -v.x);
    let sheet = v.y - 0.87*u*u + 0.127*sin(u*4.5) - 0.55*x*x;
    return vec3f(x,u,max(0.48*edge,0.55*abs(sheet)-0.024));
}

fn heart(time: f32) -> vec3f {
    return vec3f(0,1.65+0.32*sin(time*2.22),0);
}

fn map(p: vec3f, time: f32) -> vec2f {
    let q = p-heart(time);
    let dew = length(q*vec3f(1.0,0.83,1.0)) - 0.49 + 0.34*q.y + 0.13*max(q.y,0.0);
    var hit = vec2f(dew*0.73,4.0);
    if (p.y < 2.65) {
        for (var i=0; i<3; i++) {
            let leaf = petal(p,f32(i),time);
            if (leaf.z<hit.x) { hit=vec2f(leaf.z,f32(i)+1.0); }
        }
    }
    let root = (length((p-vec3f(0,-1.92,0))*vec3f(1,2.1,1))-0.86)*0.47;
    if (root < hit.x) { hit = vec2f(root,5.0); }
    return hit;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    let hit = trace(eye,rd,time,vec3f(4.0,3.3,4.0));
    let core = heart(time);
    var rgb = studio(rd);
    var depth = hit.x;
    if (hit.y>0.0) {
        let p = eye+rd*hit.x;
        let n = normal(p,time);
        let rim = pow(1.0-abs(dot(n,rd)),2.0);
        let spec = max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.65,0.7,0.2))));
        if (hit.y==5.0) {
            rgb = vec3f(0.09,0.34,0.18)*(0.73+0.27*n.x)+vec3f(0.83,0.61,0.21)*rim;
        } else if (hit.y==4.0) {
            let v = refract(rd,n,0.72);
            let light = smoothstep(-0.6,0.9, 0.56*-n.y + 0.64*noise3(v*6.0+vec3f(time)));
            rgb = vec3f(0.04,0.44,0.54) + vec3f(0.21,0.68,0.62)*light + vec3f(0.8,1.0,0.96)*(rim + pow(spec,32.0));
        } else {
            let j = hit.y-1.0;
            let leaf = petal(p,j,time);
            let vein = pow(abs(cos(leaf.x*21.0+leaf.y*leaf.y*3.0)),6.0);
            let edge = smoothstep(0.61,0.98,leaf.y);
            let inner = vec3f(1.0,0.74,0.47);
            let mid = vec3f(0.97,0.28,0.47);
            let tip = vec3f(0.67,0.034,0.34);
            rgb = mix(mix(inner,mid,smoothstep(0.19,0.8,leaf.y)),tip,edge);
            let lit = 0.6+0.41*dot(n,normalize(core-p)) + 0.10*j;
            rgb *= (lit + 0.105*vein)*vec3f(1.02,1.0,1.0);
            rgb += vec3f(1.0,0.64,0.61)*(0.44*rim+pow(spec,14.0)*0.4+0.17*edge);
        }
    } else if (rd.y < -0.0001) {
        depth = -(eye.y+2.09)/rd.y;
        let q = (eye+rd*depth).xz;
        let r = length(q);
        let w = sin(11.0*r-5.0*time+0.91*noise2(q*5.1));
        let v = exp(-0.078*r*r);
        let shine = exp(-1.54*sq(dot(q,vec2f(rd.z,-rd.x))));
        let ripple = pow(max(0.0,w),9.0);
        rgb += vec3f(0.08,0.78,0.75)*(0.29+0.52*ripple+shine*0.47)*v;
        rgb += vec3f(0.52,0.06,0.28)*v*(0.52+0.45*ripple);
    }
    rgb += vec3f(0.15,0.96,0.77)*(0.24*glow(eye,rd,depth,core,1.03)+0.12*glow(eye,rd,depth,core,2.45));
    rgb += vec3f(1.0,0.69,0.25)*0.72*glow(eye,rd,depth,vec3f(0,-1.12,0),1.22);
    for (var i=0; i<54; i++) {
        let f = f32(i);
        let a = fract(f*0.618034+0.27*time);
        let seed = hash21(vec2f(f,4.73));
        let pos = up(polar(6.283185*seed+2.01*a)*(2.61-1.53*a+0.43*sin(f)),5.1*a-1.92);
        rgb += vec3f(1.0,0.83,0.33)*glint(eye,rd,depth,pos,0.021+0.029*seed)*sin(3.14159*a);
    }
    return rgb;
}
