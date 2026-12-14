fn vessel(p: vec3f,t: f32) -> vec2f {
    let a=fxRotate(0.446+0.098*cos(t*1.61))*(p.xy-vec2f(0,0.349));
    let q=vec3f(a,p.z);
    let r=length(q.xz);
    let pad=length(vec2f(r,max(0.0,abs(q.y-0.272)-0.039)))-0.043;
    let collar=length(vec2f(max(0.0,r-0.038),q.y-0.219))-0.017;
    let disk=length(vec2f(max(0.0,r-0.038),q.y-0.188))-0.011;
    let glass=max(abs(q.y-0.115)-0.089,r-0.023);
    let base=length(vec2f(max(0.0,r-0.017),q.y-0.048))-0.011;
    let nozzle=length(vec2f(r,max(0.0,abs(q.y-0.022)-0.018)))-0.009;
    let stem=min(min(collar,disk),min(base,nozzle));
    let dish=length(p.xz);
    let lip=length(vec2f(dish-0.227,p.y-0.128))-0.011;
    let foot=max(dish-0.143,abs(p.y-0.038)-0.009)-0.006;
    let shell=max(abs(dish-0.102-0.943*p.y)-0.005,abs(p.y-0.081)-0.041);
    let ring=length(vec2f(dish-0.155,p.y-0.053))-0.008;
    let metal=min(stem,min(min(lip,foot),min(shell,ring)));
    let pulse=fract(t*0.849+0.11);
    let wave=0.006*sin(111.0*dish-18.7*t);
    let splash=0.029*exp(-62.0*abs(dish-0.187*pulse)-1.43*pulse);
    let level=max(dish-0.102-0.943*p.y,abs(p.y-0.08)-0.031-wave-splash);
    var best=select(vec2f(metal,0),vec2f(glass,1),glass<metal);
    if pad<best.x {best=vec2f(pad,2);}
    if level<best.x {best=vec2f(level,3);}
    return best;
}

fn drip(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let cyan=vec3f(0.074,0.776,1.0);
    let magenta=vec3f(0.953,0.133,0.628);
    let silver=vec3f(0.73,0.79,0.96);
    let gold=vec3f(0.98,0.64,0.29);
    let tilt=0.446+0.098*cos(t*1.61);
    let phase=fract(t*0.849+0.11);
    var c=fxFloor(ro,rd,magenta*0.16,0.26);
    let range=boxRange(ro,rd,vec3f(-0.26,0.016,-0.26),vec3f(0.26,0.704,0.26));
    var depth=range.x;
    var cut=7.0;
    for(var i=0;i<128 && depth<range.y;i++){
        let p=ro+rd*depth;
        let h=vessel(p,t);
        if h.x<0.00034 {
            cut=depth;
            let e=vec2f(0.00073,-0.00073);
            let n=normalize(e.xyy*vessel(p+e.xyy,t).x+e.yyx*vessel(p+e.yyx,t).x
                            +e.yxy*vessel(p+e.yxy,t).x+e.xxx*vessel(p+e.xxx,t).x);
            let q=fxRotate(tilt)*(p.xy-vec2f(0,0.349));
            let r=length(p.xz);
            if h.y<0.5 {
                let trim=q.y>0.174 || p.y<0.065 || abs(p.y-0.128)<0.013;
                c=fxBrass(n,rd,select(silver,gold,trim));
                if p.y<0.13 {
                    let filigree=fxGlow(p.y-0.087-0.012*sin(12.0*atan2(p.z,p.x)),0.0023);
                    c+=magenta*0.139+gold*filigree*0.61;
                }
            } else if h.y<1.5 {
                let tick=fxGlow(sin(q.y*164.0),0.18)*smoothstep(-0.003,0.013,q.x);
                c=fxBrass(n,rd,cyan)*0.46+cyan*(0.24+0.36*smoothstep(0.0,0.053,0.184-q.y));
                c+=silver*tick;
            } else if h.y<2.5 {
                let thread=0.92+0.08*cos(q.y*547.0);
                c=vec3f(0.32,0.096,0.35)*(0.48+0.61*max(0.0,n.y))*thread+fxBrass(n,rd,magenta)*0.19;
            } else {
                let tint=mix(magenta,cyan,exp(-34.0*abs(r-0.187*phase)));
                c=fxBrass(n,rd,tint)*0.54+tint*(0.37+0.13*sin(r*84.0-12.1*t));
                c+=cyan*fxGlow(r-0.187*phase,0.0046)*0.64;
            }
            break;
        }
        depth+=h.x*0.51;
    }
    let a=clamp((phase-0.486)*1.96,0.0,1.0);
    let pos=vec3f(0,0.334-0.235*a*a,0);
    let radius=0.031*smoothstep(0.0,0.51,phase);
    let h=fxBall(ro-pos,rd,radius);
    if h.y>h.x && h.x<cut && radius>0.0004 {
        let n=normalize(ro+rd*h.x-pos);
        c=fxBrass(n,rd,cyan)+cyan*0.47;
    }
    let dist=fxRay(pos-ro,rd);
    c+=cyan*fxGlow(dist,0.037)*0.54*smoothstep(0.0,0.56,phase);
    c+=silver*fxGlow(dist-radius,0.0024)*0.67*smoothstep(0.0,0.56,phase);
    for(var i=0;i<48;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f*9.71,4.71));
        let u=fract(t*(0.47+0.39*seed)+f*0.613);
        let side=fxPolar(4.719*f+t*0.51)*(0.073+0.143*seed);
        let q=vec3f(side.x,0.114+u*(0.109+0.24*seed),side.y);
        let delta=q-ro;
        if dot(delta,rd)>cut {continue;}
        let tint=mix(magenta,cyan,seed);
        c+=tint*fxGlow(fxRay(delta,rd)-0.009*seed,0.00134)*sin(3.14159*u);
        if i%3==0 {c+=silver*fxStar(delta,rd,0.0021)*sin(3.14159*u);}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.232;
    return 0.5*(drip(ro,normalize(rd+delta),time)+drip(ro,normalize(rd-delta),time));
}
