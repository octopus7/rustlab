// The seven pitches share the same bridge but each has its own pluck and
// decay. The string curve is sampled in space so it also works from above.
const brass = vec3f(1.0,0.60,0.17);
const aqua = vec3f(0.19,0.93,0.99);

fn lyre(p: vec3f) -> vec2f {
    let y=clamp((p.y+0.18)/0.466,0.0,1.0);
    let curve=0.16+0.115*sin(y*2.83)+0.026*sin(y*6.28+0.24);
    let radius=0.042-0.023*y;
    let u=vec3f(abs(p.x)-curve,p.y,p.z);
    let arm=max(length(u.xz)-radius,abs(p.y-0.053)-0.233)*0.59;
    let heel=length(vec3f(p.x*0.51,p.y+0.177,p.z*1.06))-0.109;
    var shape=vec2f(min(arm,heel),1);
    let wire=max(length(vec2f(abs(u.x)-radius*0.43,abs(u.z)-radius*0.83))-0.004,abs(p.y-0.05)-0.231);
    let corner=length(vec3f(abs(p.x)-0.208,p.y-0.284,p.z))-0.039;
    let beam=length(p.yz-vec2f(0.227,0.0))-0.015;
    let pegs=fxBox(vec3f(p.x-0.054*clamp(round(p.x/0.054),-3.0,3.0),p.y-0.225,p.z),vec3f(0.005,0.019,0.026))-0.003;
    let pedestal=fxBox(p-vec3f(0,-0.268,0),vec3f(0.091,0.008,0.06))-0.008;
    let mount=fxRod(vec3f(p.x,p.y,abs(p.z)),vec3f(-0.127,-0.154,0.10),vec3f(0.127,-0.154,0.10))-0.009;
    let rim=min(length(vec2f(length(p.xy-vec2f(0,-0.201))-0.046,abs(p.z)-0.092))-0.007,mount);
    let metal=min(min(corner,min(rim,pedestal)),min(0.6*wire,min(max(beam,abs(p.x)-0.251),pegs)));
    if metal<shape.x {shape=vec2f(metal,2);}
    let cameo=length(vec3f(p.x,p.y+0.201,abs(p.z)-0.086))-0.044;
    let jewel=length(vec3f(abs(p.x)-0.208,p.y-0.284,abs(p.z)-0.031))-0.023;
    if min(cameo,jewel)<shape.x {shape=vec2f(min(cameo,jewel),3);}
    return shape;
}

fn arpeggio(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let orbit=fxRotate(0.39*sin(time*0.82));
    let center=ro-fxCenter-vec3f(0,0.009*sin(time*2.31),0);
    let u=orbit*center.xz;
    let v=orbit*rd.xz;
    let o=vec3f(u.x,center.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let span=boxRange(o,d,vec3f(-0.36,-0.31,-0.15),vec3f(0.36,0.35,0.15));
    var t=span.x;
    var limit=10.0;
    var color=fxFloor(ro,rd,vec3f(0.09,0.035,0.014),0.34);
    for(var i=0;i<84 && t<span.y;i++) {
        let p=o+d*t;
        let dist=lyre(p);
        if dist.x<0.00036 {
            let e=vec2f(0.00045,-0.00045);
            let n=normalize(e.xyy*lyre(p+e.xyy).x + e.yyx*lyre(p+e.yyx).x
                        + e.yxy*lyre(p+e.yxy).x + e.xxx*lyre(p+e.xxx).x);
            let light=max(dot(n,normalize(vec3f(-0.5,0.8,0.48))),0.0);
            let grain=noise3(p*vec3f(150.0,17.0,92.0));
            let wood=vec3f(0.32,0.086,0.045)*(0.39+0.74*grain)*(0.45+light);
            color=wood+0.28*fxBrass(n,d,vec3f(0.28,0.041,0.025));
            if p.y< -0.099 && abs(p.z)>0.045 {
                let q=p.xy-vec2f(0,-0.202);
                let ray=fxFold(q,24.0);
                let line=abs(ray.y)+abs(ray.x-0.077)*0.090;
                color+=brass*fxGlow(line,0.0021)*0.8;
            }
            if dist.y>1.5 {color=fxBrass(n,d,brass);}
            if dist.y>2.5 {color=fxBrass(n,d,aqua)*0.82+aqua*0.38;}
            limit=t;
            break;
        }
        t+=dist.x*0.88;
    }
    for(var i=0;i<7;i++){
        let k=f32(i);
        let x=k-3.0;
        let phase=fract(time*0.437-k*0.142857);
        let amp=smoothstep(0.0,0.021,phase)*exp(-phase*6.9);
        let tint=mix(vec3f(0.25,0.88,1.0),vec3f(0.96,0.28,0.61),k/6.0);
        let p0=vec3f(x*0.039,-0.148,0.105);
        let p1=vec3f(x*0.054,0.223,0.028);
        var previous=p0;
        var minDist=999.0;
        for(var j=1;j<=12;j++) {
            let h=f32(j)/12.0;
            let wobble=sin(3.14159*h)*sin(116.0*phase+1.58*k)*amp*0.013;
            let point=mix(p0,p1,h)+vec3f(wobble,0,0.6*wobble);
            let trail=fxTrail(o,d,previous,point);
            previous=point;
            if trail.z<limit && trail.x<minDist {minDist=trail.x;}
        }
        color+=brass*0.68*fxGlow(minDist,0.00155);
        color+=tint*amp*(1.29*fxGlow(minDist,0.004)+0.35*fxGlow(minDist,0.017));
        if phase<0.46 {
            let pos=mix(p0,p1,clamp(2.5*phase,0.0,1.0))-o;
            if dot(pos,d)<limit {color+=tint*fxStar(pos,d,0.008)*(1.0-smoothstep(0.35,0.46,phase));}
        }
        let pos=vec3f(x*0.054+sin(k+phase*6.0)*0.038,0.22+phase*0.168,0.028+phase*0.16)-o;
        if dot(pos,d)<limit {color+=tint*fxStar(pos,d,0.004)*sin(3.14159*phase);}
    }
    // Amber dust ejected from each vibrating string at its own onset.
    for (var j=0; j<44; j++) {
        let k=f32(j);
        let seed=hash21(vec2f(k,3.95));
        let age=fract(time*(0.39+0.08*seed)+k*0.618034);
        let angle=1.7*k+age*3.28;
        let drift=fxPolar(angle)*(0.21+seed*0.15);
        let p=vec3f(drift.x,-0.195+0.564*age,drift.y)-o;
        if dot(p,d)<limit {
            let damp=sin(3.14159*age);
            color+=brass*damp*damp*fxGlow(fxRay(p,d),0.00145+seed*0.00154);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(arpeggio(ro,normalize(rd+0.23*(du+dv)),time)
             + arpeggio(ro,normalize(rd-0.23*(du+dv)),time));
}
