const azure=vec3f(.14,.45,1.5);
const amber=vec3f(1.43,.58,.09);
const steel=vec3f(.21,.33,.59);
fn stroke(t:f32)->f32 {
    return fract(.57*t+.05);
}
fn press(p:vec3f,t:f32)->vec2f{
    let phase=stroke(t);
    let y=.102+.32*smoothstep(.08,.65,phase)*(1.-smoothstep(.79,1.,phase));
    let q=vec3f(p.x,p.y-y,p.z);
    let r=length(q.xz);
    let ring=vec2f(r,q.y);
    let a=fxRotate(-t*1.68)*q.xz;
    let tooth=fxFold(a,18.);
    let spoke=fxFold(a,6.);
    let disk=max(abs(r-.173)-.036,abs(q.y)-.047);
    var metal=min(disk,fxBox(vec3f(tooth.xy,q.y)-vec3f(.219,0,0),vec3f(.026,.017,.04))-.004);
    metal=min(metal,min(length(ring-vec2f(.151,.044))-.011,length(ring-vec2f(.192,.047))-.006));
    let spar=fxBox(vec3f(spoke.xy,q.y)-vec3f(.096,0,0),vec3f(.055,.019,.037))-.003;
    var dark=min(spar,max(r-.085,abs(q.y)-.077));
    dark=min(dark,max(abs(q.y-.094)-.021,r-.064));
    metal=min(metal,length(ring-vec2f(.078,.071))-.013);
    let jewel=min(length(q-vec3f(0,.108,0))-.044,length(ring-vec2f(.074,-.062))-.015);
    var glow=min(jewel,length(vec3f(spoke.xy,q.y)-vec3f(.169,0,.049))-.013);
    let spray=fxFold(fxRotate(-phase*1.39)*p.xz,13.);
    let age=min(phase*1.64,1.);
    let x=.176+.219*age;
    let h=.021+1.82*age*(1.-age)*(.78+.22*sin(spray.z*1.6));
    let u=fxRotate(age*6.28)*vec2f(spray.x-x,p.y-h);
    let d=fxBox(vec3f(u,spray.y),vec3f(.026,.015,.015)*(1.-age))-.003*(1.-age);
    if age<1.{metal=min(metal,d);}
    let nearest=min(dark,min(metal,glow));
    return vec2f(nearest,select(select(0.,1.,metal==nearest),2.,glow==nearest));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=stroke(t);
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,azure*.071,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<105;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=press(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(press(p+h.xyy,t).x,press(p+h.yxy,t).x,press(p+h.yyx,t).x)-m.x);
            let tint=select(select(steel,amber,m.y>0.),azure,m.y>1.);
            c=fxBrass(n,rd,tint)+azure*(select(0.,1.25,m.y==2.)+.89*exp(-16.*phase));
            let occlusion=clamp(press(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.74*m.x;
    }
    for(var k=0;k<3;k++){
        let j=f32(k);
        let age=fract(phase+j/3.);
        let z0=fxPlane(ro,rd,vec3f(0,1,0),.017+j*.013);
        if z0>0. && z0<hit{
            let q=ro.xz+rd.xz*z0;
            let r=length(q);
            let ripple=abs(r-.109-.297*sqrt(age));
            let fold=fxFold(fxRotate(t)*q,36.);
            let charge=(1.-age)*(.5+.5*exp(-3900.*fold.y*fold.y));
            c+=azure*charge*3.2*fxGlow(ripple,.006);
        }
    }
    let age=min(phase*1.64,1.);
    if age<1.{
        for(var i=0;i<13;i++){
            let j=f32(i);
            let h=.021+1.82*age*(1.-age)*(.78+.22*sin(j*1.6));
            let a=j*(fxTau/13.)+phase*1.39;
            let end=fxPolar(a)*(.176+.219*age);
            let start=fxPolar(a-.18*age)*(.176+.115*age);
            let line=fxTrail(ro,rd,vec3f(start.x,h*.65,start.y),vec3f(end.x,h,end.y));
            if line.z<hit+.009{
                c+=amber*fxGlow(line.x,.004)*(1.-age)*2.;
                let delta=vec3f(end.x,h,end.y)-ro;
                c+=amber*fxStar(delta,rd,.005)*(1.-age);
            }
            let s=vec3f(end.x,h,end.y);
            for(var k=0;k<3;k++){
                let v=f32(k);
                let delta=s+.084*sin(age*3.14)*vec3f(fxPolar(j*5.+v*2.3),sin(j*3.+v))-ro;
                if dot(delta,rd)<hit{c+=mix(amber,azure,v*.5)*fxStar(delta,rd,.0027)*(1.-age);}
            }
        }
    }
    c+=azure*exp(-14.*phase)*fxGlow(fxRay(vec3f(0,.064,0)-ro,rd),.119)*2.1;
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
