fn relic(p:vec3f,t:f32) -> vec2f {
    let s=fxFold(fxRotate(-0.74*t)*p.xz,5.0);
    let r=length(p.xz);
    let cut=abs(p.y)*0.61+s.x-0.093;
    let belt=max(abs(p.y)-0.016,r-0.104);
    var pair=vec2f(cut*0.78,1.0);
    if belt<pair.x {pair=vec2f(belt,2.0);}
    let swing=0.021*sin(t*4.63+s.z*1.25664);
    let pos=vec3f(s.x-0.129-swing,p.y-swing*2.4,s.y);
    let shard=(abs(pos.z)+abs(pos.x)*0.93+abs(pos.y)*0.31-0.019)*0.67;
    if shard<pair.x {pair=vec2f(shard,3);}
    return pair;
}

fn beacon(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let age=fract(0.274*t);
    let fall=1.0-smoothstep(0.0,0.184,age);
    let spring=smoothstep(0.714,0.998,age);
    let land=smoothstep(0.081,0.249,age)*(1.0-smoothstep(0.817,0.994,age));
    let height=0.216+0.283*(fall+spring)+0.034*sin(5.53*t);
    let center=vec3f(0,height,0);
    let gold=vec3f(1.0,0.64,0.157);
    let rose=vec3f(0.88,0.065,0.55);
    let violet=vec3f(0.38,0.096,0.92);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var col=fxFloor(ro,rd,rose*0.19,0.346);
    var limit=select(8.0,floorT,floorT>0.0);
    if floorT>0.0 {
        let uv=(ro+rd*floorT).xz;
        let r=length(uv);
        let k=fxFold(fxRotate(0.45*t)*uv,6.0);
        let hex=abs(k.x-0.257);
        let spin=fxFold(fxRotate(-0.89*t)*uv,12.0);
        let shape=abs(abs(spin.y)+0.41*abs(spin.x-0.218)-0.016);
        let shock=clamp((age-0.146)*3.11,0.0,1.0);
        col+=mix(violet,rose,sin(3.1*t)*0.5+0.5)*land*
            (fxGlow(hex,0.0038)+0.7*fxGlow(hex-0.011,0.0018));
        col+=gold*0.74*land*fxGlow(shape,0.0024);
        col+=gold*0.79*fxGlow(r-0.39*shock,0.008)*sin(shock*3.14159);
        col+=violet*land*fxGlow(r,0.19)*(0.61+0.38*noise3(vec3f(uv*61.0,0)));
    }
    let box=fxBall(ro-center,rd,0.206);
    var u=box.x;
    for(var i=0;i<67 && u<box.y;i++) {
        let q=ro+u*rd-center;
        let s=relic(q,t);
        if s.x<0.00039 {
            limit=u;
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*relic(q+e.xyy,t).x+e.yxy*relic(q+e.yxy,t).x+
                            e.yyx*relic(q+e.yyx,t).x+e.xxx*relic(q+e.xxx,t).x);
            let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.0);
            let frost=pow(max(0.0,dot(n,normalize(vec3f(-0.51,0.78,0.41)))),4.0);
            col=fxBrass(n,rd,gold)+gold*0.27;
            if s.y==1 {
                let side=fxFold(fxRotate(-0.74*t)*q.xz,5.0);
                let gem=mix(violet,rose,0.5+0.5*cos(side.z*3.1+select(0.2,1.5,q.y>0)));
                let rim=fxGlow(abs(side.y)-side.x*0.7265,0.0029);
                col=fxBrass(n,rd,gem)*0.79+gem*(0.22+0.79*frost)+vec3f(0.31,0.17,0.48)*edge+gold*rim*0.61;
            }
            break;
        }
        u+=s.x*0.85;
    }
    // Integrate a translucent curtain of energy flowing up from the drop.
    let volume=boxRange(ro,rd,vec3f(-0.287,0,-0.287),vec3f(0.287,0.779,0.287));
    let end=min(volume.y,limit);
    var light=vec3f(0);
    if end>volume.x {
        let ds=(end-volume.x)/46.0;
        for(var i=0;i<46;i++){
            let p=ro+rd*(volume.x+(f32(i)+0.5)*ds);
            let y=p.y/0.773;
            let r=length(p.xz);
            let spread=0.101+0.081*y*y;
            let core=exp(-38.0*r)*(1.0-y);
            let spin=fxRotate(0.53*t-1.3*y)*p.xz;
            let threads=noise3(vec3f(spin*93.0,p.y*3.1-t*3.13));
            let curtain=exp(-abs(r-spread)*44.0)*threads*threads;
            let soft=exp(-18.0*r);
            let fade=(1.0-smoothstep(0.49,1.0,y))*(1.0-smoothstep(0.209,0.279,r));
            light+=ds*fade*(12.0*core*gold+curtain*violet*14.0+soft*rose*4.7);
        }
    }
    col+=light*land*select(0.51,1.0,limit>length(ro-center));
    for(var i=0;i<62;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,1.704));
        let phase=fract(k*0.618+t*(0.43+seed*0.49));
        let xz=fxPolar(2.4*k+phase*0.72)*(0.11+0.15*seed);
        let p=vec3f(xz.x,0.036+0.682*phase,xz.y);
        let streak=fxTrail(ro,rd,p,p-vec3f(0,0.107*seed,0));
        if streak.z<limit && streak.x<0.07 {
            let hue=mix(rose,gold,seed);
            let strength=sin(phase*3.14159)*(0.23+0.77*land);
            col+=hue*strength*(0.64*fxGlow(streak.x,0.0019)*(1.0-streak.y)+0.53*fxStar(p-ro,rd,0.0027));
        }
    }
    if fall+spring>0.003 {
        for(var j=0;j<5;j++){
            let f=f32(j);
            let dir=fxPolar(1.256637*f+0.74*t)*0.129;
            let release=sin((fall+spring)*3.14159);
            let a=center+vec3f(dir.x,0.02,dir.y);
            let b=a+vec3f(0,select(0.211,-0.27,spring>0.001),0);
            let ray=fxTrail(ro,rd,a,b);
            if ray.z<limit {
                col+=gold*(1.0-ray.y)*fxGlow(ray.x,0.0036)*release;
            }
        }
    }
    let halo=fxRay(center-ro,rd);
    return col+gold*0.21*fxGlow(halo,0.13)*land;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(beacon(ro,normalize(rd+footprint),time) + beacon(ro,normalize(rd-footprint),time));
}
