fn balance(time:f32, k:f32) -> f32 {
    return 0.075+0.071*sin(time*3.4+k*fxTau*0.25);
}

fn pump(p:vec3f,t:f32)->vec2f {
    let r=length(p.xz);
    let r0=fxFold(p.xz,8.0).x;
    let plinth=max(r0-0.255,abs(p.y-0.043)-0.036)-0.006;
    let rim=max(r0-0.274,abs(p.y-0.025)-0.011)-0.003;
    let cup=max(r-0.066,abs(p.y-0.113)-0.035);
    let foot=length(vec2f(r-0.087,p.y-0.089))-0.017;
    let sect=fxFold(fxRotate(0.27)*p.xz,4.0);
    let q=sect.xy-vec2f(0.219,0);
    let radius=length(q);
    let lift=balance(t,sect.z);
    let housing=max(radius-0.054,abs(p.y-0.140)-0.073);
    let corrugation=length(vec2f(radius-0.049,abs(p.y-0.152)-0.055))-0.011;
    let shaft=max(radius-0.019,abs(p.y-0.23-lift*0.5)-0.045-lift*0.5);
    let head=p.y-0.243-lift;
    let contact=min(max(radius-0.033,abs(head)-0.019),length(vec2f(radius,head-0.025))-0.019);
    let gold=min(min(rim,cup),min(min(contact,foot),corrugation));
    let dark=min(min(plinth,housing),shaft);
    var id=select(vec2f(dark,1),vec2f(gold,2),gold<dark);
    let band=length(vec2f(r0-0.259,p.y-0.057))-0.004;
    let meter=max(abs(q.y)-0.009,abs(abs(q.x)-0.053)-0.004);
    let level=max(meter,abs(p.y-0.111-lift*0.25)-0.008-lift*0.25);
    let bright=min(min(band,level),length(vec2f(radius-0.034,head))-0.005);
    if bright<id.x {id=vec2f(bright,3);}
    let gem=fxFold(fxRotate(t)*p.xz,6.0);
    let y=p.y-0.462-0.034*sin(1.7*t);
    let heart=0.77*(max(gem.x+0.59*abs(y)-0.112,abs(y)-0.157));
    if heart<id.x {id=vec2f(heart,4);}
    return id;
}

fn shade(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let violet=vec3f(0.59,0.095,1.0);
    let rose=vec3f(1.0,0.14,0.48);
    let center=vec3f(0,0.462+0.034*sin(1.7*time),0);
    var background=fxFloor(ro,rd,vec3f(0.16,0.037,0.21),0.37);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if plane>0.0 {
        let q=(ro+plane*rd).xz;
        let ripple=fract(time*0.86);
        background+=violet*0.37*(1.0-ripple)*fxGlow(length(q)-0.27-0.157*ripple,0.004);
    }
    let reach=boxRange(ro,rd,vec3f(-0.31,0,-0.31),vec3f(0.31,0.69,0.31));
    var t=reach.x;
    var limit=50.0;
    for(var i=0;i<104 && t<reach.y;i++){
        let p=ro+t*rd;
        let hit=pump(p,time);
        if hit.x<0.00048 {
            let e=vec2f(0.0009,-0.0009);
            let n=normalize(e.xyy*pump(p+e.xyy,time).x+e.yxy*pump(p+e.yxy,time).x
                +e.yyx*pump(p+e.yyx,time).x+e.xxx*pump(p+e.xxx,time).x);
            limit=t;
            let key=max(0.0,dot(n,normalize(vec3f(-0.3,0.85,0.56))));
            let light=max(0.0,dot(n,normalize(center-p)));
            let metal=select(vec3f(0.16,0.18,0.28),vec3f(0.86,0.51,0.22),hit.y>1.5);
            background=fxBrass(n,rd,metal)*(0.55+0.44*key)+rose*light*0.26;
            if p.y<0.086 && p.y>0.076 && n.y>0.84 {
                let face = fxFold(fxRotate(0.27)*p.xz,4.0);
                let radius=length(face.xy);
                let outline=length(face.xy-vec2f(0.219,0.0));
                let channel=min(abs(outline-0.075),min(abs(radius-0.131),abs(radius-0.263)));
                let wires=max(abs(abs(face.y)-0.032), max(0.111-face.x,face.x-0.15));
                let rivets=length(fxFold(p.xz,8).xy-vec2f(0.244,0));
                let trace=min(min(channel,wires),abs(rivets-0.008));
                background*=vec3f(0.42,0.72,0.95)*(0.72+0.28*noise3(p*228));
                background+=vec3f(0.88,0.42,0.18)*fxGlow(trace,0.0014)*0.62;
            }
            if hit.y>2.5 {background=rose*1.41;}
            if hit.y>3.5 {
                let q=fxFold(fxRotate(time)*p.xz,6);
                let grain=fbm3(p*27+vec3f(0,-time,0));
                let shade=0.32+0.49*grain+0.57*key;
                let edge=fxGlow(abs(q.y)-0.577*q.x,0.0019)+fxGlow(p.y-center.y,0.002);
                background=mix(violet,rose,grain*1.2)*shade+vec3f(1,0.68,0.89)*edge*0.48;
            }
            break;
        }
        t+=hit.x*0.76;
    }
    let delta=center-ro;
    background+=rose*fxGlow(fxRay(delta,rd),0.081)*0.23;
    for(var j=0;j<4;j++){
        let k=f32(j);
        let arm=fxPolar(fxTau*0.25*k-0.27)*0.219;
        let lift=balance(time,k);
        let a=vec3f(arm.x,0.283+lift,arm.y);
        let b=center+vec3f(arm.x*0.24,-0.087,arm.y*0.24);
        let ramp=smoothstep(0.004,0.132,lift);
        var start=a;
        var flare=0.0;
        for(var i=1;i<=14;i++) {
            let f=f32(i)/14.0;
            let seed=vec3f(f*15,k,time*12);
            let jitter=vec3f(noise3(seed),noise3(seed.yzx+vec3f(5)),noise3(seed.zxy+vec3f(11)))-0.5;
            let end=mix(a,b,f)+jitter*sin(3.14159*f)*0.058;
            let hit=fxTrail(ro,rd,start,end);
            if hit.z<limit {
                flare=max(flare,fxGlow(hit.x,0.0019+0.0024*ramp));
            }
            start=end;
        }
        background+=vec3f(0.84,0.37,1.0)*flare*(0.47+ramp);
        if dot(a-ro,rd)<limit+0.012 {
            background+=rose*fxStar(a-ro,rd,0.009)*(0.48+ramp);
        }
    }
    let spine=fxTrail(ro,rd,vec3f(0,0.14,0),center);
    if spine.z<limit {
        let lamp=0.85+0.41*sin(46*spine.y-time*9);
        background+=vec3f(0.48,0.23,1.0)*fxGlow(spine.x,0.011)*lamp;
    }
    return background;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
