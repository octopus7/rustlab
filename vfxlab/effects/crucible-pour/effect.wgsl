// The beak is the local pivot, so the arc always starts exactly on the lip.
const mouth=vec3f(-0.052,0.418,0.0);

fn foundry(p: vec3f, time: f32) -> vec2f {
    let a=0.89+0.066*sin(time*2.7);
    let q=vec3f(fxRotate(a)*(p.xy-mouth.xy),p.z)+vec3f(0.157,0,0);
    let r=length(q.xz);
    let side=r-0.152-0.28*q.y;
    let outside=max(side*0.92,abs(q.y+0.111)-0.11);
    let hollow=max(side+0.020,-q.y-0.193);
    let ceramic=max(outside,-hollow)-0.004;
    let lip=length(vec2f(r-0.151,q.y))-0.009;
    let jacket=max(abs(side-0.008)-0.007,abs(abs(q.y+0.096)-0.060)-0.012);
    let pin=length(vec2f(q.x,q.y+0.065))-0.031;
    let cap=max(pin,abs(abs(q.z)-0.142)-0.038);
    let band=min(lip,min(jacket,cap))-0.001;
    let fluid=max(hollow,p.y-mouth.y-0.003-0.002*sin(q.z*73.0-time*8.0));
    let basin=length(p.xz-vec2f(0.096,0));
    let stone=max(abs(p.y-0.055)-0.042, basin-0.186-0.46*p.y);
    let inside=max(basin-0.19,pow(abs(basin)*1.5,3.0)+0.026-p.y);
    let foundation=min(max(stone,-inside)-0.004,max(abs(p.y-0.016)-0.014,basin-0.194));
    let rim=length(vec2f(basin-0.218,p.y-0.096))-0.011;
    let trim=max(abs(basin-0.198)-0.019,abs(p.y-0.056)-0.007);
    let center=length(p.xz-vec2f(0.103,0));
    let ripple=sin(118.0*center-time*9.0)*0.005*exp(-center*6.2);
    let level=0.083+ripple+0.006*exp(-center*35.0);
    let lake=max(inside,(p.y-level)*0.81);
    var obj=vec2f(min(ceramic,foundation),1.0);
    let iron=min(band,min(trim,rim));
    if iron<obj.x {obj=vec2f(iron,2.0);}
    let metals=min(lake,fluid);
    if metals<obj.x {obj=vec2f(metals,3.0);}
    let progress=clamp((p.x-mouth.x)/0.158,0.0,1.3);
    let y=mouth.y-0.352*progress*progress;
    let w=clamp((mouth.y-p.y)/0.352,0.0,1.0);
    let radius=0.020-0.011*progress+0.0014*sin(23.0*progress-12.0*time);
    let stream=max(length(vec2f((p.y-y)/sqrt(1.0+19.9*progress*progress),p.z+0.003*sin(w*8.0-time*4.0)))-radius,
                   max(mouth.x-p.x-0.018,0.065-p.y));
    let liquid=max(stream,p.x-0.123);
    if liquid<obj.x {obj=vec2f(liquid,4.0);}
    return obj;
}

fn trace(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let box=boxRange(ro,rd,vec3f(-0.43,-0.005,-0.25),vec3f(0.36,0.708,0.25));
    var t=box.x;
    var depth=10.0;
    var col=fxFloor(ro,rd,vec3f(0.31,0.059,0.013),0.347);
    let orange=vec3f(1.0,0.24,0.018);
    let yellow=vec3f(1.0,0.80,0.19);
    for(var i=0;i<128 && t<box.y;i++) {
        let p=ro+rd*t;
        let item=foundry(p,time);
        if item.x<0.00043 {
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*foundry(p+e.xyy,time).x+e.yyx*foundry(p+e.yyx,time).x
                + e.yxy*foundry(p+e.yxy,time).x+e.xxx*foundry(p+e.xxx,time).x);
            let r=length(p.xz-vec2f(0.103,0));
            let light=normalize(vec3f(0.036,0.34,0)-p);
            let fire=max(0.0,dot(n,light));
            let reflector=pow(max(dot(reflect(rd,n),light),0.0),5.0);
            let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.7);
            let grain=0.67+0.49*noise3(p*199.0);
            let heat=0.84+0.25*sin(6.0*time-p.y*11.0);
            col=vec3f(0.131,0.165,0.205)*(0.64+0.49*n.y)*grain;
            if item.y<1.5 {
                let seam=abs(fbm3(p*25.0)-0.5);
                let crack=1.0-smoothstep(0.004,0.014,seam);
                col+=orange*(0.87*crack*noise3(p*42.0)+0.4*fire+0.15*rim)*heat;
            } else if item.y<2.5 {
                col=fxBrass(n,rd,vec3f(0.56,0.39,0.24))*grain;
                col+=orange*(0.59*fire+0.8*reflector+rim*0.12)*heat;
                let local=fxRotate(0.89+0.066*sin(time*2.7))*(p.xy-mouth.xy)+vec2f(0.157,0.065);
                if abs(p.z)>0.177 && length(local)<0.032 {
                    let engraving=fxFold(local,6.0);
                    let line=abs(abs(engraving.y)+0.47*abs(engraving.x-0.016)-0.004);
                    col+=yellow*(0.81*fxGlow(line,0.0015)+fxGlow(length(local)-0.027,0.0013));
                }
            } else {
                let drift=vec3f(p.x,p.y+time*0.72,p.z);
                let swirls=fbm3(drift*vec3f(126.0,8.0,133.0));
                let streak=0.35*swirls+0.22*noise3(drift*vec3f(197.0,7.0,203.0));
                let heatField=fbm3(vec3f(p.xz*38.0,time));
                let waves=0.06+0.19*sin(118.0*r-time*9.0+5.0*heatField)+0.94*heatField;
                let intensity=select(waves,streak+0.4,item.y>3.5);
                col=mix(orange,yellow,clamp(intensity*1.2,0.0,1.0));
                col+=vec3f(0.54,0.33,0.17)*pow(abs(dot(rd,n)),3.0);
                if item.y<3.5 {
                    let skin=smoothstep(0.48,0.74,heatField)*smoothstep(0.09,0.19,r);
                    col=mix(col,vec3f(0.33,0.052,0.006),skin*0.91);
                }
            }
            depth=t;
            break;
        }
        t+=item.x*0.64;
    }
    let pool=vec3f(0.105,0.085,0.0);
    let halo=fxRay(pool-ro,rd);
    col+=orange*(0.17*exp(-halo*halo*38.0));
    let mid=fxRay(mouth+vec3f(0.109,-0.164,0.0)-ro,rd);
    col+=vec3f(0.36,0.116,0.025)*exp(-mid*mid*114.0);
    let origin=fxRay(mouth-ro,rd);
    col+=orange*(0.18*exp(-origin*origin*105.0));
    for(var i=0;i<41;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,4.0));
        let age=fract(time*(1.0+seed)+k*0.621);
        let dir=fxPolar(2.4*k+0.26*time);
        let side=age*dir*(0.07+0.15*seed);
        let h=age*(1.0-age)*(0.18+0.42*hash21(vec2f(k,7)));
        let offset=pool+vec3f(side.x,h,side.y)-ro;
        if dot(offset,rd)<depth {
            let d=fxRay(offset,rd);
            let w=0.0025+0.0020*seed;
            col+=yellow*fxGlow(d,w)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
