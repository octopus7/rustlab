fn device(p: vec3f) -> vec2f {
    let radial=length(p.xy);
    let body=max(radial-0.151,abs(p.z)-0.021)-0.008;
    let lip=length(vec2f(radial-0.162,abs(p.z)-0.026))-0.008;
    let edge=length(vec2f(radial-0.169,p.z))-0.009;
    let crown=length(vec2f(length(p.xy-vec2f(0,0.189))-0.028,p.z))-0.008;
    let seal=length(vec3f(p.xy,abs(p.z)-0.026))-0.022;
    let ornament=min(min(lip,edge),crown);
    let ridge=fxFold(p.xy,18.0);
    let pearl=length(vec3f(ridge.x-0.171,ridge.y,p.z))-0.012;
    var hit=vec2f(body,1.0);
    if ornament<hit.x {hit=vec2f(ornament,2);}
    if seal<hit.x {hit=vec2f(seal,3);}
    if pearl<hit.x {hit=vec2f(pearl,4);}
    return hit;
}

fn swing(t: f32) -> f32 {
    // A small third harmonic slows the bob at its turning points.
    return 0.49*sin(2.39*t)+0.018*sin(7.17*t);
}

fn tranceRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let pivot=vec3f(0.0,0.677,0.0);
    let turn=fxRotate(0.08-0.31*sin(1.12*time));
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let center=vec3f(u.x,ro.y,u.y)-pivot;
    let ray=vec3f(v.x,rd.y,v.y);
    let tilt=fxRotate(-swing(time));
    let o=vec3f(tilt*center.xy+vec2f(0,0.436),center.z);
    let d=vec3f(tilt*ray.xy,ray.z);
    let gold=vec3f(1.0,0.60,0.18);
    let mint=vec3f(0.13,0.98,0.82);
    let ink=vec3f(0.033,0.04,0.093);
    var color=fxFloor(ro,rd,vec3f(0.11,0.067,0.17),0.39);
    var limit=6.0;
    let box=boxRange(o,d,vec3f(-0.19,-0.19,-0.06),vec3f(0.19,0.231,0.06));
    var t=box.x;
    for(var i=0;i<60 && t<box.y;i++) {
        let p=o+d*t;
        let h=device(p);
        if h.x<0.00037 {
            limit=t;
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*device(p+e.xyy).x+e.yyx*device(p+e.yyx).x
                +e.yxy*device(p+e.yxy).x+e.xxx*device(p+e.xxx).x);
            let brass=fxBrass(n,d,gold);
            color=brass+gold*0.17;
            if h.y<1.5 {
                let a=atan2(p.y,p.x);
                let r=length(p.xy);
                let swirl=sin(156.0*r+3.0*a-7.34*time);
                let light=smoothstep(-0.29,0.29,swirl);
                let enamel=mix(mint,vec3f(0.46,0.19,0.94),smoothstep(0.028,0.131,r));
                color=mix(ink,enamel,light)*(0.69+0.17*sin(a+time*1.7))+brass*0.13;
                color+=gold*fxGlow(r-0.145,0.0022);
                let tick=fxFold(fxRotate(-time)*p.xy,36.0);
                let q=length(vec2f((tick.x-0.139)*0.43,tick.y));
                color+=gold*fxGlow(q,0.0019);
            }
            if h.y>2.5 {
                color=fxBrass(n,d,mint)+mint*select(0.41,0.18,h.y>3.5);
            }
            break;
        }
        t+=h.x*0.84;
    }
    // Interleaved elliptical links hug the suspended loop.
    for(var j=0;j<12;j++) {
        let centerLink=vec3f(0,0.216+0.0199*f32(j),0);
        let polar=fxRotate(select(-0.61,0.91,j%2==0));
        let c=polar*(o-centerLink).xz;
        let w=polar*d.xz;
        let eye=vec3f(c.x,o.y-centerLink.y,c.y);
        let direct=vec3f(w.x,d.y,w.y);
        let span=fxBall(eye,direct,0.022);
        var dist=span.x;
        for(var k=0;k<24 && dist<min(span.y,limit);k++){
            let p=eye+dist*direct;
            let edge=length(vec2f(length(vec2f(p.x,p.y*0.63))-0.009,p.z))-0.0035;
            if edge<0.00033 {
                let n=normalize(p-vec3f(normalize(vec2f(p.x,p.y*0.63))*vec2f(0.009,0.0143),0));
                color=fxBrass(n,direct,gold)+gold*0.21;
                limit=dist;
                break;
            }
            dist+=edge;
        }
    }
    for(var j=0;j<5;j++){
        let age=0.14+0.117*f32(j);
        let previous=fxRotate(swing(time-age));
        let pos=previous*vec2f(0,-0.436);
        let plane=fxPlane(center,ray,vec3f(0,0,1),-age*0.37);
        if plane<=0.0 || plane>limit {continue;}
        let hit=(center+ray*plane).xy-pos;
        let radius=length(hit);
        let glow=fxGlow(radius-0.163,0.0018);
        color+=mix(mint,vec3f(0.71,0.11,0.96),age*1.6)*glow*(1.0-age/0.72)*0.79;
    }
    // The suspension point scatters blue light along the swing arc.
    let star=vec3f(0.0,0.013,0.0)-center;
    if dot(star,ray)<limit {
        color+=mint*fxStar(star,ray,0.012);
    }
    for(var i=0;i<48;i++){
        let f=f32(i);
        let age=fract(f*0.618034+time*0.54);
        let path=fxRotate(swing(time-age*1.07));
        let offset=path*vec2f(0,-0.553-0.105*hash21(vec2f(f,0.7)));
        let s=vec3f(offset,-0.049+0.073*sin(f*1.68))-center;
        if dot(s,ray)<limit {
            color+=mix(gold,mint,age)*fxGlow(fxRay(s,ray),0.0031)*sin(age*3.14159);
        }
    }
    let glint=vec3f(fxPolar(time*2.3)*0.162,0.03*sign(o.z));
    if dot(glint-o,d)<limit+0.016 {
        color+=gold*fxStar(glint-o,d,0.009);
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(tranceRay(ro, normalize(rd+offset), time) + tranceRay(ro, normalize(rd-offset), time));
}
