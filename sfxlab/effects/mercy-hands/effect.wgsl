fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const rose = vec3f(1.0,0.101,0.36);
const violet = vec3f(0.46,0.18,0.98);
const honey = vec3f(1.0,0.71,0.21);

fn merge(a: f32,b: f32,k: f32) -> f32 {
    let h = max(k-abs(a-b),0.0);
    return min(a,b)-0.25*h*h/k;
}

fn spread(t: f32) -> f32 {
    return smoothstep(-0.94,0.97,sin(t*1.56));
}

fn arm(p: vec3f,s: f32) -> vec3f {
    let q = vec3f(abs(p.x),p.yz);
    let a = -0.29-0.29*s;
    let v = fxRotate(-a)*(q.xy-vec2f(1.03,-2.36));
    let palm = fxRotate(0.52)*vec2f(v.x,q.z);
    return vec3f(palm.x,v.y,palm.y);
}

// The four fingers curl from different knuckle heights. As the flame
// lifts, the last joint opens after the proximal joint has straightened.
fn field(p: vec3f,t: f32) -> vec2f {
    let s = spread(t);
    let q = arm(p,s);
    let wrist = length(vec3f(q.x*1.37,q.y*0.68,q.z))-0.53;
    let palm = (length((q-vec3f(0,1.13,0))*vec3f(2.32,0.867,1.0))-0.913)*0.437;
    var skin = merge(palm,wrist*0.73,0.144);
    let base = vec3f(-0.14,0.89,0.51);
    let joint = vec3f(-0.43-0.19*s,1.43,0.91);
    let tip = vec3f(-0.93-0.22*s,1.79+0.16*s,0.86);
    let thumb = merge(fxRod(q,base,joint)-0.263,fxRod(q,joint,tip)-0.195,0.071);
    skin = merge(skin,thumb,0.18);
    for (var i=0;i<4;i++) {
        let f = f32(i);
        let z = f*0.409-0.614;
        let len = 1.91-0.19*sq(f-1.21);
        let r = 0.202-0.010*f;
        let start = vec3f(0.0,1.69-0.12*abs(f-1.5),z);
        let bend = 0.36-0.18*s+f*0.026;
        let a = start+normalize(vec3f(-bend,1.0,z*(0.21+0.29*s)))*len*0.52;
        let b = a+normalize(vec3f(-0.88+0.49*s,0.84,z*0.19))*len*0.32;
        let c = b+normalize(vec3f(-0.94+0.38*s,0.39+0.32*s,z*0.16))*len*0.24;
        let proximal = fxRod(q,start,a)-r;
        let middle = fxRod(q,a,b)-r*0.873;
        let end = fxRod(q,b,c)-r*0.76;
        skin=merge(skin,merge(proximal,merge(middle,end,0.068),0.076),0.098);
    }
    let cuff = length(vec2f(length(q.xz*vec2f(1.23,1.0))-0.506,q.y-0.12))-0.089;
    let cord = length(vec2f(length(q.xz*vec2f(1.18,1.0))-0.474,q.y-0.314))-0.047;
    let band = min(cuff,cord);
    return vec2f(min(band,skin)*0.81,select(1.0,2.0,band<skin));
}

fn normal(p: vec3f, t: f32) -> vec3f {
    let e = vec2f(0.005,-0.005);
    let n = e.xyy*field(p+e.xyy,t).x + e.yyx*field(p+e.yyx,t).x
          + e.yxy*field(p+e.yxy,t).x + e.xxx*field(p+e.xxx,t).x;
    return n*inverseSqrt(max(1e-14,dot(n,n)));
}

fn trace(eye: vec3f, rd: vec3f, t: f32, bounds: vec3f) -> vec2f {
    let span = boxRange(eye,rd,-bounds,bounds);
    var z = span.x;
    for (var i=0; i<120 && z<span.y; i++) {
        let hit = field(eye+rd*z,t);
        if (hit.x<0.004) {return vec2f(z,hit.y);}
        z += 0.84*hit.x;
    }
    return vec2f(1e4,0);
}

fn flame(t: f32) -> vec3f {
    return vec3f(0,-0.47+1.86*spread(t),0);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.64*sin(time*1.39));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let s = spread(time);
    let heart = flame(time);
    let hit = trace(o,d,time,vec3f(3.41,3.28,1.86));
    var rgb = fxFloor(ro,rd,violet*0.26,0.27);
    let backdrop = rgb;
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let n = normal(p,time);
        let q = arm(p,s);
        let v = reflect(d,n);
        let rim = pow(1.0-abs(dot(n,d)),1.75);
        let reflected = max(dot(v,normalize(vec3f(-0.49,0.71,0.54))),0.0);
        let k = max(0.0,dot(n,normalize(heart-p)));
        if (hit.y==2.0) {
            rgb=fxBrass(n,d,honey);
        } else {
            let light = 0.51+0.14*n.y-0.13*n.x;
            let mist = fbm3(q*2.8-vec3f(0,1.6*time,0));
            let shine = pow(reflected,14.0);
            let sky = mix(vec3f(0.057,0.039,0.23),violet,0.37*mist+0.38*smoothstep(0.1,3.1,q.y));
            rgb = sky*(light+mist*0.57)+rose*k*0.57;
            rgb += vec3f(0.88,0.58,1.0)*(0.41*rim+0.27*shine);
            let current = exp(-sq((q.y-3.8*fract(0.57*time)+0.31*mist)/0.16));
            rgb += honey*(0.51*current+0.17*rim+0.47*smoothstep(2.79,3.41,q.y));
            rgb = mix(backdrop,rgb,smoothstep(-0.35,0.09,q.y+0.14*mist));
        }
    }
    let span = boxRange(o-heart,d,vec3f(-1.33,-1.21,-1.33),vec3f(1.33,2.57,1.33));
    if (span.y>span.x && hit.x>span.x) {
        let stepLen = (min(hit.x,span.y)-span.x)/51.0;
        var light = vec3f(0.0);
        for (var i=0;i<51;i++) {
            let p = o+d*(span.x+(f32(i)+0.5)*stepLen)-heart;
            let uv = fxRotate(p.y*1.82-time*2.11)*p.xz;
            let smoke = fbm3(vec3f(uv*3.42,p.y*1.69-time*3.42));
            let curl = p.xz+vec2f(0.24*sin(4.2*p.y-3.04*time),0.114*cos(4.51*p.y))*p.y;
            let shape = length(vec3f(curl,p.y*0.61))-0.49+0.36*p.y;
            let surface = shape+(smoke-0.51)*(0.82+0.18*p.y);
            let heat = exp(-sq(surface/0.126))+0.27*exp(-sq(surface/0.43));
            let core = 1.0-smoothstep(-0.36,0.067,surface);
            light += stepLen*(1.0-smoothstep(1.77,2.49,p.y))*(rose*heat*1.42+vec3f(1,0.57,0.24)*core*1.38);
        }
        rgb+=light;
    }
    rgb+=rose*0.17*exp(-sq(fxRay(heart-o,d)/1.54));
    for (var i=0;i<36;i++) {
        let j = f32(i);
        let u = fract(0.47*time+0.61803*j);
        let side = select(1.0,-1.0,i%2==0);
        let pos = radial(j*1.26+u*2.31,0.41+0.14*sin(j),-3.56+u*1.28)+vec3f((0.77+0.34*u)*side,0,0);
        let line = fxTrail(o,d,pos,pos+vec3f(side*0.041,0.123,0));
        rgb+=mix(violet,honey,u)*fxGlow(line.x,0.016)*sin(3.14159*u);
    }
    for (var i=0;i<69;i++) {
        let j = f32(i);
        let v = fract(0.38*time+j*0.75487);
        let pos = radial(2.397*j+2.62*v,0.49+v*(0.48+1.22*hash21(vec2f(j,9))),v*5.47-1.83);
        if (dot(pos-o,d)>hit.x) {continue;}
        let size = 0.013+0.019*hash21(vec2f(j,63));
        rgb+=mix(honey,rose,v)*fxStar(pos-o,d,size)*0.71*sin(3.14159*v);
    }
    return rgb;
}
