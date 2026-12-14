fn clampDown(t:f32)->f32 {
    return smoothstep(-0.77,0.41,cos(2.14*t+1.14));
}

fn bars(p:vec3f,t:f32)->vec3f {
    let h=p.y;
    let close=clampDown(t);
    let crown=smoothstep(0.351,0.653,h);
    let bend=0.261+0.041*sin(h*6.1)-0.04*h-(0.275*close-0.068)*crown;
    let q=fxRotate(0.15*t+0.57*sin(4.37*h))*p.xz;
    let k=fxFold(q,10.0);
    let w=0.007+0.015*(1.0-smoothstep(0.31,0.61,h));
    let cap=0.53+0.129*close+0.037*sin(k.z*2.51)*sin(close*3.14159);
    let rib=max(length(vec2f(k.x-bend,k.y))-w,h-cap);
    let brace=length(vec2f(length(p.xz)-bend,abs(h-0.221)-0.136))-0.012;
    let tip=0.74*(abs(k.x-bend)+abs(k.y)+abs(h-cap+0.036)*0.44-0.029);
    let stud=length(vec3f(k.x-bend,h-0.083,k.y))-0.037;
    let support=length(vec2f(length(p.xz)-0.281,p.y-0.034))-0.026;
    let solid=min(min(rib,brace),support);
    let trim=min(tip,stud);
    return vec3f(min(solid,trim)*0.62,select(0.0,1.0,trim<solid),k.z);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let close=clampDown(time);
    let ruby=vec3f(1.0,0.034,0.039);
    let brass=vec3f(1.0,0.484,0.091);
    let blue=vec3f(0.151,0.711,1.0);
    var col=fxFloor(ro,rd,ruby*0.38,0.321);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.004);
    if floorT>0.0 {
        let q=(ro+floorT*rd).xz;
        let r=length(q);
        let s=fxFold(fxRotate(0.38*time)*q,14.0);
        let brand=max(abs(s.x-0.347)+abs(s.y)*0.58-0.025,r-0.381);
        let line=fxGlow(abs(r-0.348)-0.031,0.0023)+fxGlow(brand,0.0016);
        let cracks=abs(fbm3(vec3f(q*18.1,1.34))-0.57);
        let lava=fxGlow(cracks,0.031)*(1.0-smoothstep(0.149,0.307,r));
        col+=ruby*lava+brass*line*(0.53+0.41*close);
    }
    let span=boxRange(ro,rd,vec3f(-0.391,0,-0.391),vec3f(0.391,0.712,0.391));
    var t=span.x;
    var depth=8.0;
    for(var i=0;i<112 && t<span.y;i++){
        let p=ro+rd*t;
        let h=bars(p,time);
        if h.x<0.00056 {
            depth=t;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*bars(p+e.xyy,time).x+e.yxy*bars(p+e.yxy,time).x
                           +e.xxx*bars(p+e.xxx,time).x+e.yyx*bars(p+e.yyx,time).x);
            let tex=noise3(92.0*p);
            let iron=vec3f(0.276,0.205,0.266)*(0.76+0.31*tex);
            let pattern=0.5+0.5*cos(32.0*p.y+atan2(p.z,p.x)+0.15*time+0.57*sin(4.37*p.y)-time*7.4);
            let wave=smoothstep(0.645,1.0,pattern);
            let pulse=0.19+0.73*close;
            col=fxBrass(n,rd,mix(iron,brass,h.y));
            col+=ruby*(0.21+wave*pulse+0.25*h.y);
            col+=blue*pow(max(0.0,dot(n,normalize(fxCenter-p))),2.0)*0.44;
            break;
        }
        t+=h.x*0.89;
    }
    let center=vec3f(0.068*sin(time*4.1),0.296+0.079*cos(time*3.2),0.063*cos(time*4.3));
    let flame=fxBall(ro-center,rd,0.246);
    let distance=min(flame.y,depth)-flame.x;
    if distance>0.0 {
        let ds=distance/62.0;
        var trans=1.0;
        var light=vec3f(0);
        for(var j=0;j<62;j++){
            let p=ro+(flame.x+(f32(j)+0.5)*ds)*rd-center;
            let q=p.xz-vec2f(0.18*p.y*sin(p.y*33.0-6.3*time),0.067*p.y);
            let wisps=fbm3(vec3f(q*21.0,p.y*11.8-6.3*time))-0.5;
            let turn=atan2(q.y,q.x)-p.y*18.6+time*4.7;
            let w=0.103-0.079*p.y+0.028*sin(3.0*turn);
            let hot=w-length(vec3f(q,p.y*0.79))+0.14*wisps;
            let mask=smoothstep(-0.022,0.046,hot);
            let a=1.0-exp(-ds*mask*23.0);
            let tint=mix(vec3f(0.099,0.051,1.47),blue*1.64,smoothstep(-0.016,0.062,hot));
            light+=a*trans*(tint+vec3f(0.89)*smoothstep(0.057,0.091,hot));
            trans*=1.0-a;
        }
        col=col*trans+light;
    }
    for(var side=-1;side<=1;side+=2) {
        let eye=center+vec3f(0.029*f32(side),-0.004,0.094)-ro;
        let delta=eye-rd*dot(eye,rd);
        let lens=length(delta*vec3f(1,0.57,1));
        if dot(eye,rd)<depth && rd.z< -0.43 {
            col=mix(col,vec3f(0.029,0.047,0.253),1.0-smoothstep(0.008,0.011,lens));
            col+=vec3f(0.38)*fxGlow(length(delta-vec3f(0.003,0.008,0)),0.0023);
        }
    }
    let halo=fxRay(center-ro,rd);
    col+=blue*0.32*exp(-halo*halo*43.0);
    for(var i=0;i<72;i++){
        let f=f32(i);
        let age=fract(0.39*time+0.618*f);
        let y=age*0.651;
        let orbit=fxPolar(f*fxTau/10.0-time*0.15-0.57*sin(4.37*y));
        let radius=0.292+0.041*sin(6.1*y)-0.04*y-(0.275*close-0.068)*smoothstep(0.351,0.653,y);
        let v=vec3f(orbit.x*radius,y,orbit.y*radius)-ro;
        if dot(v,rd)<depth+0.014 {
            col+=brass*fxStar(v,rd,0.0027)*sin(3.14*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
