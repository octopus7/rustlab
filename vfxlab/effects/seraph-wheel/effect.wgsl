// Three concentric aureoles have separate axes and radii, allowing them
// to precess without interpenetration. The inset eyes blink in sequence.
const gold=vec3f(1.0,0.62,0.19);
const ember=vec3f(1.0,0.16,0.07);
const sapphire=vec3f(0.06,0.56,0.94);

fn ringFrame(p:vec3f,i:f32,t:f32)->vec3f {
    let v=fxRotate(0.29*t+i*1.97)*p.xy;
    let u=fxRotate(0.54+0.52*i+0.48*cos(t*0.92+i))*vec2f(v.y,p.z);
    let tilt=fxRotate(t*(0.56-0.39*i));
    return vec3f(tilt*vec2f(v.x,u.x),u.y);
}

fn track(p:vec3f,i:f32)->vec2f {
    let radius=0.325-i*0.079;
    let radial=length(p.xy);
    let crossProfile=vec2f(abs(radial-radius),abs(p.z));
    let thread=length(crossProfile-vec2f(0.018,0.009))-0.0045;
    let band=max(crossProfile.x-0.018,crossProfile.y-0.0098);
    let eye=fxFold(p.xy,16.0-4.0*i);
    let iris=length(vec3f(eye.x-radius,eye.y*0.71,p.z*1.42))-0.031;
    let rim=length(vec2f(iris+0.002,p.z))-0.0056;
    let face=length(vec3f(eye.x-radius,eye.y*0.71,p.z*1.24))-0.025;
    var s=vec2f(min(thread,rim),1.0);
    if band<s.x {s=vec2f(band,2.0);}
    if iris<s.x {s=vec2f(iris,1.0);}
    // Cut a shallow recess in the solid panel before setting the vitreous surface.
    s.x=max(s.x,0.024-length(vec2f(eye.x-radius,eye.y*0.71)));
    if face<s.x {s=vec2f(face,3.0);}
    return vec2f(0.66*s.x,s.y);
}

fn celestial(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let o=ro-fxCenter-vec3f(0,0.021*cos(1.51*t),0);
    var col=studio(rd);
    var depth=8.0;
    let sphere=fxBall(o,rd,0.392);
    for(var j=0;j<3 && sphere.x<sphere.y;j++){
        let f=f32(j);
        let origin=ringFrame(o,f,t);
        let d=ringFrame(rd,f,t);
        let span=boxRange(origin,d,vec3f(-0.387,-0.387,-0.045),vec3f(0.387,0.387,0.045));
        var k=max(span.x,sphere.x);
        for(var i=0;i<90 && k<min(depth,span.y);i++){
            let p=origin+d*k;
            let s=track(p,f);
            if s.x<0.00037 {
                depth=k;
                let e=vec2f(0.00061,-0.00061);
                let n=normalize(e.xyy*track(p+e.xyy,f).x+e.yyx*track(p+e.yyx,f).x
                               +e.yxy*track(p+e.yxy,f).x+e.xxx*track(p+e.xxx,f).x);
                let ornament=fxFold(p.xy,16.0-f*4.0);
                let radius=0.325-f*0.079;
                let tint=gold*vec3f(1.0,1.0-0.12*f,1.0-0.09*f);
                col=fxBrass(n,d,tint)*(0.91+0.29*noise3(p*174.0))+0.09*tint;
                if s.y>1.5 {
                    let ray=abs(abs(length(p.xy)-radius)+abs(abs(ornament.y)-0.054)*0.65-0.01);
                    col=vec3f(0.23,0.031,0.039)+gold*0.66*fxGlow(ray,0.0016);
                }
                if s.y>2.5 {
                    let blink=1.0-0.94*pow(0.5+0.5*cos(4.9*t+0.785*ornament.z+f*2.094),24.0);
                    let local=vec2f((ornament.x-radius)/blink,ornament.y);
                    let edge=length(vec2f(abs(local.x)+0.011,local.y))-0.029;
                    let pupil=length(local)-0.006;
                    let gemstone=sapphire*(0.72+0.54*sin(pupil*310.0))*smoothstep(-0.0006,0.002,pupil);
                    var eye=mix(gemstone,vec3f(0.96,0.83,0.59),smoothstep(0.008,0.014,pupil));
                    eye+=vec3f(0.72)*fxGlow(length(local-vec2f(0.004,0.004)),0.0019);
                    col=mix(eye,col,smoothstep(-0.0014,0.0006,edge));
                }
                break;
            }
            k+=s.x*0.91;
        }
    }
    let axis=fxRay(-o,rd);
    let reach=dot(-o,rd);
    if reach<depth {
        let p=o+rd*reach;
        let w=fbm3(p*29.0+vec3f(0,-1.97*t,0));
        let aura=0.064+0.05*w+0.012*sin(4.6*t);
        col+=ember*(0.47+0.73*w)*exp(-axis*7.7);
        col+=mix(ember,gold,w)*fxGlow(axis-aura,0.012);
        col+=gold*fxStar(-o,rd,0.030);
    }
    for(var i=0;i<30;i++){
        let f=f32(i);
        let pos=fxPolar(2.4*f+t*0.68)*(0.16+0.16*hash21(vec2f(f,5)));
        let q=vec3f(pos.x,0.17*sin(2.47*f+t),pos.y)-o;
        if dot(q,rd)<depth {col+=gold*fxStar(q,rd,0.0025);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(celestial(ro,normalize(rd+v),time)+celestial(ro,normalize(rd-v),time));
}
