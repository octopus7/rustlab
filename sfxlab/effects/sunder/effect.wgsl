fn platePoint(p: vec3f, split: f32, signX: f32) -> vec3f {
    let q=p-vec3f(signX*split*0.102,signX*split*0.042,0);
    let a=fxRotate(0.225*split*signX)*q.xy;
    let b=fxRotate(-0.25*split*signX)*vec2f(a.x,q.z);
    return vec3f(b.x,a.y,b.y+1.12*b.x*b.x-0.033);
}

fn fracture(y: f32) -> f32 {
    return 0.054*(abs(fract(5.75*y+0.39)-0.5)-0.25)
         + 0.082*(abs(fract(3.38*y+0.22)-0.5)-0.25)+0.10*y;
}

fn contour(q: vec2f) -> f32 {
    let horizontal=abs(q.x);
    let top=q.y-0.225+0.33*horizontal;
    let lip=horizontal-0.228;
    let arc=(length(vec2f(horizontal+0.105,min(0.0,q.y-0.034)))-0.334);
    return max(max(lip,top),arc);
}

fn halfPlate(p: vec3f, split: f32, side: f32) -> vec2f {
    let q=platePoint(p,split,side);
    let rim=contour(q.xy);
    let fault=-side*(q.x-fracture(q.y))+0.002*split;
    let edge=max(rim,abs(q.z)-0.024);
    let metal=max(abs(rim+0.013)-0.014,abs(q.z)-0.032)-0.003;
    let boss=max(length(q.xy)-0.070,abs(q.z)-0.044)-0.005;
    var hit=vec2f(edge,1);
    if metal<hit.x {hit=vec2f(metal,2);}
    if boss<hit.x {hit=vec2f(boss,3);}
    if fault>hit.x {hit=vec2f(fault,4);}
    return hit;
}

fn crest(p: vec3f, split: f32) -> vec2f {
    let a=halfPlate(p,split,1.0);
    let b=halfPlate(p,split,-1.0);
    return select(a,vec2f(b.x,-b.y),b.x<a.x);
}

fn crestRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time/3.12);
    let hitTime=age-0.394;
    let open=smoothstep(0.362,0.485,age)*(1.0-smoothstep(0.68,0.97,age));
    let split=open*(0.9+0.10*cos(66.0*hitTime)); 
    let tilt=fxRotate(-0.054+0.28*cos(time*1.54)+0.07*open*sin(143.0*age));
    let a=tilt*ro.xz;
    let b=tilt*rd.xz;
    let o=vec3f(a.x,ro.y-0.312,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(0.98,0.61,0.22);
    let heat=vec3f(1.0,0.094,0.018);
    let steel=vec3f(0.52,0.65,0.76);
    var color=fxFloor(ro,rd,heat*open*0.21+steel*0.034,0.37);
    let range=boxRange(o,d,vec3f(-0.47,-0.41,-0.18),vec3f(0.47,0.41,0.18));
    var t=range.x;
    var stop=7.0;
    for(var i=0;i<86 && t<range.y;i++){
        let p=o+d*t;
        let h=crest(p,split);
        if h.x<0.00039 {
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*crest(p+e.xyy,split).x+e.yyx*crest(p+e.yyx,split).x
                 +e.yxy*crest(p+e.yxy,split).x+e.xxx*crest(p+e.xxx,split).x);
            stop=t;
            let q=platePoint(p,split,sign(h.y));
            let grain=0.72+0.35*noise3(q*195.0);
            let typeId=abs(h.y);
            color=fxBrass(n,d,steel)*grain;
            if typeId==1 {
                let band=abs(abs(q.x)-0.064-0.55*q.y);
                let divider=abs(abs(q.y+0.034)-0.67*abs(q.x));
                let line=abs(contour(q.xy)+0.047);
                let crestTint=select(vec3f(0.022,0.147,0.33),vec3f(0.093,0.36,0.50),band<0.040);
                color=fxBrass(n,d,crestTint)*grain+crestTint*0.19;
                if line<0.0026 || divider<0.006 {color=fxBrass(n,d,gold);}
            }
            if typeId==2 {
                let stripe=abs(contour(q.xy)+0.012);
                color=mix(color,fxBrass(n,d,gold),1.0-smoothstep(0.003,0.005,stripe));
            }
            if typeId==3 {
                let rays=fxFold(q.xy,8.0);
                let star=abs(rays.y)+0.50*rays.x;
                color=fxBrass(n,d,gold*select(0.64,1.3,star<0.032));
            }
            let scar=abs(q.x-fracture(q.y));
            let burn=exp(-23.0*max(0.0,age-0.47))*smoothstep(0.14,0.37,age);
            if typeId==4 {
                let vein=noise3(p*119.0+vec3f(0,time*1.67,0));
                let hot=smoothstep(0.37,0.83,vein);
                color=mix(heat*0.40,gold,hot)+burn*gold;
                color+=heat*(0.23+0.36*grain);
            } else {
                color+=heat*fxGlow(scar,0.007)*(0.58*open+burn);
            }
            break;
        }
        t+=0.67*h.x;
    }
    if hitTime>0.0 && hitTime<0.56 {
        let u=hitTime/0.56;
        for(var i=0;i<99;i++){
            let f=f32(i);
            let seed=hash21(vec2f(f,7));
            let y=hash21(vec2f(f,89.1))-0.5;
            let origin=vec3f(fracture(y*0.39),y*0.39,0.047);
            let spread=fxPolar(f*2.4);
            let velocity=vec3f(spread.x*0.54,0.15+spread.y*0.44,sin(f*13.0)*0.46)*(0.54+0.51*seed);
            let head=origin+velocity*u-vec3f(0,0.65*u*u,0);
            if head.y< -0.307 {continue;}
            let trail=fxTrail(o,d,head,head-(velocity-vec3f(0,1.3*u,0))*0.08);
            if trail.z<stop && trail.x<0.05 {
                let amount=sin(3.14159*sqrt(u))*(1.0-trail.y);
                color+=mix(heat,gold,seed)*fxGlow(trail.x,0.0018+0.0022*seed)*amount;
            }
        }
        color+=gold*fxStar(vec3f(0.0,0.0,0.051)-o,d,0.021)*exp(-u*6.0);
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (crestRay(ro, normalize(rd + diagonal), time)
                + crestRay(ro, normalize(rd - diagonal), time));
}
