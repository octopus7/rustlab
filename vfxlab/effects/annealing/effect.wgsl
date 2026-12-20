fn die(p:vec3f,lift:f32,t:f32)->vec2f {
    let q=vec3f(p.x,abs(p.y)-lift,p.z);
    let r=length(q.xz);
    let ring=length(vec2f(r-0.193,q.y))-0.023;
    let hoop=length(vec2f(r-0.228,q.y-0.027))-0.008;
    let collar=max(abs(r-0.182)-0.019,abs(q.y-0.037)-0.015);
    let grip=fxFold(fxRotate(t*0.49*sign(p.y))*q.xz,12.0);
    let clip=fxBox(vec3f(grip.x-0.206,q.y-0.017,grip.y),vec3f(0.047,0.033,0.016))-0.004;
    let clampRing=min(collar,clip);
    let rim=min(hoop,ring);
    return vec2f(min(clampRing,rim),select(0.0,1.0,clampRing<rim));
}

fn filament(p:vec3f,lift:f32,t:f32)->vec3f{
    let u=clamp(0.5+0.5*p.y/lift,0.0,1.0);
    let swell=sin(3.14159*u);
    let radius=0.185-(lift-0.072)*0.63*swell+0.018*swell*cos(13.7*u-3.73*t);
    let turn=1.06*sin(1.89*t);
    var best=vec3f(10,0,0);
    for(var j=-1;j<=1;j+=2){
        let side=f32(j);
        let a=0.67*t+side*(u*3.81+turn*(u-0.5));
        let k=fxFold(fxRotate(-a)*p.xz,12.0);
        let d=length(vec2f(k.x-radius-0.0075*side,k.y));
        let s=0.0057+0.0027*pow(swell,1.41);
        if d-s<best.x {best=vec3f(d-s,k.z,side);}
    }
    best.x=max(best.x*0.31,abs(p.y)-lift);
    return best;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let o=ro-fxCenter-vec3f(0,0.039,0);
    let d=rd;
    let lift=0.195+0.067*cos(1.97*time+1.73);
    let cold=vec3f(0.088,0.409,0.974);
    let brass=vec3f(1.0,0.554,0.147);
    let warm=vec3f(1.0,0.103,0.018);
    let span=boxRange(o,d,vec3f(-0.285,-0.333,-0.285),vec3f(0.285,0.337,0.285));
    var depth=8.0;
    var col=fxFloor(ro,rd,vec3f(0.176,0.051,0.063),0.314);
    var t=span.x;
    var halo=0.0;
    for(var i=0;i<183 && t<span.y;i++){
        let p=o+t*d;
        let dieHit=die(p,lift,time);
        let metal=filament(p,lift,time);
        let dist=min(dieHit.x,metal.x);
        let phase=0.5+0.5*sin(2.17*time+1.97+0.27*metal.z);
        let gradient=0.5+p.y/(2.0*lift)-phase;
        let fire=fxGlow(gradient,0.063);
        halo=max(halo,fire*exp(-abs(metal.x)*127.0));
        if dist<0.00038 {
            depth=t;
            let e=vec2f(0.00056,-0.00056);
            if dieHit.x<metal.x {
                let n=normalize(e.xyy*die(p+e.xyy,lift,time).x+e.yxy*die(p+e.yxy,lift,time).x
                               +e.xxx*die(p+e.xxx,lift,time).x+e.yyx*die(p+e.yyx,lift,time).x);
                let band=mix(brass,vec3f(0.39,0.112,0.051),dieHit.y);
                col=fxBrass(n,d,band)+warm*0.239;
                let groove=abs(abs(abs(p.y)-lift-0.019)-0.018);
                col+=brass*fxGlow(groove,0.0017)*dieHit.y*0.67;
            } else {
                let n=normalize(e.xyy*filament(p+e.xyy,lift,time).x+e.yxy*filament(p+e.yxy,lift,time).x
                               +e.xxx*filament(p+e.xxx,lift,time).x+e.yyx*filament(p+e.yyx,lift,time).x);
                let heat=smoothstep(-0.18,0.17,gradient);
                let tint=mix(cold,warm,heat);
                let energy=0.69+0.28*cos(2.61*time+metal.y*fxTau/12.0);
                col=fxBrass(n,d,tint)+tint*energy*0.62+brass*fire;
            }
            break;
        }
        t+=0.89*dist;
    }
    col+=vec3f(1.0,0.377,0.079)*halo*0.27;
    for(var j=0;j<94;j++){
        let f=f32(j);
        let age=fract(0.52*time+0.61803*f);
        let seed=hash21(vec2f(f,4.3));
        let h=mix(-lift,lift,age);
        let r=0.211+0.121*seed;
        let q=fxPolar(f*2.199+1.22*time+age*2.61)*r;
        let v=vec3f(q.x,h,q.y)-o;
        if dot(v,d)<depth {
            let rise=fxStar(v,d,0.0018+0.0013*seed);
            col+=mix(cold,brass,age)*rise*sin(3.14*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
