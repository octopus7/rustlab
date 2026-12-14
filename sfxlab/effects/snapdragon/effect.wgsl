// Both halves hinge at the stem. The attack closes quickly and releases
// slowly, while a wave of lime light travels back into the roots.
fn attack(t:f32)->f32{
    let u=fract(t*0.326+0.67);
    return (1.0-smoothstep(0.59,0.635,u))+smoothstep(0.79,0.98,u);
}

fn trap(p:vec3f,t:f32,opening:f32)->vec2f{
    let angle=0.039+opening*(0.65+0.054*sin(4.2*t));
    let height=0.431+0.034*sin(2.07*t)-0.036*(1.0-opening);
    let hinge=vec3f(0.032*sin(1.48*t),height,-0.118+0.056*(1.0-opening));
    let pos=p-hinge;
    let spin=fxRotate(0.66+0.23*cos(t*1.48));
    let q=spin*pos.xz;
    let jaw=fxRotate(-angle)*vec2f(q.y,abs(pos.y));
    let v=vec3f(q.x,jaw.y,jaw.x-0.169);
    let r=length(v.xz);
    let distance=length(vec2f(r,v.y*1.61))-0.171;
    let bulb=max(distance*0.59,-v.y+0.003);
    let radius=length(vec2f(r-0.163,v.y-0.006))-0.014;
    let lip=length(vec2f(r-0.145,v.y-0.002))-0.013;
    let lower=max(bulb,min(0.149-r,0.026-v.y));
    var hit=vec2f(lower,1);
    if radius<hit.x {hit=vec2f(radius,2);}
    if lip<hit.x {hit=vec2f(lip,3);}
    let ring=fxFold(v.xz,19.0);
    let tip=vec3f(0.147,-0.067+0.010*sin(4.71*ring.z),0);
    let barb=fxRod(vec3f(ring.x,v.y,ring.y),vec3f(0.162,-0.002,0),tip)
              -0.0092*clamp(1.0+v.y*13.2,0.0,1.0);
    if barb<hit.x {hit=vec2f(barb,4);}
    let h=clamp(p.y/height,0.0,1.0);
    let bend=vec2f(-0.115+0.042*sin(3.47*h+1.47*t),-0.145+0.036*sin(4.91*h));
    let neck=bend*sin(3.14*h)+hinge.xz*h;
    let stalk=max(length(p.xz-neck)-0.034-0.009*cos(6.283*h),max(-p.y,p.y-height));
    if stalk*0.57<hit.x {hit=vec2f(stalk*0.57,5);}
    let collar=length(vec3f(q.x,pos.y,q.y+0.024))-0.038;
    if collar<hit.x {hit=vec2f(collar,5);}
    let petals=fxFold(p.xz,8.0);
    let f=petals.x/(0.259+0.054*cos(petals.z*2.44));
    let y=0.013+0.054*sin(f*2.6)+0.021*f*sin(petals.z+t*1.76);
    let fit=max(abs(p.y-y-abs(petals.y)*0.33)-0.006,abs(petals.y)-0.041*sin(f*3.14));
    let leaf=max(max(-f,f-1.0)*0.22,fit);
    if leaf<hit.x {hit=vec2f(leaf,6);}
    return hit;
}

fn maw(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let opening=attack(t);
    let phase=fract(t*0.326+0.67);
    let height=0.431+0.034*sin(2.07*t)-0.036*(1.0-opening);
    let hinge=vec3f(0.032*sin(1.48*t),height,-0.118+0.056*(1.0-opening));
    let turn=fxRotate(0.66+0.23*cos(t*1.48));
    let ray=vec2f(sin(0.66+0.23*cos(t*1.48)),cos(0.66+0.23*cos(t*1.48)));
    let fly=hinge+vec3f(ray.x,0.055*opening*cos(6.1*t),ray.y)*(0.119+opening*0.222);
    let lemon=vec3f(1.0,0.76,0.18);
    let mint=vec3f(0.61,0.92,0.16);
    var color=fxFloor(ro,rd,vec3f(0.076,0.11,0.038),0.291);
    let span=boxRange(ro,rd,vec3f(-0.40,0,-0.34),vec3f(0.40,0.766,0.39));
    var z=span.x;
    var stop=5.0;
    for(var i=0;i<117 && z<span.y;i++){
        let p=ro+z*rd;
        let m=trap(p,t,opening);
        if m.x<0.00059 {
            stop=z;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*trap(p+e.xyy,t,opening).x+e.yyx*trap(p+e.yyx,t,opening).x
                   +e.yxy*trap(p+e.yxy,t,opening).x+e.xxx*trap(p+e.xxx,t,opening).x);
            let key=normalize(vec3f(-0.69,0.73,0.45));
            let light=0.39+0.67*max(0.0,dot(n,key));
            let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.1);
            let h=turn*(p-hinge).xz;
            let jaw=fxRotate(-0.039-opening*(0.65+0.054*sin(4.2*t)))*vec2f(h.y,abs(p.y-height));
            let r=length(vec2f(h.x,jaw.x-0.169));
            let grain=noise3(p*58.0);
            color=mix(vec3f(0.054,0.22,0.081),mint,grain*grain)*light;
            if m.y==1.0 {
                let screen=pow(0.5+0.5*cos(14.0*atan2(h.x,jaw.x-0.169)),4.0);
                color=mix(vec3f(0.56,0.027,0.071),vec3f(0.98,0.25,0.31),screen)*light;
                if jaw.y<0.028 && r<0.150 {color=vec3f(0.38,0.052,0.13)*(0.57+0.52*screen);}
                if grain>0.78 && jaw.y>0.036 {color=mint*light;}
            }
            if m.y==2.0 {color=vec3f(0.58,0.87,0.12)*light;}
            if m.y==3.0 {color=vec3f(0.91,0.12,0.31)*light;}
            if m.y==4.0 {color=vec3f(1.0,0.92,0.67)*(0.61+light*0.48);}
            if m.y==6.0 {color+=mint*fxGlow(fxFold(p.xz,8.0).y,0.0014)*0.62;}
            let shine=pow(max(0.0,dot(reflect(rd,n),key)),23.0);
            color+=vec3f(0.66,0.51,0.31)*(rim*0.56+0.37*shine);
            color+=lemon*max(dot(n,normalize(fly-p)),0.0)*0.027/max(0.036,length(fly-p))*opening;
            color+=mint*fxGlow(p.y-0.42*(1.0-fract(phase+0.41)),0.012)*smoothstep(0.57,0.78,phase);
            break;
        }
        z+=max(0.00038,0.58*m.x);
    }
    let offset=fly-ro;
    if dot(offset,rd)<stop {
        color+=lemon*(0.57*fxStar(offset,rd,0.017)+fxGlow(fxRay(offset,rd),0.016))*opening;
    }
    let pulse=clamp((phase-0.62)*3.4,0.0,1.0);
    for(var j=0; j<31; j++){
        let a=fxTau*f32(j)/31.0;
        let axis=fxPolar(a);
        let fragment=vec3f(axis.x,0.40*sin(2.4*f32(j)),axis.y);
        let origin=hinge+vec3f(ray.x,0,ray.y)*0.148;
        // Fit every streak into a world-space shell, including the ones cast
        // from the forward edge of the moving head as it springs open.
        let direction=normalize(fragment);
        let limit=fxBall(origin-fxCenter,direction,0.419).y;
        let reach=mix(min(0.151,limit*0.6),min(0.414,limit),pulse);
        let tail=max(0.018,reach-0.021-0.021*pulse);
        let spray=fxTrail(ro,rd,origin+direction*tail,origin+direction*reach);
        if spray.z<stop && spray.x<0.043 {
            color+=mint*fxGlow(spray.x,0.0022)*sin(pulse*3.14159);
        }
    }
    for(var j=0;j<31;j++){
        let f=f32(j);
        let dir=fxPolar(2.42*f+2.17*t);
        let r=0.111+0.18*hash21(vec2f(f,8));
        let pos=hinge+vec3f(dir.x*r,0.19*cos(2.36*f+1.8*t),dir.y*r+0.084)-ro;
        if dot(pos,rd)<stop {
            color+=lemon*fxStar(pos,rd,0.0026)*(0.48+0.37*sin(t*3.1+f));
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let j=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(maw(ro,normalize(rd+j),time)+maw(ro,normalize(rd-j),time));
}
