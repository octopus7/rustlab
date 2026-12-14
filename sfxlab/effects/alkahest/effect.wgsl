fn keyway(p: vec3f) -> f32 {
    let ring=length(vec2f(p.x,p.y+0.036))-0.038;
    let stem=max(abs(p.y+0.096)-0.047,abs(p.x)-0.019+0.19*(p.y+0.096));
    return min(ring,stem);
}

fn lock(p: vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.y,abs(p.z));
    let body=max(fxBox(q-vec3f(0,-0.078,0),vec3f(0.171,0.105,0.067))-0.021,-keyway(p));
    let shackle=length(vec2f(length(vec2f(q.x,max(0.0,q.y-0.151)))-0.113,q.z))-0.028;
    let stud=length(vec3f(q.x-0.152,abs(q.y+0.078)-0.085,q.z-0.088))-0.012;
    let trim=length(vec2f(length(q.xy+vec2f(0,0.076))-0.097,q.z-0.088))-0.005;
    let edge=length(vec2f(q.x-0.139,q.z-0.082))-0.009;
    let bands=min(stud,min(trim,max(edge,abs(q.y+0.078)-0.097)));
    var hit=vec2f(body,1);
    let arc=max(shackle,0.018-q.y);
    if arc<hit.x {hit=vec2f(arc,2);}
    if bands<hit.x {hit=vec2f(bands,3);}
    return hit;
}

fn etchHeight(p: vec3f,t: f32) -> f32 {
    let depth=0.039+0.30*sin(1.4*t-3.39);
    return depth+0.083*(fbm3(vec3f(p.xz*22.0,t*1.77))-0.5)+0.079*sin(p.x*13.0+t*1.3);
}

fn dissolveLock(p: vec3f,t: f32) -> vec2f {
    let relief=lock(p);
    let etch=p.y-etchHeight(p,t);
    return vec2f(max(relief.x,-etch*0.47),relief.y);
}

fn melt(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.51*sin(t*1.33));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let lift=0.353+0.014*cos(t*2.28);
    let o=vec3f(a.x,ro.y-lift,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let aqua=vec3f(0.13,1.0,0.71);
    let tint=vec3f(0.043,0.44,0.31);
    let gold=vec3f(0.91,0.51,0.12);
    let box=boxRange(o,d,vec3f(-0.227,-0.22,-0.11),vec3f(0.227,0.325,0.11));
    var s=box.x;
    var limit=8.0;
    var color=fxFloor(ro,rd,tint*0.39,0.38);
    let plane=fxPlane(o,d,vec3f(0,1,0),-lift);
    let base=o+d*plane;
    if plane>0.0 {
        let q=base.xz;
        let r=length(q)+(fbm3(base*14.0+vec3f(0,t*0.63,0))-0.5)*0.114;
        let caustic=pow(0.5+0.5*cos(151.0*r-8.3*t),3.0);
        color+=aqua*(0.51*fxGlow(r-0.291,0.0035)+0.29*caustic*(1.0-smoothstep(0.269,0.296,r)));
    }
    for(var i=0;i<107 && s<box.y;i++){
        let p=o+d*s;
        let h=dissolveLock(p,t);
        if h.x<0.00037 {
            limit=s;
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*dissolveLock(p+e.xyy,t).x+e.yyx*dissolveLock(p+e.yyx,t).x
                +e.yxy*dissolveLock(p+e.yxy,t).x+e.xxx*dissolveLock(p+e.xxx,t).x);
            let wear=noise3(p*152.0)*0.23+0.84;
            let steel=vec3f(0.41,0.49,0.57);
            let material=select(select(gold,steel,h.y>1.5),vec3f(0.16,0.09,0.076),h.y>2.5);
            color=fxBrass(n,d,material)*wear;
            if h.y<1.5 {
                let mark=abs(keyway(p)-0.012);
                let sun=fxFold(p.xy+vec2f(0,0.078),18.0);
                let dash=abs(sun.y)+max(0.0,abs(sun.x-0.084)-0.008);
                color*=1.0-0.74*(1.0-smoothstep(0.0012,0.0026,min(mark,dash)));
            }
            let seam=p.y-etchHeight(p,t);
            color=mix(aqua,color,smoothstep(0.0,0.034,seam));
            color+=aqua*fxGlow(seam,0.007);
            break;
        }
        s+=h.x*0.83;
    }
    let vapour=boxRange(o,d,vec3f(-0.36,-lift,-0.36),vec3f(0.36,0.273,0.36));
    let thickness=min(limit,vapour.y)-vapour.x;
    if thickness>0.0 {
        var haze=0.0;
        for(var i=0;i<37;i++) {
            let v=o+d*(vapour.x+thickness*(f32(i)+0.5)/37.0);
            let y=v.y+lift;
            let flow=vec3f(v.x*13.0,v.y*8.0-2.7*t,v.z*13.0);
            let bend=vec2f(noise3(flow+3.6),noise3(flow.zxy+7.4))-0.5;
            let cloud=smoothstep(0.38,0.71,fbm3(flow*1.58+vec3f(bend,0.0)));
            let shape=length(v.xz+bend*(0.042+0.39*y));
            let fade=exp(-9.7*y)*(1.0-smoothstep(0.09,0.312,shape));
            haze+=cloud*fade*thickness/37.0;
        }
        color+=aqua*haze*1.94;
    }
    for(var i=0;i<84;i++){
        let f=f32(i);
        let seed=hash21(vec2f(43.1*f,13.4));
        let phase=fract(t*(1.59+seed)+f*0.618);
        let x=seed*0.37-0.185;
        let z=0.151*(hash21(vec2f(f*82.1,2.57))-0.5);
        let origin=vec3f(x,0,z);
        let y=etchHeight(origin,t-phase/(1.59+seed));
        let start=vec3f(x,y,z);
        let taste=1.0-smoothstep(0.0,0.034,lock(start).x);
        let fall=phase*phase;
        let p=start+vec3f(0.026*sin(14.0*f)*phase,-(y+lift)*fall,0.045*cos(f)*phase);
        let trail=fxTrail(o,d,p,p+vec3f(0,0.017+0.069*phase,0));
        if trail.z<limit {
            let drip=fxGlow(trail.x,0.0046)*(1.0-trail.y);
            color+=aqua*taste*drip*(1.0-smoothstep(0.84,1.0,phase));
        }
        if plane>0.0 && plane<limit && phase>0.78 {
            let r=length(base.xz-p.xz);
            color+=aqua*taste*fxGlow(r-0.14*(phase-0.78),0.0023);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(melt(ro,normalize(rd+shift),time)+melt(ro,normalize(rd-shift),time));
}
