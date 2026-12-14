// A hollow singing mask. The jaw opens before the wavefront leaves the lips.
fn shriek(p: vec3f, jaw: f32) -> vec2f {
    let y=p.y;
    let q=vec3f(p.x*(1.0+2.3*max(0.0,-y)),y*0.77,p.z*1.37);
    let head=0.60*(length(q)-0.159);
    let lip=vec2f(p.x,p.y+0.091+0.01*jaw);
    let mouth=0.62*(length(lip*vec2f(1.0,1.03-0.41*jaw))-0.048);
    let gaze=fxRotate(-0.38)*vec2f(abs(p.x)-0.068,y-0.043);
    let eye=0.58*(length(gaze*vec2f(0.67,1.51))-0.036);
    let voids=max(-p.z,min(mouth,eye));
    let mask=max(head,-voids);
    let fang=fxRod(p,vec3f(0,0.026,0.106),vec3f(0,-0.007,0.132))-0.012;
    var h=vec2f(min(fang,mask),1);
    let crown=length(vec2f(length(p.xz*vec2f(1,1.24))-0.144,p.y-0.102))-0.009;
    let f=fxFold(p.xz*vec2f(1,1.24),11.0);
    let tip=0.221+0.035*cos(2.83*f.z);
    let spire=0.77*fxRod(vec3f(f.xy,p.y),vec3f(0.143,0,0.10),vec3f(0.189,0,tip))-0.004-0.14*max(0.0,tip-p.y)*smoothstep(0.063,0.1,p.y);
    if min(spire,crown)<h.x {h=vec2f(min(spire,crown),2);}
    return h;
}

fn howl(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let angle=fxRotate(-0.396+0.144*sin(2.7*time));
    let bob=0.359+0.049*cos(2.55*time);
    let q=ro-vec3f(0,bob,0);
    let o=vec3f(angle*q.xz,q.y).xzy+vec3f(0,0,0.123);
    let d=vec3f(angle*rd.xz,rd.y).xzy;
    let phase=fract(0.93*time+0.49);
    let jaw=0.47+0.47*cos(fxTau*phase);
    let mint=vec3f(0.071,0.982,0.653);
    let violet=vec3f(0.469,0.112,1.0);
    let ice=vec3f(0.68,0.868,1.0);
    var rgb=fxFloor(ro,rd,mint*0.106,0.36);
    let box=boxRange(o,d,vec3f(-0.201,-0.216,-0.207),vec3f(0.201,0.271,0.207));
    var z=box.x;
    var depth=10.0;
    for(var j=0;j<114 && z<box.y;j++){
        let p=o+d*z;
        let h=shriek(p,jaw);
        if h.x<0.00036 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xxx*shriek(p+e.xxx,jaw).x+e.xyy*shriek(p+e.xyy,jaw).x+
                e.yxy*shriek(p+e.yxy,jaw).x+e.yyx*shriek(p+e.yyx,jaw).x);
            let lit=0.51+0.47*dot(n,normalize(vec3f(-0.57,0.62,0.71)));
            let rim=pow(1.0-abs(dot(n,d)),1.67);
            let face=0.74+0.28*noise3(p*79.0);
            rgb=ice*(0.07+0.51*lit)*face+mint*0.43*rim;
            if h.y==2.0 {rgb=fxBrass(n,d,violet)+violet*0.16+mint*1.2*smoothstep(0.147,0.235,p.y);}
            if p.z> -0.001 && p.z<0.048 && length(p.xy)<0.153 && h.y==1.0 {
                rgb=vec3f(0.024,0.013,0.044)+violet*rim*0.35;
            }
            depth=z;
            break;
        }
        z+=h.x*0.87;
    }
    for(var j=0;j<2;j++){
        let side=select(1.0,-1.0,j==1);
        let eye=vec3f(0.068*side,0.043,0.093);
        if dot(eye-o,d)<depth+0.037 {rgb+=mint*1.01*fxStar(eye-o,d,0.007);}
    }
    for(var j=0;j<30;j++){
        let k=f32(j);
        let a=k*2.4;
        let dir=fxPolar(a);
        if dir.y>0.42 {continue;}
        let lengthY=0.296+0.092*hash21(vec2f(k,3.8));
        var prior=vec3f(dir.x*0.131,0.106,dir.y*0.098);
        var best=100.0;
        for(var s=1;s<=23;s++){
            let u=f32(s)/23.0;
            let drift=fxPolar(8.14*u-3.22*time+k);
            let radius=0.131+0.114*sqrt(u);
            let flow=dir*radius+drift*0.039*u;
            let p=vec3f(flow.x,0.106-u*lengthY,flow.y*0.68-0.123*u);
            let h=fxTrail(o,d,prior,p);
            if h.z<depth {best=min(best,h.x/(1.08-u));}
            prior=p;
        }
        rgb+=mix(violet,mint,0.51+0.45*cos(k))*0.55*fxGlow(best,0.009);
    }
    let mouth=vec3f(0,-0.101,0.102);
    for(var j=0;j<5;j++){
        let u=fract(phase+f32(j)*0.2);
        let z1=fxPlane(o,d,vec3f(0,0,1),mouth.z+0.394*u);
        if z1>0.0 && z1<depth {
            let p=(o+z1*d-mouth).xy;
            let a=atan2(p.y,p.x);
            let r=0.048+0.189*u+0.009*sin(11.0*a+7.1*time+9.3*u);
            let ring=length(p)-r;
            rgb+=mix(mint,violet,u)*(1.0-u)*(fxGlow(ring,0.0053)+0.31*fxGlow(ring,0.016));
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(howl(ro,normalize(rd+0.23*(du+dv)),time)
             + howl(ro,normalize(rd-0.23*(du+dv)),time));
}
