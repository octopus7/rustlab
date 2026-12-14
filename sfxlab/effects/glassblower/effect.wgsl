fn silica(p: vec3f, r: f32, t: f32) -> vec2f {
    let h=length(p.yz);
    let axis=atan2(p.z,p.y);
    let whirl=axis+6.4*p.x+3.4*t;
    let glass=length(vec2f((p.x-r+0.08)*0.88,h))-r*(1.0+0.023*cos(8.0*whirl)*smoothstep(0.01,0.082,h));
    let throat=length(vec2f(max(0.0,abs(p.x+0.089)-0.052),h))-0.031;
    let blend=max(0.0,1.0-abs(glass-throat)/0.061);
    let bulb=min(glass,throat)-0.01525*blend*blend;
    var barrel=length(vec2f(max(abs(p.x+0.244)-0.125,0.0),h))-0.015;
    let cuff=length(vec2f(max(0.0,abs(p.x+0.155)-0.021),h))-0.0355;
    let handle=length(vec2f(max(0.0,abs(p.x+0.311)-0.06),h))-0.025;
    let bands=length(vec2f(abs(p.x+0.311)-0.054,h-0.023))-0.008;
    let bead=length(vec2f(abs(p.x+0.155)-0.022,h-0.035))-0.005;
    barrel=min(barrel,min(cuff,min(handle,min(bands,bead))));
    return select(vec2f(barrel,0.0),vec2f(bulb,1.0),bulb<barrel);
}

fn blow(ro: vec3f, rd: vec3f,t: f32) -> vec3f {
    let phase=0.5+0.5*sin(1.75*t-2.43);
    let r=0.105+0.092*phase;
    let tilt=fxRotate(0.45+0.085*cos(1.68*t));
    let turn=fxRotate(0.46*sin(0.8*t));
    let o2=turn*ro.xz;
    let d2=turn*rd.xz;
    let o=vec3f(tilt*vec2f(o2.x,ro.y-0.373),o2.y);
    let d=vec3f(tilt*vec2f(d2.x,rd.y),d2.y);
    let heat=vec3f(1.0,0.282,0.042);
    let jade=vec3f(0.05,0.63,0.84);
    var c=fxFloor(ro,rd,heat*0.14,0.32);
    let bounds=vec3f(0.414,0.214,0.214);
    let range=boxRange(o,d,-bounds,bounds);
    var depth=range.x;
    var stop=7.0;
    for(var i=0;i<86 && depth<range.y;i++){
        let p=o+d*depth;
        let h=silica(p,r,t);
        if h.x<0.00037 {
            stop=depth;
            let e=vec2f(0.00075,-0.00075);
            let n=normalize(e.xyy*silica(p+e.xyy,r,t).x+e.yyx*silica(p+e.yyx,r,t).x
                            +e.yxy*silica(p+e.yxy,r,t).x+e.xxx*silica(p+e.xxx,r,t).x);
            let alpha=atan2(p.z,p.y);
            let glow=exp(-18.0*abs(p.x+0.103));
            if h.y<0.5 {
                var brass=vec3f(0.86,0.50,0.19);
                if abs(p.x+0.311)<0.045 {
                    brass=vec3f(0.18,0.11,0.06)*(1.0+0.65*cos(400.0*p.x-alpha*2.0));
                }
                c=fxBrass(n,d,brass)+heat*glow*0.56;
            } else {
                let whirl=alpha+6.4*p.x+3.4*t;
                let band=sin(4.0*whirl);
                let wire=(fxGlow(band-0.43,0.086)+fxGlow(band+0.43,0.086))*smoothstep(0.008,0.046,length(p.yz));
                let f=1.0-clamp(-dot(n,d),0.0,1.0);
                let refraction=reflect(d,n);
                let hot=1.0-smoothstep(-0.092,0.19,p.x-0.123*(1.0-phase)+0.016*band*smoothstep(0.0,0.066,length(p.yz)));
                let tint=mix(jade,heat,hot);
                c=fxBrass(n,d,tint)*0.59+tint*(0.21+hot*0.51+0.68*f*f);
                c+=mix(vec3f(0.91,0.94,1),vec3f(1.0,0.82,0.27),hot)*(wire*0.34+glow*0.53);
                c+=vec3f(1.0,0.97,0.83)*pow(max(dot(normalize(vec3f(-0.8,0.62,0.41)),refraction),0.0),54.0);
                c+=0.35*vec3f(0.66,0.76,0.92)*exp(-52.0*abs(refraction.y-0.52));
            }
            break;
        }
        depth+=max(h.x*0.70,0.0001);
    }
    let ember=vec3f(-0.086,0,0);
    c+=heat*fxGlow(fxRay(ember-o,d),0.079)*0.39;
    for(var i=0;i<47;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f*12.96,4.56));
        let a=fract(t*(0.47+0.6*seed)+f*0.61617);
        let angle=fxPolar(f*2.4+a*1.31);
        let p=ember+vec3f(-0.006+0.31*seed*a,angle*(0.052+a*0.232))+vec3f(-0.121,0.13,0.0)*a;
        if dot(p-o,d)>stop {continue;}
        let tail=fxTrail(o,d,p,p-vec3f(-0.018,angle*0.013));
        c+=heat*fxGlow(tail.x,0.0017)*(1.0-tail.y)*sin(3.14159*a)*0.8;
        c+=vec3f(1.0,0.68,0.25)*fxStar(p-o,d,0.0017+0.0014*seed)*sin(3.14159*a);
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.232;
    return 0.5*(blow(ro,normalize(rd+delta),time)+blow(ro,normalize(rd-delta),time));
}
