fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const lotus = vec3f(0.086,0.89,0.92);
const fire = vec3f(1.0,0.334,0.079);
const brass = vec3f(1.0,0.723,0.19);
const red = vec3f(0.74,0.041,0.052);
const ivory = vec3f(1.0,0.846,0.53);

fn field(p: vec3f,t: f32) -> vec2f {
    let y = p.y;
    let sway = 0.39*max(y,0.0)*max(y,0.0)*sin(2.87*t-y*1.26);
    let q = p-vec3f(sway*0.47,0,0.16*sway);
    let taper = 1.0+0.34*sq(max(0.0,y+0.13));
    let dist = length(vec3f(q.xz*taper,y*0.79))-1.037+0.038*y;
    return vec2f(dist*0.53,1);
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

fn charmCenter(j: f32,t: f32) -> vec3f {
    let a = j*fxTau/7.0+t*0.74+0.52;
    let h = -0.91+0.53*sin(3.0*a+t)+0.32*cos(2.11*t+j);
    return radial(a,2.91+0.129*sin(a*5.0),h);
}

fn script(uv: vec2f) -> vec3f {
    let q = abs(uv);
    let inset = max(q.x-0.83,q.y-0.938);
    let line = abs(inset);
    let flower = fxFold(vec2f(uv.x,uv.y*2.93-1.72),6.0);
    let petal = abs(length((flower.xy-vec2f(0.311,0))*vec2f(0.67,1.36))-0.16);
    let diamond = abs(abs(uv.x)+abs(uv.y*2.93+0.54)-0.53);
    let stem = max(q.x-0.066,abs(uv.y+0.19)-0.57);
    let branch = max(abs(abs(uv.y*2.93+0.63)-0.78-0.48*q.x),q.x-0.58);
    let tail = abs(length((vec2f(uv.x,uv.y*2.93)+vec2f(0,2.13)))-0.23);
    let letter = min(min(min(stem,branch),diamond),tail);
    let frameLine = 1.0-smoothstep(0.016,0.037,line);
    let gold = 1.0-smoothstep(0.029,0.073,min(petal,letter));
    let paper = mix(red,ivory,0.973*step(-0.004,inset));
    return mix(paper,brass,max(frameLine,gold));
}

fn charm(o: vec3f,d: vec3f,t: f32,f: f32,old: vec4f) -> vec4f {
    let a = f*fxTau/7.0+t*0.74+0.52;
    let face = radial(a+0.24*sin(t*2.71+f),1.0,0);
    let x = cross(vec3f(0,1,0),face);
    let basis = transpose(mat3x3f(x,vec3f(0,1,0),face));
    let tilt = fxRotate(0.41+0.24*sin(2.38*t+f));
    let origin = basis*(o-charmCenter(f,t));
    let view = basis*d;
    let p = vec3f(tilt*origin.xy,origin.z);
    let ray = vec3f(tilt*view.xy,view.z);
    let span = boxRange(p,ray,vec3f(-0.429,-1.31,-0.47),vec3f(0.429,1.31,0.47));
    if (span.y<span.x || span.x>old.w) {return old;}
    let age = fract(f*0.42857+t*0.259);
    let sweep = smoothstep(0.46,1.0,age);
    let front = 1.12-2.31*sweep;
    let width = 0.429;
    let height = 1.24*smoothstep(0.0,0.17,age)+0.001;
    var img = old;
    // The curled surface is a sequence of hinged strips. Intersect each
    // strip directly so the lettering bends with the moving paper.
    var prev = vec2f(-height,0.21*sin(f+t*4.1));
    for (var i=1;i<=14;i++) {
        let v = f32(i)/14.0;
        let next = vec2f((2.0*v-1.0)*height,0.21*sin(f+t*4.1-4.11*v));
        let axis = next-prev;
        let n = normalize(vec3f(0,-axis.y,axis.x));
        let z = fxPlane(p-vec3f(0,prev),ray,n,0.0);
        let q = p+z*ray;
        if (z>0.0 && z<img.w && abs(q.x)<width && q.y>=prev.x && q.y<=next.x) {
            let uv = q.xy/vec2f(width,height);
            let h = front-uv.y+0.16*(noise2(uv*vec2f(4.4,12.2))-0.5);
            if (h>0.0) {
                let light = 0.76+0.17*abs(dot(ray,n))+0.12*noise2(uv*62.71);
                let glow = fire*1.41*fxGlow(h,0.046);
                img = vec4f(script(uv)*light+glow,z);
            }
        }
        prev=next;
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let rise = 0.75+0.69*sin(1.62*time);
    let yaw = fxRotate(-0.86*sin(1.57*time));
    let o = vec3f(yaw*eye.xz,eye.y-rise).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hit = trace(o,d,time,vec3f(1.51,1.94,1.36));
    var img = vec4f(fxFloor(ro,rd,lotus*0.21,0.26),hit.x);
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let n = normal(p,time);
        let rim = sq(1.0-abs(dot(d,n)));
        let uv = vec2f(abs(p.x)-0.37,p.y+0.32);
        let smile = max(abs(p.y+0.61-1.73*sq(p.x)),abs(p.x)-0.17);
        let awake = smoothstep(-0.41,0.79,rise);
        let eyeMark = abs(uv.y-1.18*uv.x*uv.x)/(0.27+awake*1.21);
        let mask = min(length(vec2f(uv.x,eyeMark))-0.119,smile-0.022);
        let ink = (1.0-smoothstep(-0.002,0.034,mask))*smoothstep(0.11,0.41,p.z);
        let body = lotus*(0.56+0.44*n.y+0.36*fbm3(p*3.29+vec3f(time)));
        let cheek = exp(-sq(length(vec2f(abs(p.x)-0.61,p.y+0.46))/0.147));
        let rgb = mix(body+vec3f(0.86,0.97,1.0)*rim+red*0.52*cheek,vec3f(0.027,0.051,0.129),ink);
        img=vec4f(rgb,hit.x);
    } else if (rd.y< -0.001) {
        let p = (eye-rd*(eye.y+2.38)/rd.y).xz;
        let r = length(p);
        let petal = fxFold(fxRotate(-time)*p,6.0);
        let radius = length((petal.xy-vec2f(1.12,0))*vec2f(0.48,1.18));
        let shape = fxGlow(r-2.36,0.046)+fxGlow(radius-0.41,0.029);
        img=vec4f(img.rgb+lotus*shape*0.61,img.w);
    }
    for (var i=0;i<7;i++) {img=charm(eye,rd,time,f32(i),img);}
    var rgb = img.rgb;
    rgb += lotus*0.21*exp(-sq(fxRay(o,d)/1.63))*smoothstep(-1.9,0.14,img.w-dot(-o,d));
    for (var i=0;i<98;i++) {
        let j = f32(i);
        let f = floor(j/14.0);
        let age = fract(j*0.61803+time*0.66);
        let hot = fract(f*0.42857+time*0.259);
        let strength = sin(3.14159*smoothstep(0.33,1.0,hot));
        let base = charmCenter(f,time-age*0.31)+vec3f(0,0.97-1.89*smoothstep(0.46,1.0,hot),0);
        let tip = vec3f(0,rise+1.04,0);
        let p = mix(base,tip,age*age)+radial(j*2.39,0.18+0.13*cos(j),1.47*sin(age*3.14));
        if (dot(p-eye,rd)>img.w) {continue;}
        let hue = mix(fire,brass,age);
        rgb+=hue*fxGlow(fxRay(p-eye,rd),0.059)*sin(3.14159*age)*strength;
    }
    for (var i=0;i<24;i++) {
        let j = f32(i);
        let age=fract(time*0.78+j*0.54312);
        let p=radial(j*2.39+2.49*age,0.16+age*0.39,0.92+1.21*age);
        if (dot(p-o,d)>img.w) {continue;}
        rgb+=lotus*fxGlow(fxRay(p-o,d),0.028+0.022*sq(sin(j)))*sin(3.14159*age);
    }
    return rgb;
}
