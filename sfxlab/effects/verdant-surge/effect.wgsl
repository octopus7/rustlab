fn polar(a: f32) -> vec2f {
    return vec2f(cos(a), sin(a));
}

fn up(xz: vec2f, y: f32) -> vec3f {
    return vec3f(xz.x, y, xz.y);
}

fn sq(x: f32) -> f32 {
    return x*x;
}

fn l2(v: vec3f) -> f32 {
    return dot(v, v);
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

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

fn spiral(t: f32, phase: f32, r: f32) -> vec3f {
    let rad = r*(1.0-0.29*sin(3.141593*t)) + 0.21*sin(phase*3.0+t*8.3);
    return up(rad*polar(phase+t*8.74),-3.17+6.43*t);
}

// Intersect the two halves of a folded, saw-edged leaf. The angular
// motion of the leaf follows the local tangent of its gust of air.
fn leaflet(eye: vec3f, rd: vec3f, center: vec3f, phase: f32, size: f32, seed: f32, stop: f32) -> vec4f {
    let delta = center-eye;
    let along = dot(delta,rd);
    let miss = vec4f(0.0,0.0,0.0,stop);
    if (l2(delta-rd*along)>1.4*size*size || along-size>stop) { return miss; }
    let y = normalize(up(polar(phase+1.57),0.34+0.42*seed));
    let k = normalize(cross(y, vec3f(0,1,0)));
    let bird = phase+seed*8.87;
    let axis = cos(bird)*k + sin(bird)*cross(k,y);
    var result = miss;
    for (var j=-1; j<=1; j+=2) {
        let x = axis*0.925 + f32(j)*0.38*cross(y,axis);
        let n = cross(x,y);
        let den = dot(rd,n);
        if (abs(den)<1e-5) { continue; }
        let hit = dot(delta,n)/den;
        let p = (rd*hit-delta)/size;
        let u = dot(p,x);
        let v = dot(p,y);
        let width = 0.455*(1.0-v*v) + 0.029*fract(v*10.0);
        if (hit<=0.0 || hit>=result.w || f32(j)*u<0.0 || abs(u)>width) { continue; }
        let mid = exp(-sq(u/0.024));
        let vein = smoothstep(0.81,1.0,sin(32.0*(v-1.45*abs(u))));
        let face = 0.61+0.47*abs(dot(n,normalize(vec3f(-0.4,0.6,0.6))));
        let edge = exp(-sq((width-abs(u))/0.037));
        let verdure = mix(vec3f(0.0,0.57,0.35),vec3f(0.81,0.95,0.09),seed);
        let light = (0.86+0.16*v+0.082*vein)*face;
        result = vec4f(verdure*light + vec3f(0.91,1.0,0.32)*(0.49*mid+0.54*edge),hit);
    }
    return result;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    var col = vec4f(studio(rd),1e4);
    for (var i=0; i<37; i++) {
        let s = f32(i);
        let age = fract(time*0.259 + s*0.618034);
        let a = s*3.543 + time*0.58;
        let seed = hash21(vec2f(1.42,s));
        let p = spiral(age,a,2.51+1.1*seed);
        let size = (0.38+0.39*seed)*sin(3.141593*age);
        if (size<0.023) {continue;}
        let hit = leaflet(eye,rd,p,a+age*8.74,size,seed,col.w);
        if (hit.w<col.w) { col=hit; }
    }

    let green = vec3f(0.10,0.91,0.42);
    let bright = vec3f(0.76,1.0,0.28);
    var rgb = col.xyz;
    for (var k=0; k<4; k++) {
        let phi = time*1.97+f32(k)*1.570796;
        var wind = 0.0;
        var last = spiral(0.0,phi,2.12);
        for (var j=1; j<=58; j++) {
            let age = f32(j)/58.0;
            let point = spiral(age,phi,2.12);
            let fade = sin(3.14159*age);
            let width = 0.018+0.077*fade*sq(cos(age*5.02-2.5*time));
            wind = max(wind,streak(eye,rd,col.w,last,point,width)*fade);
            last = point;
        }
        rgb += mix(green,bright,0.25*f32(k))*wind;
    }
    for (var i=0; i<51; i++) {
        let s = f32(i);
        let age = fract(s*0.396+0.35*time);
        let p = spiral(age,s*2.135,3.29);
        rgb += bright*glint(eye,rd,col.w,p,0.035)*sin(age*3.14159);
    }
    let center = vec3f(0,0.37*sin(2.45*time),0);
    rgb += green*(0.56*glow(eye,rd,col.w,center,1.45)+0.164*glow(eye,rd,col.w,center,2.78));
    let stem = vec3f(0,0.74,0);
    let arm = up(polar(0.34*sin(time*1.7)),0.0)*0.74;
    let cross_mark = max(streak(eye,rd,col.w,center-stem,center+stem,0.152),
                         streak(eye,rd,col.w,center-arm,center+arm,0.152));
    rgb += vec3f(0.86,1.0,0.76)*cross_mark;
    return rgb;
}
