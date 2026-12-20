fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const aqua = vec3f(0.132,0.98,0.91);
const violet = vec3f(0.34,0.15,0.95);
const gold = vec3f(0.96,0.66,0.24);

fn lift(t: f32) -> f32 {
    return 0.5+0.5*sin(t*1.62);
}

fn source(t: f32) -> vec3f {
    return vec3f(0,-0.75+1.19*lift(t),1.57);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let s = lift(t);
    let a = atan2(p.z,p.x);
    let h = clamp((0.51-p.y)/2.14,0.0,1.0);
    let billow = h*h*0.18*sin(t*2.62-3.0*h);
    let r = length(vec2f(p.x-billow,p.z+0.42*h*h));
    let ripple = (0.061+0.076*h)*cos(a*9.0+h*2.4+sin(t*2.31));
    let width = 0.64+0.57*h*h+ripple;
    let hem = -1.71+0.12*cos(a*7.0-t*1.64);
    let cape = max(r-width,max(p.y-0.69,hem-p.y));
    let trim = max(r-width-0.032,abs(p.y-hem-0.103)-0.049);
    var res = vec2f(cape*0.52,1);
    if (trim<cape) {res=vec2f(trim*0.47,2);}
    // The cowled head tilts over two oval eyes in a deep recess.
    let q = p-vec3f(0,1.37,0.12);
    let hood = length(q*vec3f(1,0.91,1.04))-1.039;
    let hollow = length((q-vec3f(0,0.018,0.82))*vec3f(1.19,1.32,1.0))-0.84;
    let cloth = max(hood,-hollow);
    if (cloth*0.72<res.x) {res=vec2f(cloth*0.72,1);}
    let lining = max(hood-0.018,abs(hollow)-0.053);
    if (lining*0.71<res.x) {res=vec2f(lining*0.71,2);}
    let face = length((q-vec3f(0,0,0.48))*vec3f(1,1.05,1.16))-0.692;
    if (face*0.81<res.x) {res=vec2f(face*0.81,3);}
    let blink = smoothstep(0.001,0.029,abs(fract(t*0.274)-0.24));
    let eye = max(length(vec3f((abs(q.x)-0.27)*1.73,q.y,2.0*(q.z-1.01)))-0.166,abs(q.y)-0.012-0.155*blink);
    if (eye*0.45<res.x) {res=vec2f(eye*0.45,4);}
    // Sleeves taper toward the shoulders. An inset dark lining keeps
    // each open cuff legible as the arms move around the soul.
    let base = vec3f(0.56,0.37,0.02);
    let hand = vec3f(0.79+0.26*s,-0.92+0.99*s,1.41);
    let axis = normalize(hand-base);
    let local = vec3f(abs(p.x),p.yz)-hand;
    let axial = dot(axis,local);
    let sleeveR = length(local-axial*axis);
    let radius = 0.422+0.087*axial;
    let shell = max(sleeveR-radius,max(-axial-length(hand-base),axial));
    let cuff = max(sleeveR-radius-0.023,abs(axial+0.118)-0.046);
    if (shell*0.87<res.x) {res=vec2f(shell*0.87,select(1.0,3.0,axial> -0.015 && sleeveR<0.343));}
    if (cuff*0.87<res.x) {res=vec2f(cuff*0.87,2);}
    let orb = length(p-source(t))-0.388-0.074*s;
    if (orb<res.x) {res=vec2f(orb,4);}
    let clasp = length(p-vec3f(0,0.47,0.71))-0.151;
    if (clasp<res.x) {res=vec2f(clasp,2);}
    return res;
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

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let rise = 0.19*sin(2.19*time);
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(0.43*sin(1.63*time));
    let o = vec3f(yaw*eye.xz,eye.y-rise).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hit = trace(o,d,time,vec3f(1.96,2.64,2.29));
    var stop = hit.x;
    let soul = source(time);
    var rgb = fxFloor(ro,rd,violet*0.37,0.29);
    if (hit.y>0.0) {
        let p = o+d*stop;
        let n = normal(p,time);
        let rim = pow(1.0-abs(dot(d,n)),2.0);
        let shine = pow(max(dot(reflect(d,n),normalize(vec3f(-0.61,0.81,0.35))),0.0),27.0);
        let light = max(dot(n,normalize(soul-p)),0.0)/(0.39+sq(length(soul-p)));
        let key = 0.41+0.34*n.y-0.21*n.x;
        if (hit.y==1.0) {
            let cloth = noise3(p*29.0);
            let sheen = fbm3(p*4.2-vec3f(0,0.67*time,0));
            rgb = mix(vec3f(0.067,0.039,0.18),violet,key*0.67+0.19*sheen);
            rgb *= 0.84+0.33*cloth;
            rgb += aqua*(0.26*rim+0.37*light)+violet*shine;
            let brocade = 0.5+0.5*cos(atan2(p.z,p.x)*18.0+3.0*p.y);
            let seam = exp(-sq((p.y+1.39+0.16*brocade)/0.029));
            rgb += gold*seam*(0.34+0.48*brocade);
        } else if (hit.y==2.0) {
            rgb = fxBrass(n,d,gold)+aqua*0.38*light;
        } else if (hit.y==3.0) {
            rgb = vec3f(0.027,0.025,0.097)+violet*0.23*rim;
            let eyes = vec2f(abs(p.x)-0.27,p.y-1.37);
            rgb += aqua*0.29*exp(-sq(length(eyes)/0.194));
        } else {
            rgb = aqua*(0.79+0.36*noise3(n*3.7+vec3f(time)))+vec3f(1,1,1)*(0.31+shine+rim);
        }
    }
    for (var i=0;i<3;i++) {
        let j = f32(i);
        let y = -2.93+0.097*j;
        let radius = 2.76-0.22*j;
        let proj = dot(eye.xz,rd.xz)/dot(rd.xz,rd.xz);
        let closest = eye.xz-rd.xz*proj;
        let det = radius*radius-dot(closest,closest);
        if (det>0.0) {
            let t = -proj-sqrt(det/dot(rd.xz,rd.xz));
            let side = eye+t*rd;
            if (t<stop && side.y>y-0.103 && side.y<=y) {
                rgb = vec3f(0.112,0.085,0.17)*(0.66-0.24*side.x+0.23*noise3(side*15.0));
                rgb += gold*fxGlow(side.y-y,0.019)*0.61;
                stop=t;
            }
        }
        let z = fxPlane(eye,rd,vec3f(0,1,0),y);
        if (z<=0.0 || z>stop) {continue;}
        let p = (eye+rd*z).xz;
        let r = length(p);
        if (r>radius) {continue;}
        let a = atan2(p.y,p.x);
        let stone = 0.056+0.11*fbm(p*4.2);
        rgb = vec3f(0.64,0.53,1.0)*stone;
        rgb += gold*0.67*fxGlow(radius-r,0.021);
        let inset = abs(r-1.89+0.19*sin(8.0*a+time));
        rgb += aqua*(0.72*fxGlow(inset,0.034)+0.29*exp(-sq(r/1.64)));
        stop = z;
    }
    let diff = soul-o;
    let visible = smoothstep(-0.98,0.21,stop-dot(diff,d));
    rgb += aqua*visible*(0.49*fxGlow(fxRay(diff,d),0.59)+0.46*fxStar(diff,d,0.12));
    for (var i=0;i<71;i++) {
        let j = f32(i);
        let u = fract(j*0.61803+time*0.24);
        let v = radial(j*4.18+u*2.69,1.83+0.86*hash21(vec2f(j,65))-0.26*u,u*5.94-2.74);
        if (dot(v-eye,rd)>stop) {continue;}
        let glow = fxGlow(fxRay(v-eye,rd),0.021+0.024*sin(j)*sin(j));
        rgb += mix(aqua,violet,u)*glow*sin(3.14159*u)*1.49;
    }
    return rgb;
}
