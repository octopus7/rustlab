fn path(t:f32)->vec3f {
    let circle=fxPolar(t*1.27)*(0.118+0.051*sin(t*2.54));
    return vec3f(circle.x,0,circle.y);
}

fn precess(v:vec3f,t:f32)->vec3f {
    let r=fxRotate(-2.51*t)*v.xz;
    let tilt=fxRotate(-0.27+0.12*cos(4.27*t))*vec2f(r.x,v.y);
    let q=fxRotate(-8.91*t)*vec2f(tilt.x,r.y);
    return vec3f(q.x,tilt.y,q.y);
}

fn rimTip(t:f32, side:f32)->vec3f {
    let d=fxPolar(t*8.91)*(0.201*side);
    let q=fxRotate(0.27-0.12*cos(4.27*t))*vec2f(d.x,0.253);
    let r=fxRotate(2.51*t)*vec2f(q.x,d.y);
    return vec3f(r.x,q.y,r.y)+path(t);
}

fn spindle(p:vec3f)->vec2f {
    let r=length(p.xz);
    let lower=(r-p.y*0.91)*0.73;
    let upper=(r+1.13*p.y-0.545)*0.66;
    let body=max(max(lower,upper),max(0.055-p.y,r-0.189));
    let point=max(max(r-0.026,-p.y),p.y-0.085);
    let fin=fxFold(p.xz,8.0);
    let ridge=length(vec2f(r-0.19,abs(p.y-0.254)-0.023))-0.014;
    let jewel=length(vec3f(fin.x-0.192,p.y-0.254,fin.y))-0.023;
    let handle=max(r-0.033,abs(p.y-0.478)-0.093);
    let button=length(vec2f(r,p.y-0.553))-0.055;
    let ring=length(vec2f(r-0.050,p.y-0.537))-0.006;
    let copper=min(min(point,ridge),min(handle,ring));
    var hit=select(vec2f(body,1),vec2f(copper,2),copper<body);
    let light=min(button,jewel);
    if light<hit.x {hit=vec2f(light,3);}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let eye=fxCenter+(ro-fxCenter)*1.19;
    let o=precess(eye-path(t),t);
    let d=precess(rd,t);
    let sea=vec3f(0.045,0.93,0.81);
    let magenta=vec3f(0.95,0.075,0.42);
    let floorT=fxPlane(eye,rd,vec3f(0,1,0),0);
    let gold=vec3f(1,0.65,0.26);
    var col=fxFloor(eye,rd,vec3f(0.072,0.061,0.15),0.39);
    if floorT>0 {
        let point=(eye+rd*floorT).xz;
        let r=length(point-path(t).xz);
        let age=fract(t*1.27);
        let wave=fxGlow(r-0.26*age,0.004);
        col+=sea*wave*(1.0-age)*0.52;
        col+=magenta*fxGlow(r,0.041);
    }
    let span=boxRange(o,d,vec3f(-0.22,0,-0.22),vec3f(0.22,0.61,0.22));
    var depth=span.x;
    var limit=select(10.0,floorT,floorT>0.0);
    for(var i=0;i<81 && depth<min(span.y,limit);i++){
        let p=o+d*depth;
        let hit=spindle(p);
        if hit.x<0.00054 {
            let e=vec2f(0.00093,-0.00093);
            let n=normalize(e.xyy*spindle(p+e.xyy).x+e.yxy*spindle(p+e.yxy).x
                         +e.yyx*spindle(p+e.yyx).x+e.xxx*spindle(p+e.xxx).x);
            let a=atan2(p.z,p.x);
            let band=sin(a*6.0+p.y*47.0);
            let lacquer=mix(vec3f(0.073,0.14,0.27),vec3f(0.47,0.027,0.16),smoothstep(-0.1,0.1,band));
            col=fxBrass(n,d,select(lacquer,gold,hit.y==2));
            if hit.y==1 {
                let stroke=abs(band);
                col+=gold*fxGlow(stroke,0.091)*0.93;
                col+=sea*fxGlow(abs(p.y-0.25)-0.083,0.0028)*0.77;
            }
            if hit.y==3 {col=mix(magenta,sea,smoothstep(-0.07,0.07,p.x))*(0.57+0.74*abs(dot(n,d)));}
            limit=depth;
            break;
        }
        depth+=hit.x*0.81;
    }
    for(var side=-1;side<=1;side+=2){
        let signX=f32(side);
        let light=select(sea,magenta,side==1);
        var start=rimTip(t,signX);
        var spiral=0.0;
        for(var i=1;i<=41;i++) {
            let age=f32(i)/41.0;
            let end=rimTip(t-age*0.81,signX)+vec3f(0,age*0.18,0);
            let sample=fxTrail(eye,rd,start,end);
            if sample.z<limit {spiral=max(spiral,(1.0-age)*fxGlow(sample.x,0.012-age*0.007));}
            start=end;
        }
        col+=spiral*light;
    }
    for(var i=0;i<63;i++) {
        let k=f32(i);
        let age=fract(t*1.97+k*0.618);
        let motion=fxPolar(fxTau*hash21(vec2f(4.2,k)))*age*(0.18+hash21(vec2f(3,k))*0.28);
        let origin=path(t-age/1.97);
        let tip=origin+vec3f(motion.x,0.39*age*(1.0-age),motion.y);
        let particle=fxTrail(eye,rd,tip,mix(tip,origin,min(0.13/max(age,0.001),1.0)));
        if particle.z<limit {col+=gold*(1.0-age)*1.31*fxGlow(particle.x,0.0032);}
    }
    let center=vec3f(0,0.553,0)-o;
    if dot(center,d)<limit+0.058 {col+=vec3f(1.0,0.39,0.77)*fxStar(center,d,0.014)*0.46;}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
