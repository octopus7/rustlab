// Each depressed key opens a vent on the opposite side of the resonator.
fn keyed(p: vec3f, beat: f32) -> vec2f {
    let radius=length(p.yz);
    let index=clamp(round((p.x+0.114)/0.053),0.0,7.0);
    let u=p.x+0.114-0.053*index;
    let age=fract((beat-index)/8.0)*8.0;
    let lift=0.017*exp(-2.5*age);
    let socket=vec2f(u,p.y);
    let rod=length(p.yz-vec2f(-0.034,0.027))-0.004;
    let bridge=fxRod(vec3f(u,p.yz),vec3f(0,-0.034,0.027),vec3f(0,0.0,0.046+lift))-0.0045;
    let key=max(length(socket)-0.021,abs(p.z-0.048-lift)-0.004);
    let pad=max(length(socket)-0.0145,abs(p.z-0.052-lift)-0.003);
    let port=max(length(socket)-0.014,0.001-p.z);
    let hole=max(length(p.xy-vec2f(-0.256,0))-0.016,-p.z);
    let shaft=max(max(abs(p.x)-0.34,abs(radius-0.033)-0.005),-min(port,hole));
    let cap=max(abs(p.x+0.340)-0.009,radius-0.040);
    let band=length(vec2f(min(min(abs(p.x-0.325),abs(p.x+0.313)),min(abs(p.x+0.169),abs(p.x-0.284))),radius-0.039))-0.0057;
    let ring=length(vec2f(abs(u)-0.023,radius-0.037))-0.0023;
    let crown=length(vec2f(length(p.xy-vec2f(-0.256,0))-0.024,p.z-0.036))-0.008;
    let jewel=length(p-vec3f(-0.348,0,0))-0.027;
    let rail=max(abs(p.x-0.073)-0.205,rod);
    let brass=min(min(min(cap,band),crown),min(ring,min(bridge,min(key,rail))));
    var scene=vec2f(shaft,1);
    if brass<scene.x {scene=vec2f(brass,2);}
    if min(pad,jewel)<scene.x {scene=vec2f(min(pad,jewel),3);}
    return scene;
}

fn galeRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let beat=time*3.62;
    let ry=fxRotate(0.45*sin(1.77*time));
    let rz=fxRotate(0.32+0.085*sin(2.12*time));
    let rx=fxRotate(0.43+0.19*sin(1.71*time));
    let local=ro-vec3f(0,0.246+0.023*sin(2.9*time),0);
    let eo=vec3f(ry*local.xz,local.y).xzy;
    let ed=vec3f(ry*rd.xz,rd.y).xzy;
    let qo=vec3f(rz*eo.xy,eo.z);
    let qd=vec3f(rz*ed.xy,ed.z);
    let o=vec3f(qo.x,rx*qo.yz);
    let d=vec3f(qd.x,rx*qd.yz);
    let teal=vec3f(0.052,0.91,0.70);
    let gold=vec3f(1.0,0.658,0.18);
    var rgb=fxFloor(ro,rd,teal*0.13,0.36);
    let box=boxRange(o,d,vec3f(-0.377,-0.053,-0.05),vec3f(0.345,0.049,0.076));
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<78 && t<box.y;i++){
        let p=o+d*t;
        let hit=keyed(p,beat);
        if hit.x<0.00035 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xyy*keyed(p+e.xyy,beat).x+e.yyx*keyed(p+e.yyx,beat).x+
                e.xxx*keyed(p+e.xxx,beat).x+e.yxy*keyed(p+e.yxy,beat).x);
            rgb=fxBrass(n,d,vec3f(0.74,0.83,0.93));
            if hit.y==2.0 {rgb=fxBrass(n,d,gold);}
            if hit.y==3.0 {rgb=fxBrass(n,d,teal)+0.23*teal;}
            let idx=clamp(round((p.x+0.114)/0.053),0.0,7.0);
            let age=fract((beat-idx)/8.0)*8.0;
            rgb+=teal*1.34*exp(-2.8*age)*(1.0-smoothstep(0.008,0.034,abs(p.x+0.114-0.053*idx)));
            depth=t;
            break;
        }
        t+=hit.x*0.92;
    }
    // Fleeting quavers travel up a curling jet, then evaporate.
    for(var i=0;i<8;i++){
        let k=f32(i);
        let phase=fract((beat-k)/8.0);
        let pitch=0.316+0.017*k;
        let tint=mix(teal,vec3f(0.42,0.73,1.0),phase)*1.22;
        var last=vec3f(-0.114+0.053*k,0.023,0.042);
        var mint=10.0;
        for(var j=1;j<=12;j++){
            let q=phase*f32(j)/12.0;
            let angle=11.0*q+3.4*k-2.3*time;
            let end=vec3f(-0.114+0.053*k,pitch*q+0.023,0.042)+vec3f(0.036*sin(angle)+0.039*(k-4.74),0,0.125*cos(angle))*sqrt(q);
            let dist=fxTrail(qo,qd,last,end);
            if dist.z<depth {mint=min(mint,dist.x/(1.28-q));}
            last=end;
        }
        rgb+=tint*0.52*(1.0-phase)*fxGlow(mint,0.0024);
        let note=last-qo;
        if dot(note,qd)<depth {
            let pulse=1.0-smoothstep(0.48,0.994,phase);
            for(var m=0;m<3;m++){
                let off=fxPolar(f32(m)*4.2+time*2.65);
                let speck=note+vec3f(off.x*0.048,-0.015*f32(m),off.y*0.046);
                rgb+=gold*0.69*pulse*fxStar(speck,qd,0.0025);
            }
            let bulb=fxTrail(qo,qd,last-vec3f(0.009,0.004,0),last+vec3f(0.009,0.004,0));
            let tip=last+vec3f(0.017,0.063,0);
            let stem=fxTrail(qo,qd,last+vec3f(0.017,0.004,0),tip);
            let flag=fxTrail(qo,qd,tip,tip+vec3f(0.019,-0.017,0.005));
            rgb+=tint*pulse*(fxGlow(bulb.x,0.011)+fxGlow(min(stem.x,flag.x),0.0036));
        }
    }
    for(var strand=0;strand<3;strand++){
        var near=100.0;
        var previous=vec3f(0);
        for(var j=0;j<=64;j++){
            let u=f32(j)/64.0;
            let r=0.046+0.046*sin(3.14159*u);
            let a=fxPolar(16.6*u-4.29*time+2.0944*f32(strand));
            let point=vec3f(0.782*(u-0.50),a*r);
            if j>0 {
                let h=fxTrail(o,d,previous,point);
                if h.z<depth {near=min(near,h.x/(0.132+sin(3.14159*u)));}
            }
            previous=point;
        }
        rgb+=mix(teal,gold,0.45*f32(strand))*0.84*fxGlow(near,0.0026);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(galeRay(ro,normalize(rd+0.23*(du+dv)),time)
             + galeRay(ro,normalize(rd-0.23*(du+dv)),time));
}
