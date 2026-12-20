fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const turquoise = vec3f(0.026,0.85,0.76);
const butter = vec3f(0.98,0.86,0.21);
const forest = vec3f(0.025,0.41,0.21);

fn well(j: f32) -> vec3f {
    let ring = select(1.28,2.79,j>5.0);
    let a = select(j*fxTau/5.0,(j-5.0)*fxTau/10.0+0.32,j>5.0);
    return radial(a,select(ring,0.0,j==0.0),-2.42);
}

fn rain(targetPoint: vec3f, u: f32) -> vec3f {
    let yaw = fxRotate(u*1.86);
    let drift = (1.0-0.39*u)*yaw*targetPoint.xz;
    return vec3f(drift,targetPoint.y+6.06*u).xzy;
}

fn bloom(o: vec3f,d: vec3f,age: f32,seed: f32) -> vec3f {
    let u = clamp(age,0.0,1.0);
    let size = 0.17+0.71*smoothstep(0.0,0.27,u);
    let alpha = smoothstep(0.0,0.08,u)*(1.0-smoothstep(0.48,0.96,u));
    let height = 0.93*exp(-sq((u-0.13)/0.21))+0.21;
    let gold = mix(butter,vec3f(1.0,0.51,0.11),0.47+0.43*cos(seed));
    var rgb = vec3f(0);
    // Each petal opens on its own tilted plane around the impact normal.
    for (var i=0;i<6;i++) {
        let a = f32(i)*fxTau/6.0+seed+u*0.45;
        let axis = normalize(radial(a,size,height));
        let width = radial(a+1.570796,1.0,0);
        let normal = cross(axis,width);
        let z = fxPlane(o,d,normal,0.0);
        if (z<=0.0) {continue;}
        let p = o+d*z;
        let v = dot(p,axis)/size;
        let x = abs(dot(p,width))/size;
        let curve = 0.86*v*(1.0-v)-x;
        let outline = exp(-sq(curve/0.061));
        let film = smoothstep(-0.028,0.051,curve);
        let mid = vein(v,x);
        rgb=max(rgb,mix(turquoise,gold,clamp(v,0.0,1.0))*(0.37*film+0.79*outline+mid));
    }
    let star = fxStar(o,d,0.065+0.024*sin(seed));
    return (rgb+gold*star)*alpha;
}

fn vein(v: f32,x: f32) -> f32 {
    return 0.32*exp(-sq(x/0.044))*smoothstep(0.0,0.57,v)*(1.0-smoothstep(0.57,0.92,v));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let floorZ = fxPlane(eye,rd,vec3f(0,1,0),-2.43);
    let floorP = eye+floorZ*rd;
    var rgb = studio(rd);
    if (floorZ>0.0) {
        let r = length(floorP.xz);
        let moss = fbm(floorP.xz*5.61);
        rgb += forest*(0.21+0.66*moss)*exp(-sq(r/3.35));
    }
    for (var i=0;i<16;i++) {
        let j = f32(i);
        let seed = hash21(vec2f(j,13.1));
        let phase = fract(time*0.54+j*0.38197);
        let targetPoint = well(j);
        let age = (phase-0.44)/0.56;
        let hue = mix(turquoise,butter,seed*0.48);
        if (phase<0.69) {
            let v = (0.44-phase)/0.44;
            let span = 0.33+0.25*seed;
            var last = rain(targetPoint,max(0.0,v));
            var glow = vec3f(0);
            for (var k=1;k<=15;k++) {
                let h = f32(k)/15.0;
                let u = v+span*h;
                if (u<0.0 || u>1.0) {continue;}
                let p = rain(targetPoint,u);
                let line = fxTrail(eye,rd,last,p);
                let tint = mix(hue,turquoise,h);
                let fade = 1.0-smoothstep(0.71,1.0,u);
                glow=max(glow,tint*fxGlow(line.x,0.077-0.057*h)*(1.0-h)*fade);
                last=p;
            }
            rgb += glow;
            if (v>0.0) {
                let offset = rain(targetPoint,v)-eye;
                rgb += hue*fxStar(offset,rd,0.085)*(1.0-smoothstep(0.74,1.0,v));
            }
        }
        if (age>0.0) {
            rgb += bloom(eye-targetPoint,rd,age,j*1.27);
            let r = length((floorP-targetPoint).xz);
            let pulse = sin(3.14159*age);
            if (floorZ>0.0) {
                rgb += hue*(fxGlow(r-1.46*age,0.033)*0.52+exp(-sq(r/0.72))*0.28)*pulse;
            }
            for (var k=0;k<5;k++) {
                let f = f32(k);
                let u = clamp(age*1.67,0.0,1.0);
                let splash = targetPoint+radial(f*1.257+seed,1.05*u,3.86*u*(1.0-u));
                rgb += butter*fxGlow(fxRay(splash-eye,rd),0.034)*sin(3.14159*u);
            }
        }
    }
    for (var i=0;i<23;i++) {
        let j = f32(i);
        let u = fract(time*0.31+j*0.7121);
        let pos = radial(j*2.39+u*0.86,2.16+0.64*cos(j),u*5.82-2.09);
        let width = 0.071+0.072*hash21(vec2f(j,3.72));
        let x = radial(j+time,width,0.0);
        let y = vec3f(0,width,0);
        let mark = min(fxTrail(eye,rd,pos-x,pos+x).x,fxTrail(eye,rd,pos-y,pos+y).x);
        rgb += butter*fxGlow(mark,0.028)*sin(3.14159*u);
    }
    for (var i=0;i<83;i++) {
        let j = f32(i);
        let u = fract(time*0.68+j*0.5284);
        let hit = radial(j*2.397,0.55+2.75*hash21(vec2f(j,47)),-2.45);
        let a = rain(hit,1.0-u);
        let b = rain(hit,1.033-u);
        let line = fxTrail(eye,rd,a,b);
        rgb += turquoise*fxGlow(line.x,0.013)*sin(3.14159*u)*0.53;
    }
    return rgb;
}
