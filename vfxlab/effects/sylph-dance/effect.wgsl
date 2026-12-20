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

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

// Local wing coordinates start at the thorax. Cells follow radial
// veins, while each pair of spotted hindwings trails a long swallowtail.
fn wing(q: vec2f, time: f32, seed: f32) -> vec4f {
    if (dot(q,q)>8.0 || q.x<0.0) { return vec4f(0); }
    let upper = rot(q-vec2f(1.0,0.814),-0.674)/vec2f(1.42,0.68);
    let lower = rot(q-vec2f(0.76,-0.49),0.57)/vec2f(0.93,0.66);
    let a = atan2(q.y,q.x);
    let r = length(q);
    let sector = a*21.6+0.54*r*r;
    let scallop = 0.021*sin(sector*2.0);
    let d1 = length(upper)+0.075*upper.x*upper.y;
    let d2 = length(lower)+scallop;
    let tail = length((q-vec2f(0.98+0.19*q.y,-1.28))*vec2f(9.4,1.42));
    let edge = min(min(d1,d2),tail);
    if (edge>1.0 || q.x<0.018) { return vec4f(0); }
    let rim = smoothstep(0.81,0.88,edge);
    let vein = 1.0-smoothstep(0.024,0.126,abs(sin(sector)));
    let lines = max(vein,smoothstep(0.89,0.99,cos(edge*11.2-a*2.5)));
    let shimmer = 0.47+0.53*cos(a*1.8+r*1.39+time*1.24+seed);
    let hue = mix(vec3f(0.24,0.077,0.87),vec3f(0.032,0.87,0.92),shimmer);
    var color = mix(hue,vec3f(0.83,0.14,0.63),smoothstep(1.34,2.13,r));
    color *= 0.92+0.19*noise2(q*47.0)-0.40*lines;
    color += vec3f(0.14,0.44,0.55)*smoothstep(0.24,1.0,r)*sin(6.4*edge+0.38);
    let eye = length(q-vec2f(1.12,-0.52));
    if (eye < 0.32 && d2 < 1.0) {
        color = mix(vec3f(0.04,0.023,0.16),color,smoothstep(0.23,0.33,eye));
        color += vec3f(1.0,0.53,0.17)*exp(-sq((eye-0.219)*26.0));
        color += vec3f(0.11,0.95,1.0)*exp(-sq(eye*8.4));
    }
    color = mix(max(color,vec3f(0.035,0.03,0.128)),vec3f(0.085,0.034,0.185),rim);
    let beads = exp(-sq((edge-0.905)/0.051))*pow(max(0.0,cos(sector*2.0)),4.0);
    color += vec3f(0.42,1.0,1.0)*(0.9*beads+0.7*smoothstep(0.91,1.0,edge));
    return vec4f(color,1.0);
}

fn flight(t: f32, i: f32) -> vec3f {
    if (i == 0.0) {
        return vec3f(0.26*cos(1.45*t),0.17*sin(3.44*t),0.55*cos(t));
    }
    let a = i*3.14159 + 0.98*t-1.64;
    return up(polar(a)*2.68, 2.15*cos(a-0.11) + 0.55*sin(4.0*t+i));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    var rgb = studio(rd);
    var stop = 1e4;
    for (var i=0; i<3; i++) {
        let s = f32(i);
        let p = flight(time,s);
        let size = select(0.45,1.14,i==0);
        let flap = 0.26 + 0.51*sin(time*(5.8+0.75*s)+s);
        let yaw = 0.31*cos(time*1.97+s)+0.12*s;
        let roll = 0.21*sin(2.3*time+s*2.4)+0.23;
        let x = up(polar(yaw),0);
        let axis = x*sin(roll) + vec3f(0,cos(roll),0);
        let forward = normalize(cross(x,axis));
        let side = cross(axis,forward);
        for (var signum=-1; signum<=1; signum+=2) {
            let dir = side*cos(flap)*f32(signum)+forward*sin(flap);
            let n = cross(dir,axis);
            if (abs(dot(rd,n))<0.0001) { continue; }
            let t = dot(p-eye,n)/dot(rd,n);
            if (t <= 0.0 || t >= stop) { continue; }
            let hit = (eye+rd*t-p)/size;
            let local = vec2f(dot(hit,dir),dot(hit,axis));
            let color = wing(local,time,s);
            if (color.w>0.0) {
                rgb = color.rgb * (0.84+0.24*abs(dot(n,rd)));
                stop = t;
            }
        }
    }
    for (var i=0; i<3; i++) {
        let s = f32(i);
        let p = flight(time,s);
        let size = select(0.45,1.14,i==0);
        let angle = 0.21*sin(2.3*time+s*2.4)+0.23;
        let x = up(polar(0.31*cos(time*1.97+s)+0.12*s),0);
        let axis = size*(x*sin(angle)+vec3f(0,cos(angle),0));
        let tint = vec3f(0.25,0.58,1.0);
        rgb += tint*0.28*glow(eye,rd,stop,p,1.77*size);
        let head = p+axis*0.32;
        rgb += tint*glow(eye,rd,stop+0.1,head,0.105*size);
        rgb += vec3f(0.65,0.87,1.0)*streak(eye,rd,stop+0.1,p-axis*0.72,head,0.074*size);
        for (var side=-1; side<=1; side+=2) {
            let tip = head+0.52*axis+0.24*size*f32(side)*x;
            rgb += tint*streak(eye,rd,stop+0.1,head,tip,0.018*size);
            rgb += vec3f(1.0,0.68,0.3)*glint(eye,rd,stop+0.1,tip,0.052*size);
        }
        for (var j=0; j<34; j++) {
            let f = f32(j);
            let age = fract(f*0.339+time*0.56);
            let center = flight(time-age*1.54,s);
            let dev = vec3f(hash21(vec2f(f,1)),hash21(vec2f(f,8)),hash21(vec2f(f,22)))-vec3f(0.5);
            let pt = center + dev*(0.65+age*2.46)-vec3f(0,age*2.0,0);
            rgb += mix(tint,vec3f(1.0,0.41,0.92),age)*glint(eye,rd,stop,pt,0.029)*sin(3.141593*age);
        }
    }
    return rgb;
}
