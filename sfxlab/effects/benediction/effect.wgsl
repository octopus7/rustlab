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

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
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

// Ray intersection with each feather in a moving local frame. The long
// axis points from the wing joint to the tip. A narrow ridge forms the quill.
fn plumage(eye: vec3f, rd: vec3f, t: f32, side: f32, layer: f32, i: f32, count: f32, stop: f32) -> vec4f {
    let f = i/(count-1.0);
    let phase = t*1.94-f*0.62;
    let a = 0.14+sin(phase)*0.423;
    let depth = f*0.91 - layer*0.45;
    let root = vec3f(side*(0.41+1.02*sq(1.0-f)-0.17*layer), -1.49+(2.22-0.42*layer)*sq(1.0-f), -depth);
    let bend = 0.17*sin(phase);
    let target2 = vec2f(3.82+0.06*sin(f*3.14)-2.24*f*f,3.27 - 5.29*f + 0.54*sin(phase));
    let tip = vec3f(side*target2.x*cos(a),target2.y,-depth+target2.x*sin(a));
    let end = mix(tip,root,layer*0.218) + vec3f(0,0.04*layer,0);
    let z = normalize(end-root);
    let x = normalize(cross(z,vec3f(-side*sin(a),bend,cos(a))));
    let y = cross(z,x);
    let len = distance(end,root);
    let radii = vec3f(0.237+0.071*(1.0-f)-0.022*layer,0.057,0.51*len);
    let basis = transpose(mat3x3f(x,y,z));
    let o = (basis*(eye-0.5*(end+root)))/radii;
    let d = (basis*rd)/radii;
    let center = -dot(o,d)/dot(d,d);
    let c = o+d*center;
    let discr = 1.0-dot(c,c);
    if (discr <= 0.0) { return vec4f(0.0,0.0,0.0,stop); }
    let hit = center - sqrt(discr/dot(d,d));
    if (hit >= stop || hit <= 0.0) { return vec4f(0.0,0.0,0.0,stop); }
    let q = o+d*hit;
    let v = q.z*0.5+0.5;
    let barb = 0.5+0.5*cos((v*len-0.21*abs(q.x))*53.0);
    let edge = smoothstep(0.73,0.994,dot(q.xz,q.xz));
    let quill = exp(-175.0*q.x*q.x)*(1.0-v);
    let base = mix(vec3f(0.23,0.17,0.31),vec3f(0.96,0.75,0.48),smoothstep(-0.1,0.66,v));
    let pearl = mix(base,vec3f(1.0,0.967,0.85),smoothstep(0.44,1.0,v));
    var rgb = pearl*(0.52 + 0.27*abs(q.y) + 0.076*barb + 0.023*layer);
    rgb += vec3f(0.91,0.46,0.09)*(0.35*edge+0.49*quill);
    return vec4f(rgb,hit);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    var result = vec4f(studio(rd),1e4);
    for (var side = -1; side<=1; side+=2) {
        for (var layer=0; layer<3; layer++) {
            let count = 12-layer*2;
            for (var i=0; i<count; i++) {
                let hit = plumage(eye,rd,time,f32(side),f32(layer),f32(i),f32(count),result.w);
                if(hit.w<result.w) { result=hit; }
            }
        }
    }
    var rgb = result.xyz;
    let height = 1.98+0.24*sin(2.2*time);
    let sun = vec3f(0.0,0.0,0.23);
    let gold = vec3f(1.0,0.59,0.121);
    // A finite cross-section keeps the tilted halos visible even edge-on.
    for (var j=0; j<2; j++) {
        let k = f32(j);
        let n = normalize(vec3f(0.13*sin(time*1.54+k*3.14),1.0,0.23));
        let u = normalize(cross(n,vec3f(0,0,1)));
        let v = cross(n,u);
        let center = vec3f(0,height-0.18*k,0);
        let radius = 1.15-0.31*k;
        var prev = center + radius*u;
        var band = 0.0;
        for (var index=1; index<=36; index++) {
            let q = polar(f32(index)*0.1745329252);
            let pt = center+radius*(q.x*u+q.y*v);
            band = max(band,streak(eye,rd,result.w,prev,pt,0.047-0.011*k));
            prev = pt;
        }
        rgb += gold*band*1.7;
    }
    let shaft = (eye.xz + dot(sun.xz-eye.xz,rd.xz)*rd.xz/max(0.001,dot(rd.xz,rd.xz))) - sun.xz;
    let x = length(shaft);
    let height_at = eye.y+dot(sun.xz-eye.xz,rd.xz)*rd.y/max(0.001,dot(rd.xz,rd.xz));
    let strength = exp(-sq(height_at/3.21))*(0.8+0.21*sin(8.0*x+1.7*time));
    rgb += gold*strength*(0.29*exp(-x*x*1.38)+0.66*exp(-x*x*250.0));
    rgb += gold*(1.17*glint(eye,rd,result.w,sun,0.286)+0.58*glow(eye,rd,result.w,sun,1.56));
    let joint = vec3f(0,-1.49,0.89);
    rgb += gold*(0.76*glint(eye,rd,result.w,joint,0.113)+0.31*glow(eye,rd,result.w,joint,0.77));
    for (var j=0; j<67; j++) {
        let s = f32(j);
        let age = fract(0.183*time + s*0.618034);
        let seed = hash21(vec2f(s,17.6));
        let pos = up(polar(s*2.93+time*0.58)*(0.37+1.96*seed+0.55*age),2.83-6.39*age);
        rgb += gold*glint(eye,rd,result.w,pos,0.021+seed*0.027)*sin(age*3.14159);
    }
    return rgb;
}
