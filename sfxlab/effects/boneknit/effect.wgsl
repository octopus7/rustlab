fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const ivory = vec3f(0.98,0.89,0.74);
const green = vec3f(0.17,0.96,0.47);
const gold = vec3f(1.0,0.59,0.16);

fn repair(t: f32) -> f32 {
    return smoothstep(0.01,0.89,0.5-0.5*cos(1.67*t));
}

fn local(p: vec3f,s: f32,k: f32) -> vec3f {
    let q = p-vec3f(k*0.17*s,k*0.71*s,-k*s*0.36);
    return vec3f(fxRotate(k*0.19*s)*q.xy,q.z);
}

fn split(q: vec3f) -> f32 {
    let zig = abs(fract((q.x+q.z*0.42)*2.93+0.19)-0.5);
    return q.y-0.311*q.x+0.104*q.z-(zig-0.25)*0.62;
}

fn halfBone(q: vec3f,k: f32) -> vec2f {
    let h = q.y*k;
    let radius = 0.412+0.051*h*h;
    let shaft = length(vec3f(q.x,max(0.0,h-1.89),q.z))-radius;
    let bulb = length(vec3f(sqrt(q.x*q.x+0.007)-0.433,h-2.34,q.z*1.08))-0.639;
    let blend = max(0.0,0.36-abs(bulb-shaft));
    let shell = min(bulb,shaft)-0.69444*blend*blend;
    let tooth = -k*split(q);
    return vec2f(max(shell*0.85,tooth*0.39),select(1.0,2.0,tooth*0.39>shell*0.85));
}

fn field(p: vec3f,t: f32) -> vec2f {
    let s = 1.0-repair(t);
    let a = halfBone(local(p,s,1.0),1.0);
    let b = halfBone(local(p,s,-1.0),-1.0);
    if (a.x<b.x) {return vec2f(a.x, a.y);}
    return vec2f(b.x,-b.y);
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

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.64*sin(1.28*time));
    let angle = fxRotate(0.81+0.21*sin(2.83*time));
    let u = vec3f(yaw*eye.xz,eye.y).xzy;
    let v = vec3f(yaw*rd.xz,rd.y).xzy;
    let o = vec3f(angle*u.xy,u.z);
    let d = vec3f(angle*v.xy,v.z);
    let closed = repair(time);
    let gap = 1.0-closed;
    let strike = exp(-sq((fract(time*1.67/fxTau)-0.39)/0.076));
    let hit = trace(o,d,time,vec3f(2.11,3.89,1.33));
    var rgb = fxFloor(ro,rd,green*0.19,0.24);
    if (hit.y!=0.0) {
        let p = o+d*hit.x;
        let q = local(p,gap,sign(hit.y));
        let n = normal(p,time);
        let key = dot(n,normalize(vec3f(-0.59,0.73,0.46)));
        let glow = pow(1.0-abs(dot(n,d)),2.21);
        let gloss = pow(max(dot(reflect(d,n),normalize(vec3f(-0.49,0.77,0.53))),0.0),18.0);
        let seam = abs(split(q));
        let grain = fbm3(q*vec3f(11.41,3.12,11.25));
        rgb = ivory*(0.41+0.32*key+0.21*grain);
        rgb += vec3f(0.61,0.86,1.0)*(0.46*glow+0.43*gloss);
        if (abs(hit.y)==2.0) {
            rgb=mix(gold,green,grain)*(0.59+0.72*grain);
        }
        rgb += mix(green,gold,closed)*fxGlow(seam,0.061)*(0.74+strike);
        rgb += green*exp(-sq(seam/0.69))*0.21;
    }
    for (var j=0;j<3;j++) {
        let f = f32(j);
        let spin = f*fxTau/3.0+time*3.11;
        var last = radial(spin,1.19+0.39*gap,-1.91);
        var spiral = vec3f(0);
        for (var i=1;i<=62;i++) {
            let a = f32(i)/62.0;
            let h = (a-0.5)*3.82;
            let theta = spin+a*7.72;
            let r = 0.64+0.55*sq(2.0*a-1.0)+0.39*gap;
            let p = radial(theta,r,h);
            let line = fxTrail(o,d,last,p);
            if (line.z<hit.x) {
                let phase = a+(line.y-1.0)/62.0;
                let wave = exp(-sq((abs(phase-0.5)-0.5*gap)/0.091));
                let tint = mix(green,gold,wave);
                let fade = sin(3.14159*phase);
                spiral=max(spiral,tint*fxGlow(line.x,0.026+0.049*wave)*fade);
            }
            last=p;
        }
        rgb+=spiral;
    }
    rgb+=green*exp(-sq(fxRay(o,d)/1.51))*(0.12+0.44*strike);
    for (var i=0;i<73;i++) {
        let j = f32(i);
        let age = fract(0.52*time+j*0.61803);
        let angleP = j*4.77+age*1.79;
        let pos = radial(angleP,2.78-2.17*age,cos(j*8.71)*(1.68-age));
        let toward = pos*0.93;
        let line = fxTrail(o,d,pos,toward);
        if (line.z<hit.x) {
            let pulse = sin(3.14159*age);
            rgb += mix(green,gold,age)*fxGlow(line.x,0.021)*pulse;
        }
    }
    for (var i=0;i<13;i++) {
        let j = f32(i);
        let v = fract(time*0.56+j*0.61803);
        let r = gap*(1.53-1.21*v);
        let p = radial(j*2.397+v*1.72,r,0.41*cos(j*6.79)*gap);
        let size = (0.064+0.047*sin(j)*sin(j))*gap*sin(v*3.14159);
        if (size<0.005) {continue;}
        let span = fxBall(o-p,d,size);
        if (span.x<span.y && span.x<hit.x) {
            let n = normalize(o+d*span.x-p);
            rgb = ivory*(0.69+0.31*n.y)+gold*0.41;
        }
    }
    for (var i=0;i<17;i++) {
        let j = f32(i);
        let phase = clamp((fract(time*1.67/fxTau)-0.345)*5.76,0.0,1.0);
        let p = radial(j*2.39996,0.23+2.56*phase,0.42*cos(j)*phase);
        if (dot(p-o,d)<hit.x) {
            rgb += gold*fxStar(p-o,d,0.049)*sin(3.14159*phase);
        }
    }
    return rgb;
}
