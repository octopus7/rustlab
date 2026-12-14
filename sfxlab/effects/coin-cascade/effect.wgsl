// The fluted leather pouch narrows at the drawstring.
fn purse(p: vec3f) -> vec2f {
    let r=length(p.xz);
    let h=p.y;
    let a=atan2(p.z,p.x);
    let fold=cos(13.0*a+0.28*sin(28.0*h));
    let width=0.151 - 0.077*smoothstep(0.111,0.221,h)+0.041*smoothstep(0.227,0.287,h);
    let radius=width+0.012*fold*smoothstep(0.03,0.27,h);
    let rim=0.287+0.005*cos(6.0*a)+0.008*sin(9.0*a);
    let side=max(r-radius+0.028*(1.0-smoothstep(0.0,0.041,h)),max(-h,h-rim));
    let inside=max(0.24-h,r-radius+0.019);
    let bag=max(side,-inside)*0.54;
    let rope=length(vec2f(r-0.083,abs(h-0.22)-0.008))-0.01;
    let knot=length(p-vec3f(0.012,0.217,0.095))-0.024;
    let braid=min(fxRod(p,vec3f(0.012,0.217,0.095),vec3f(-0.041,0.136,0.151)),
                  fxRod(p,vec3f(0.012,0.217,0.095),vec3f(0.05,0.113,0.161)))-0.007;
    let thread=min(knot,min(rope,braid));
    let tips=min(length(p-vec3f(-0.041,0.136,0.151)),length(p-vec3f(0.050,0.113,0.161)))-0.015;
    if tips<min(thread,bag) {return vec2f(tips,3.0);}
    return select(vec2f(bag,1.0),vec2f(thread,2.0),thread<bag);
}

fn coinColor(q: vec3f, normal: vec3f, axis: vec3f, d: vec3f) -> vec3f {
    let gold=vec3f(1.0,0.64,0.146);
    if abs(q.z)<0.136 {
        let grooves=cos(44.0*atan2(q.y,q.x));
        return (fxBrass(normal,d,gold)+gold*0.15)*(0.66+0.29*grooves);
    }
    let polar=fxFold(q.xy,8.0);
    let r=length(q.xy);
    let sun=polar.x*0.46+abs(polar.y)-0.31;
    let ring=min(abs(r-0.79),abs(r-0.94));
    let ornament=min(abs(sun),abs(r-0.28));
    let stamp=smoothstep(-0.02,0.032,sun);
    let engraved=1.0-smoothstep(0.0,0.07,ornament);
    let bevel=smoothstep(0.864,1.0,r);
    let n=normalize(normal+axis*bevel*0.53);
    let metal=fxBrass(n,d,gold);
    return metal*(0.8+0.16*stamp-0.56*engraved)+gold*0.24+vec3f(1.0,0.91,0.47)*(0.47*fxGlow(ring,0.024)+0.22*bevel);
}

fn shower(ro: vec3f, rd: vec3f,time: f32) -> vec3f {
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0);
    let tile=(ro+rd*ground).xz;
    let shadow=1.0-0.85*exp(-42.0*max(0.0,length(tile)-0.143));
    var color=fxFloor(ro,rd,vec3f(0.27,0.14,0.052),0.36)*shadow;
    var nearest=8.0;
    let bounds=boxRange(ro,rd,vec3f(-0.19,0,-0.19),vec3f(0.19,0.314,0.19));
    var t=bounds.x;
    let gold=vec3f(1.0,0.64,0.13);
    for(var i=0;i<88 && t<bounds.y;i++){
        let p=ro+t*rd;
        let m=purse(p);
        if m.x<0.00036 {
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*purse(p+e.xyy).x+e.yyx*purse(p+e.yyx).x+
                    e.yxy*purse(p+e.yxy).x+e.xxx*purse(p+e.xxx).x);
            let spec=pow(1.0-clamp(-dot(n,rd),0.0,1.0),3.0);
            let lambert=max(0.0,dot(n,normalize(vec3f(0.67,0.85,0.55))));
            let grain=noise3(p*225.0);
            color=vec3f(0.44,0.059,0.27)*(0.41+lambert)*(0.80+grain*0.28)+vec3f(0.69,0.17,0.54)*spec;
            let pattern=abs(p.y-0.093-0.017*abs(sin(atan2(p.x,p.z)*8.0)));
            let scallop=abs(p.y-0.079+0.017*abs(sin(atan2(p.x,p.z)*8.0)));
            let stars=fxFold(p.xz,16.0);
            let bead=abs(p.y-0.086)+abs(stars.y)*0.72;
            color+=gold*(1.0-smoothstep(0.001,0.0028,min(pattern,scallop)))*0.74;
            color+=gold*fxGlow(bead,0.004)*0.91;
            if p.y>0.253 {
                let a=atan2(p.z,p.x);
                let rim=0.287+0.005*cos(6.0*a)+0.008*sin(9.0*a);
                color+=gold*fxGlow(p.y-rim+0.006,0.0018)*0.76;
            }
            if m.y>1.5 {color=gold*(0.23+lambert*0.65+0.24*grain);}
            if m.y>2.5 {color=fxBrass(n,rd,gold)+gold*0.24;}
            if p.y>0.235 {
                let radius=length(p.xz);
                color+=gold*exp(-pow(radius*10.9,4.0))*1.13;
            }
            nearest=t;
            break;
        }
        t+=m.x*0.86;
    }
    var flares=vec3f(0);
    // Each launch follows a parabola with the same acceleration. After
    // impact, a short second arc loses height and the stamped coin dissolves.
    for(var j=0;j<19;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,11.16));
        let phase=time*0.55+k*0.618034;
        let age=fract(phase);
        let angle=k*2.39996+floor(phase)*0.36;
        let dir=fxPolar(angle);
        let impact=0.78;
        let v=min(age/impact,1.0);
        let bounce=max(0.0,(age-impact)/(1.0-impact));
        let radius=(0.033+0.014*seed)*(1.0-smoothstep(0.84,1.0,age));
        if radius<0.00023 {continue;}
        let horizon=0.30+0.078*seed;
        let xy=dir*(age*horizon+0.01);
        let h=0.245*(1.0-v)+radius+(1.56+0.41*seed)*v*(1.0-v)+0.32*bounce*(1.0-bounce);
        let c=vec3f(xy.x,h,xy.y);
        let delta=c-ro;
        if ground>0.0 && ground<nearest {
            let r=length(tile-xy);
            let strength=exp(-18.0*h);
            color*=1.0-0.78*strength*exp(-420.0*r*r);
            color+=gold*0.29*fxGlow(r-bounce*0.071,0.0027)*sin(3.14159*bounce);
        }
        let along=dot(delta,rd);
        if along>nearest+radius || fxRay(delta,rd)>radius*1.54 {continue;}
        let xSpin=fxRotate(age*(7.0+seed*16.0)+k);
        let ySpin=fxRotate(angle+1.19*cos(7.0*age));
        let u=ySpin*(-delta).xz;
        let w=ySpin*rd.xz;
        let o=vec3f(u.x,xSpin*vec2f(-delta.y,u.y))/radius;
        let d=vec3f(w.x,xSpin*vec2f(rd.y,w.y));
        // Intersect a thin cylinder by clipping radial and axial intervals.
        let a=dot(d.xy,d.xy);
        let b=dot(o.xy,d.xy);
        let det=b*b-a*(dot(o.xy,o.xy)-1.0);
        if det<0 || a<1e-9 {continue;}
        let slab=(vec2f(-0.14,0.14)-o.z)/select(d.z,1e-7,abs(d.z)<1e-7);
        let cap=min(slab.x,slab.y);
        let entry=max(cap,(-b-sqrt(det))/a);
        let exit=min(max(slab.x,slab.y),(-b+sqrt(det))/a);
        if entry<=exit && entry*radius<nearest {
            let q=o+d*entry;
            let axis=normalize(vec3f(q.xy+vec2f(1e-8),0));
            let n=select(axis,vec3f(0,0,sign(q.z)),entry==cap);
            color=coinColor(q,n,axis,d);
            nearest=entry*radius;
        }
        let edge=vec3f(radius*0.72,radius*0.68,0.0);
        let power=pow(max(0.0,cos(age*33.0+k)),9.0)*(1.0-smoothstep(radius*1.11,radius*1.48,fxRay(delta,rd)));
        flares+=vec3f(1.0,0.85,0.31)*fxStar(delta+edge,rd,radius*0.102)*power;
    }
    let origin=vec3f(0,0.293,0)-ro;
    color+=gold*0.31*fxGlow(fxRay(origin,rd),0.064);
    for(var j=0;j<43;j++){
        let k=f32(j);
        let a=fract(k*0.618+0.73*time);
        let dir=fxPolar(2.399*k+0.6*a);
        let q=dir*(0.039+a*0.23);
        let head=vec3f(q.x,0.28+a*(0.31+0.088*cos(9.2*k)),q.y);
        let tail=fxTrail(ro,rd,head,head-vec3f(dir.x,1.9,dir.y)*0.019);
        if tail.z<nearest {
            flares+=gold*0.57*sin(3.14159*a)*(1.0-tail.y)*fxGlow(tail.x,0.0015);
        }
    }
    return color+flares;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(shower(ro,normalize(rd+footprint),time) + shower(ro,normalize(rd-footprint),time));
}
