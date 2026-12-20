fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const mint = vec3f(0.066,0.97,0.62);
const jade = vec3f(0.015,0.43,0.26);
const lemon = vec3f(0.94,1.0,0.21);

fn beat(t: f32) -> f32 {
    let a = fract(t*0.81);
    return exp(-sq((a-0.16)/0.052))+0.53*exp(-sq((a-0.38)/0.091));
}

fn mark(p: vec3f) -> f32 {
    let q = abs(p);
    let half = vec3f(min(q.x,q.y),max(q.x,q.y),q.z);
    return fxBox(half,vec3f(0.384,1.42,0.226))-0.072;
}

fn field(p: vec3f,t: f32) -> vec2f {
    let s = 1.0+0.097*beat(t);
    return vec2f(mark(p/s)*s,1.0);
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

// A travelling electrocardiogram traced twice around the circumference.
fn echo(u: f32,t: f32,k: f32) -> vec3f {
    let phase = fract(2.0*u+0.17)-0.5;
    let bump = 0.41*exp(-sq((phase+0.18)/0.047));
    let q = -0.61*exp(-sq((phase+0.054)/0.019));
    let r = 2.56*exp(-sq((phase+0.011)/0.024));
    let s = -1.53*exp(-sq((phase-0.035)/0.027));
    let wave = 0.73*exp(-sq((phase-0.17)/0.061));
    let angle = fxTau*(u+0.084*t);
    let amp = (1.0-k*0.09)*(0.81+0.18*sin(3.11*t));
    return radial(angle,3.37-0.072*k,(bump+q+r+s+wave)*amp-0.098*k+0.61*cos(angle));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(0.69*sin(time*1.28));
    let o = vec3f(yaw*eye.xz,eye.y-0.31*sin(time*2.57)).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hit = trace(o,d,time,vec3f(1.86,1.86,0.49));
    let strength = beat(time);
    var rgb = fxFloor(ro,rd,jade*0.41,0.29);
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let n = normal(p,time);
        let uv = abs(p.xy)/(1.0+0.097*strength);
        let edge = min(0.456-min(uv.x,uv.y),1.492-max(uv.x,uv.y));
        let v = reflect(d,n);
        let shine = pow(max(0.0,dot(v,normalize(vec3f(-0.67,0.53,0.47)))),13.0);
        let rim = pow(1.0-abs(dot(n,d)),2.0);
        let bands = sin(42.0*p.y-7.37*time);
        let rising = exp(-sq((p.y+1.62-3.24*fract(time*0.81))/0.27));
        rgb = mix(jade,mint,0.34+0.23*n.y-0.15*n.x+strength*0.42+0.035*bands);
        rgb += vec3f(0.66,1.0,0.88)*(0.66*rim+0.46*shine+0.39*rising);
        rgb += lemon*fxGlow(edge-0.125,0.021)*0.66;
    } else if (rd.y < -0.001) {
        let ground = (eye-rd*(eye.y+2.69)/rd.y).xz;
        let radius = length(ground);
        let phase = fract(time*0.81-0.14);
        let wave = (fxGlow(radius-3.66*phase,0.041)+0.36*fxGlow(radius-3.28*phase,0.029))*sin(phase*3.14159);
        rgb += mint*(0.51*wave+0.19*exp(-sq(radius/1.94)));
    }
    for (var j=0;j<2;j++) {
        let k = f32(j);
        var last = echo(0.0,time,k);
        var trail = vec3f(0);
        for (var i=1;i<=216;i++) {
            let u = f32(i)/216.0;
            let p = echo(u,time,k);
            let line = fxTrail(eye,rd,last,p);
            if (line.z<hit.x) {
                let v = u+(line.y-1.0)/216.0;
                let age = fract(time*0.81-2.0*v+0.48);
                let front = exp(-age*4.6);
                let hue = mix(mint,lemon,front);
                let band = fxGlow(line.x,0.027+0.032*front);
                let light = fxGlow(line.x,0.17)*0.154;
                trail=max(trail,hue*(band+light)*(0.42+1.16*front));
            }
            last=p;
        }
        rgb += trail*(1.0-0.67*k);
        let head = echo(0.5*fract(time*0.81+0.48)+0.5*k,time,0.0);
        if (dot(head-eye,rd)<hit.x) {
            rgb += lemon*fxStar(head-eye,rd,0.081);
        }
    }
    rgb += mint*(0.137+0.18*strength)*exp(-sq(fxRay(o,d)/1.98));
    for (var i=0;i<57;i++) {
        let j = f32(i);
        let age = fract(j*0.61803+time*0.49);
        let pos = radial(j*2.18+0.64*age,1.61+hash21(vec2f(j,6))*1.24,age*5.71-2.57);
        let tip = pos+vec3f(0,0.035+0.204*hash21(vec2f(j,17)),0);
        let line = fxTrail(eye,rd,pos,tip);
        if (line.z<hit.x) {
            rgb += mix(lemon,mint,age)*fxGlow(line.x,0.019)*sin(age*3.14159);
        }
    }
    return rgb;
}
