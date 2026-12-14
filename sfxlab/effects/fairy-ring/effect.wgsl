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

fn normal(p: vec3f, time: f32) -> vec3f {
    let e = vec2f(0.004, -0.004);
    let n = e.xyy*map(p+e.xyy,time).x + e.yyx*map(p+e.yyx,time).x
          + e.yxy*map(p+e.yxy,time).x + e.xxx*map(p+e.xxx,time).x;
    return n*inverseSqrt(max(1e-14, dot(n,n)));
}

fn trace(eye: vec3f, rd: vec3f, time: f32, lim: vec3f) -> vec2f {
    let span = boxRange(eye, rd, -lim, lim);
    var t = span.x;
    for (var i=0; i<146 && t<span.y; i++) {
        let d = map(eye + rd*t, time);
        if (d.x < 0.0035) { return vec2f(t,d.y); }
        t += 0.88*d.x;
    }
    return vec2f(1e4, 0.0);
}

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

fn cap(p: vec3f, time: f32) -> vec4f {
    let theta = atan2(p.z,p.x);
    let j = floor(theta*1.27323954+0.5);
    let phi = j*0.78539816;
    let slice = rot(p.xz,-phi);
    let seed = 0.5+0.5*cos(phi*3.0+0.76);
    let height = 1.03+0.55*seed+0.113*cos(3.17*time+phi*2.0);
    var q = up(slice-vec2f(2.72+0.114*sin(phi*5.0),0.0),p.y+2.06);
    q.x -= 0.064*q.y*sin(phi*3.0+0.16*sin(time));
    if (length(p.xz)<1.55) {
        let bend = vec2f(0.12,0.099)*sin(2.48*time+p.y*0.81);
        return vec4f(up(p.xz-bend,p.y+2.06)/(2.21+0.12*sin(time*1.76)), 0.0);
    }
    return vec4f(q/height,phi+7.0);
}

fn map(p: vec3f, time: f32) -> vec2f {
    let local = cap(p,time);
    let q = local.xyz;
    let r = length(q.xz);
    let y = q.y-1.0;
    let dome = length(vec2f(r,1.2*y))-0.597;
    let cap_surface = max(0.79*dome,-y);
    let foot = max(r-0.092-0.098*sq(1.0-q.y),abs(q.y-0.52)-0.57);
    let skirt = length(vec2f(r-0.15,(q.y-0.744)*1.38))-0.049;
    let d = min(min(foot,skirt*0.7),cap_surface);
    let k = select(0.77,1.64,local.w==0.0);
    let slice = fxFold(p.xz,8.0);
    let border = max(0.04,slice.x*0.382683-abs(slice.y)*0.92388);
    let inside = length(p.xz)<1.55;
    let limit = min(abs(length(p.xz)-1.55)+0.023,select(border,10.0,inside));
    let scale = min(k*d,limit);
    return vec2f(scale,select(1.0,2.0,cap_surface==d));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    let hit = trace(eye,rd,time,vec3f(4.2,2.31,4.2));
    var stop = hit.x;
    let blue = vec3f(0.21,0.73,1.0);
    let gold = vec3f(1.0,0.74,0.23);
    var rgb = studio(rd);
    if (hit.y>0.0) {
        let p = eye + rd*stop;
        let q = cap(p,time);
        let n = normal(p,time);
        let edge = pow(1.0-abs(dot(n,rd)),2.0);
        let key = 0.48+0.31*dot(n,normalize(vec3f(-0.69,1.0,0.32)));
        let wave = 0.51+0.49*sin(q.w*2.0-time*2.76);
        let bloom = 0.39+0.76*wave;
        let d = abs(q.y-1.0);
        if (hit.y==1.0) {
            let stripes = noise2(vec2f(atan2(q.z,q.x)*4.58,q.y*2.18));
            rgb = vec3f(0.61,0.47,0.43)*(key+0.29*stripes+0.24*edge);
            rgb += gold*exp(-sq(d*3.29))*bloom;
        } else {
            let rad = length(q.xz);
            let dots = noise3(vec3f(q.x,q.y,q.z)*8.83+vec3f(q.w));
            let speck = smoothstep(0.694,0.76,dots);
            let droplet = pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.40,0.66,0.51)))),16.0);
            let wrinkle = sin(atan2(q.z,q.x)*36.0+rad*6.72);
            let rim = exp(-sq(d*20.0));
            let berry = mix(vec3f(0.79,0.064,0.038),vec3f(0.58,0.038,0.31),wave);
            let stain = vec3f(1.0,0.78,0.39);
            rgb = mix(berry,stain,speck)*(key+0.29+0.14*noise3(p*12.32)+0.032*wrinkle);
            rgb += gold*(0.69*rim+0.29*edge+speck*0.28)*bloom;
            rgb += vec3f(1.0,0.79,0.81)*droplet*0.63;
            if (n.y < -0.33) {
                let gill = sin(atan2(q.z,q.x)*32.0+rad*2.97);
                rgb = gold*(0.68+0.13*gill+0.61*wave);
            }
        }
        rgb *= smoothstep(-2.19,-1.75,p.y);
    } else if (rd.y < -0.001) {
        stop = -(eye.y+2.06)/rd.y;
        let p = (eye+rd*stop).xz;
        let r = length(p);
        let moss = noise2(p*19.2)*0.54 + 0.46*fbm(p*2.39);
        let light = exp(-sq((r-2.53)*0.79));
        let roots = fxFold(p,8.0);
        let shadow = smoothstep(0.12,0.47,length(roots.xy-vec2f(2.72+0.114*sin(roots.z*3.92699),0.0)));
        rgb += vec3f(0.083,0.34,0.157)*moss*light*shadow;
        let halo = exp(-sq((r-3.39+0.061*sin(time*2.7+2.0*atan2(p.y,p.x)))/0.044));
        rgb += vec3f(0.31,0.95,0.44)*halo*moss*0.75;
        rgb += gold*0.25*light*(0.5+0.5*sin(atan2(p.y,p.x)*2.0-time*2.76));
    }
    for (var j=0; j<8; j++) {
        let t = f32(j)*0.78539816;
        let c = up(polar(t)*2.72,-0.87);
        let wave = 0.51+0.49*sin((t+7.0)*2.0-time*2.76);
        rgb += gold*(0.09+0.24*wave)*glow(eye,rd,stop,c,0.86);
    }
    for (var j=0; j<81; j++) {
        let seed = f32(j);
        let t = fract(seed*0.66231+time*0.161);
        let rad = 2.2+0.72*sin(seed*11.74)-0.88*t;
        let center = up(polar(0.785398*seed + 1.4*t + 0.23*sin(seed+time*1.75))*rad, -0.94+4.32*t);
        let size = 0.014+0.043*hash21(vec2f(seed,12.7));
        let spark = 0.67*glow(eye,rd,stop,center,size)+0.17*glow(eye,rd,stop,center,size*3.26);
        let twinkle = pow(max(cos(seed*83.0+time*3.0),0.0),8.0);
        let star = fxStar(center-eye,rd,0.044)*twinkle*step(dot(center-eye,rd),stop);
        rgb += mix(gold,blue,t)*(spark*1.72+star)*sin(3.14159*t);
    }
    return rgb;
}
