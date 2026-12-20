// The pool and its reflections use the same lamp positions. The lanterns
// are faceted 3D shells with a recessed cap, wax base and a free tassel.
const flame=vec3f(1.0,0.43,0.12);

fn lantern(p:vec3f)->vec2f {
    let s=fxFold(p.xz,6.0);
    let h=p.y;
    let x=s.x;
    let slope=max(abs(h)-0.035,0.0);
    let body=max(x-0.046+0.63*slope,abs(h)-0.062);
    let lid=max(x-0.033,abs(abs(h)-0.064)-0.0055);
    let frameD=max(abs(s.y)-0.0019,max(abs(x-0.046+0.63*slope)-0.0021,abs(h)-0.060));
    let rod=length(s.xy-vec2f(0.046-0.63*slope,0.026-0.34*slope))-0.0019;
    let frame=min(lid,min(frameD,max(rod,abs(h)-0.065)));
    let air=max(length(p.xz)-0.010,abs(h-0.074)-0.006);
    let wick=length(p+vec3f(0,0.073,0))-0.0088;
    if min(frame,min(air,wick))<body {return vec2f(min(frame,min(air,wick)),1);}
    return vec2f(body,2);
}

fn festival(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0);
    var ground=studio(rd);
    var water=vec3f(0.0);
    var shimmer=vec3f(0.0);
    var lamp=vec3f(0.0);
    var depth=10.0;
    if plane>0 {
        depth=plane;
        water=ro+rd*plane;
        let r=length(water.xz);
        let noise=noise3(vec3f(water.xz*17.0,t*0.56));
        let ripple=0.5+0.5*cos(r*103.0-t*3.1+2.8*noise);
        ground+=vec3f(0.076,0.17,0.23)*exp(-2.7*r*r)*(0.41+0.45*ripple);
    }
    for(var j=0;j<11;j++){
        let f=f32(j);
        let age=fract(0.113*t+f/11.0);
        let theta=f*2.399+age*2.24;
        let size=0.81+0.28*hash21(vec2f(f,6));
        let scale=size*(0.006+0.927*smoothstep(0.0,0.15,age)*(1.0-smoothstep(0.80,1.0,age)));
        if scale<0.018 {continue;}
        let radius=0.237+0.089*sin(theta*2.0+f);
        let u=fxPolar(theta)*radius;
        let center=vec3f(u.x,0.063+0.617*age,u.y);
        let offset=center-ro;
        let sep=fxRay(offset,rd);
        let heat=0.87+0.31*noise3(vec3f(f,4.7*t,13));
        let hue=select(flame,vec3f(0.93,0.084,0.062),j%3==1);
        let glow=hue*scale*heat;
        if plane>0 {
            let mirror=vec3f(center.x,-center.y,center.z);
            let warp=0.023*sin(water.z*139.0+t*2.1)+0.019*sin(161.0*water.x-2.6*t);
            let dist=fxRay(mirror+vec3f(warp,0.0,warp*0.57)-ro,rd);
            let d=length(water.xz-center.xz);
            let falloff=exp(-center.y*3.5);
            ground+=glow*falloff*(0.52*exp(-31.0*d*d)+0.82*exp(-18.0*dist));
        }
        if sep>0.226 {continue;}
        let tilt=fxRotate(0.18*sin(2.7*t+theta));
        let orbit=fxRotate(0.78*t+f);
        let p=orbit*(-offset.xz);
        let q=orbit*rd.xz;
        let o=vec3f(tilt*vec2f(p.x,-offset.y),p.y)/scale;
        let d=vec3f(tilt*vec2f(q.x,rd.y),q.y);
        let hit=fxBall(o,d,0.105);
        var k=hit.x;
        for(var i=0;i<45 && hit.x<hit.y && k<hit.y && k*scale<depth;i++){
            let pt=o+k*d;
            let h=lantern(pt);
            if h.x<0.00044 {
                depth=k*scale;
                let v=fxFold(pt.xz,6.0);
                let a=abs(pt.y);
                let seal=abs(length(vec2f(v.y,pt.y))-0.015);
                let glyph=min(abs(v.y)+0.21*a,abs(a-0.008)+0.37*abs(v.y));
                if h.y<1.5 {
                    let fold=0.22+0.51*max(dot(normalize(vec3f(pt.x,0.016,pt.z)),normalize(vec3f(0.63,0.69,0.71))),0.0);
                    lamp=vec3f(0.72,0.28,0.078)*fold;
                } else {
                    let paper=0.81+0.19*noise3(pt*240.0);
                    lamp=hue*(0.76+0.19*sin(v.z*2.41))*heat*paper + vec3f(0.72,0.59,0.30)*exp(-a*42.0);
                    let medallion=1.0-smoothstep(0.0012,0.0021,min(seal,glyph));
                    lamp=mix(lamp,vec3f(0.46,0.09,0.03),medallion*0.79);
                }
                break;
            }
            k+=h.x*0.78;
        }
        shimmer+=glow*exp(-20.0*sep/scale)*0.48;
        let tip=center+vec3f(0,-0.074*scale,0);
        let end=tip+vec3f(0.021*sin(3.34*t+f),-0.036,0.011*cos(3.7*t+f))*scale;
        let tassel=fxTrail(ro,rd,tip,end);
        if tassel.z<depth {
            shimmer+=glow*fxGlow(tassel.x,0.0017+0.0018*tassel.y)*0.61;
        }
    }
    var c=select(ground,lamp,depth<min(10.0,select(10.0,plane,plane>0.0)));
    for(var i=0;i<87;i++){
        let f=f32(i);
        let age=fract(t*(0.15+0.16*hash21(vec2f(0.73,f)))+f*0.618);
        let u=fxPolar(f*2.46+age*1.19)*(0.37*hash21(vec2f(f,4.3)));
        let p=vec3f(u.x,age*0.721,u.y);
        if dot(p-ro,rd)<depth {
            let r=fxRay(p-ro,rd);
            c+=vec3f(1.0,0.74,0.36)*sin(age*3.14159)*fxGlow(r,0.00174);
        }
    }
    return c+shimmer;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.23;
    return 0.5*(festival(ro,normalize(rd+v),time)+festival(ro,normalize(rd-v),time));
}
