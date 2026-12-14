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

// Closest approach with a tapered, round branch. Intersect a narrow
// cone body, and close its free ends with spherical caps.
fn branch(eye: vec3f, rd: vec3f, a: vec3f, b: vec3f, r1: f32, r2: f32) -> vec4f {
    let len = length(b-a);
    let y = (b-a)/max(0.0001,len);
    let k = (r2-r1)/max(0.0001,len);
    let o = eye-a;
    let h = dot(y,o);
    let dh = dot(y,rd);
    let u = o-h*y;
    let v = rd-dh*y;
    let base = r1+k*h;
    let aa = dot(v,v)-k*k*dh*dh;
    let bb = dot(u,v)-k*dh*base;
    let cc = dot(u,u)-base*base;
    let discr = bb*bb-aa*cc;
    var hit = vec4f(0.0,0.0,0.0,1e4);
    if (discr > 0.0 && abs(aa)>1e-6) {
        let t = (-bb-sqrt(discr))/aa;
        let at = h+t*dh;
        if (t>0.0 && at>=0.0 && at<=len) {
            hit = vec4f(normalize(u+v*t-y*k*(r1+k*at)),t);
        }
    }
    let start = sphere(eye,rd,a,r1);
    if (start.x<start.y && start.x<hit.w) {
        hit = vec4f(normalize(eye+rd*start.x-a),start.x);
    }
    let end = sphere(eye,rd,b,r2);
    if (end.x<end.y && end.x<hit.w) {
        hit = vec4f(normalize(eye+rd*end.x-b),end.x);
    }
    return hit;
}

fn sphere(eye: vec3f, ray: vec3f, center: vec3f, radius: f32) -> vec2f {
    let q = center - eye;
    let h = dot(q, ray);
    let delta = radius*radius - l2(q - ray*h);
    let s = sqrt(max(delta, 0.0));
    return vec2f(h-s, h+s);
}

fn l2(v: vec3f) -> f32 {
    return dot(v, v);
}

fn trunk(h: f32) -> vec3f {
    let w = sin(3.14159*h);
    return up(vec2f(0.42*sin(6.29*h),0.22*sin(9.37*h))*w, -2.52+4.96*h);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    var wood = vec4f(0,0,0,1e4);
    for (var i=0; i<11; i++) {
        let h = f32(i)/11.0;
        let hit = branch(eye,rd,trunk(h),trunk(h+1.0/11.0),0.49-0.414*h,0.452-0.414*h);
        if (hit.w<wood.w) { wood=hit; }
    }
    for (var i=0; i<9; i++) {
        let phi = f32(i)*2.3999632;
        let extent = 1.56+0.67*hash21(vec2f(f32(i),3.0));
        let joint = up(0.81*polar(phi),-2.31+0.08*sin(phi));
        let a = branch(eye,rd,trunk(0.12),joint,0.28,0.20);
        let b = branch(eye,rd,joint,up(polar(phi+0.31)*extent,-2.79),0.21,0.033);
        let fork = mix(joint,up(polar(phi+0.31)*extent,-2.79),0.54);
        let c = branch(eye,rd,fork,up(polar(phi-0.09)*(extent+0.12),-2.81),0.089,0.018);
        if (c.w<wood.w) {wood=c;}
        if (a.w<wood.w) {wood=a;}
        if (b.w<wood.w) {wood=b;}
    }
    var canopy = vec4f(0.0,0.0,0.0,1e4);
    for (var j=0; j<15; j++) {
        let f = f32(j);
        let h = f/14.0;
        let start = trunk(0.27+h*0.57);
        let phi = 2.3999632*f+0.42;
        let wave = sin(1.74*time + f*1.38);
        let tip = up(polar(phi)*(2.71*(1.0-pow(h,1.76))+0.14*wave), 0.71+2.083*h+0.22*cos(phi)+0.117*wave);
        let joint = mix(start,tip,0.52) + up(polar(phi+1.29)*0.28,-0.27+0.11*wave);
        let a = branch(eye,rd,start,joint,0.175-0.065*h,0.09);
        let b = branch(eye,rd,joint,tip,0.098,0.047);
        if (a.w<wood.w) { wood=a; }
        if (b.w<wood.w) { wood=b; }

        let size = vec3f(0.98+0.20*cos(f),0.67+0.07*sin(f),0.93);
        let o = (eye-tip)/size;
        let ray = rd/size;
        let t = -dot(o,ray)/dot(ray,ray);
        let radial = dot(o+t*ray,o+t*ray);
        if (radial>1.28 || t-1.3>canopy.w) {continue;}
        let base = o+(t-sqrt(max(0.0,1.0-radial)/dot(ray,ray)))*ray;
        let noise = fbm3(base*3.6+vec3f(f*5.68,0.0,0.0));
        let rad2 = 0.46+0.851*noise+0.106*noise3(base*17.0)-radial;
        if (rad2<=0.0) { continue; }
        let depth = t-sqrt(rad2/dot(ray,ray));
        if (depth>=canopy.w) {continue;}
        let pos = eye+depth*rd;
        let n = normalize((pos-tip)/size/size);
        let fleck = noise3((pos-tip)*21.32);
        let light = 0.64+dot(n,normalize(vec3f(-0.42,0.97,0.28)))*0.39;
        let cycle = smoothstep(0.72,1.0,cos(pos.y*1.71-time*2.34));
        let dark = vec3f(0.015,0.236,0.162);
        let bright = mix(vec3f(0.08,0.87,0.49),vec3f(0.94,0.97,0.22),h);
        var green = mix(dark,bright,smoothstep(0.26,0.82,noise+fleck*0.31));
        green *= (0.74+0.37*fleck)*light;
        green += vec3f(0.94,0.85,0.18)*(0.39*cycle*fleck+0.43*pow(fleck,6.0));
        canopy = vec4f(green,depth);
    }
    // Each leaf drifts from a different point along the outer canopy.
    for (var i=0; i<29; i++) {
        let s = f32(i);
        let age = fract(0.16*time+s*0.52843);
        let a = 2.39996*s + age*1.47;
        let tip = up(polar(a)*(2.65+0.51*sin(age*8.7+s)),1.86-4.65*age);
        let axis = normalize(up(polar(a+1.2+0.9*sin(s+6.0*time)),sin(12.0*age+s)));
        let tangent = normalize(cross(axis,up(polar(a-0.18),1.0)));
        let n = cross(axis,tangent);
        let t = fxPlane(eye-tip,rd,n,0.0);
        if (t<0.0 || t>min(wood.w,canopy.w)) {continue;}
        let v = eye+rd*t-tip;
        let size = 0.16*pow(sin(3.141592*age),0.33);
        let uv = vec2f(dot(v,axis),dot(v,tangent))/max(size,0.001);
        if (uv.x*uv.x+abs(uv.y)*2.3>1.0) {continue;}
        let leaf = mix(vec3f(0.1,0.65,0.3),vec3f(1.0,0.81,0.12),0.5-0.5*cos(s*8.31));
        let hue = leaf*(0.86+0.53*abs(n.y)) + vec3f(0.52,0.45,0.2)*exp(-sq(uv.y/0.069));
        canopy = vec4f(hue,t);
    }
    var stop = min(wood.w,canopy.w);
    var rgb = studio(rd);
    let gold = vec3f(1.0,0.748,0.18);
    if (canopy.w<wood.w) {
        rgb = canopy.rgb;
    } else if (wood.w<1e4) {
        let p = eye+rd*wood.w;
        let n = wood.xyz;
        let noise = fbm3(p*vec3f(7.0,1.6,7.0));
        let bark = vec3f(0.299,0.122,0.043)*noise*(1.54+dot(n,normalize(vec3f(-0.7,0.68,0.55))));
        let veins = exp(-sq((noise-0.47)/0.043));
        let pulse = 0.25+0.83*smoothstep(-0.12,1.0,cos(p.y*1.71-time*2.34));
        rgb = bark + gold*veins*pulse + vec3f(0.17,0.44,0.14)*pow(1.0-abs(dot(n,rd)),2.0);
        rgb *= smoothstep(-2.835,-2.55,p.y)*0.8+0.20;
    } else if (rd.y < -0.0001) {
        stop = -(eye.y+2.76)/rd.y;
        let ground = (eye+rd*stop).xz;
        let r = length(ground);
        let ripple = exp(-sq((r-2.98*fract(time*0.37))/0.048))*sin(fract(time*0.37)*3.141593);
        rgb += vec3f(0.07,0.63,0.32)*exp(-sq(r/2.24))*(0.36+0.96*ripple+0.43*noise2(ground*8.6));
    }
    let hue = vec3f(0.37,0.95,0.31);
    rgb += hue*0.20*glow(eye,rd,stop,vec3f(0,1.3,0),3.28);
    for (var i=0; i<63; i++) {
        let s = f32(i);
        let age = fract(time*0.19 + s*0.618034);
        let pos = up(polar(s*6.983+age*2.2)*(0.67+2.77*hash21(vec2f(s,11.3))),6.52*age-2.74);
        rgb += gold*glint(eye,rd,stop,pos,0.042+0.022*cos(s+time*2.6))*sin(3.14*age);
    }
    return rgb;
}
