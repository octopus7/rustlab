fn doubtHook(u: f32) -> vec3f {
    let theta=3.086-6.28*min(u,0.669);
    let top=vec3f(0.121*cos(theta),0.096+0.116*sin(theta),0.039*sin(theta*2.0));
    let down=clamp((u-0.669)/0.331,0.0,1.0);
    let a=mix(top,vec3f(-0.029,-0.031,-0.062),down);
    let b=mix(vec3f(-0.029,-0.031,-0.062),vec3f(-0.018,-0.094,0.0),down);
    return mix(a,b,down);
}

fn doubtRay(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let violet=vec3f(0.406,0.176,1.37);
    let pink=vec3f(1.02,0.276,0.831);
    var rgb=fxFloor(ro,rd,violet*0.124,0.201);
    let fog=fxBall(ro-vec3f(0,0.147,0),rd,0.368);
    if fog.x<fog.y {
        var sum=0.0;
        for(var i=0;i<28;i++){
            let d=fog.x+0.026*f32(i);
            if d>fog.y {break;}
            let p=ro+rd*d;
            if p.y<0.0 {continue;}
            let swirl=fxRotate(5.7*p.y-1.24*t)*p.xz;
            let grain=fbm3(vec3f(swirl*11.0,p.y*14.0-1.77*t));
            let falloff=exp(-dot(p.xz,p.xz)*15.8-abs(p.y-0.133)*12.4);
            let fade=1.0-smoothstep(0.23,0.358,length(p-vec3f(0,0.147,0)));
            sum+=falloff*smoothstep(0.341,0.72,grain)*fade;
        }
        rgb+=violet*sum*0.084;
    }
    for(var j=0;j<3;j++){
        let f=f32(j)-1.0;
        let a=0.43*sin(1.87*t+f)-0.26*f;
        let orbit=fxRotate(0.41*sin(t*1.31-2.24));
        let center=vec3f(orbit*vec2f(0.259*f,-0.063*f*f),0.353+0.061*sin(t*2.93+2.29*f)).xzy;
        let size=1.0-0.39*abs(f);
        let turn=fxRotate(a);
        let tilt=fxRotate(0.291*f+0.173*sin(3.41*t-f));
        let v=ro-center;
        let local=vec3f(turn*v.xz,v.y).xzy/size;
        let view=vec3f(turn*rd.xz,rd.y).xzy;
        let o=vec3f(tilt*local.xy,local.z);
        let d=vec3f(tilt*view.xy,view.z);
        let hue=mix(pink,violet,0.53+0.45*cos(2.14*t-f*2.4));
        var prev=doubtHook(0.0);
        var core=1.0;
        var energy=0.0;
        for(var k=1;k<=37;k++){
            let u=f32(k)/37.0;
            let next=doubtHook(u);
            let hit=fxTrail(o,d,prev,next);
            let phase=(f32(k)-1.0+hit.y)/37.0;
            let width=0.022+0.004*cos(5.1*phase);
            let glow=fxGlow(hit.x,width)*(0.91+0.29*cos(8.1*phase-5.3*t+f));
            energy=max(energy,glow);
            core=min(core,hit.x/width);
            prev=next;
        }
        let dotPos=vec3f(-0.016,-0.173,0);
        let dotDist=fxRay(dotPos-o,d);
        let pulse=0.67+0.33*sin(4.91*t+f*2.23);
        rgb+=hue*(energy*0.91+fxGlow(dotDist,0.034)*pulse);
        rgb+=vec3f(0.842,0.704,1.13)*(exp(-core*core*3.9)+fxStar(dotPos-o,d,0.0073)*pulse);
    }
    for(var i=0;i<24;i++){
        let f=f32(i);
        let age=fract(t*0.481+hash21(vec2f(f,4.2)));
        let axis=fxPolar(f*2.4+1.84*age);
        let point=vec3f(axis*(0.126+0.217*age),0.033+0.424*age).xzy;
        let radius=fxRay(point-ro,rd);
        rgb+=violet*fxGlow(radius-0.008*age,0.00153)*sin(3.14*age)*0.58;
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (doubtRay(ro, normalize(rd + diagonal), time)
                + doubtRay(ro, normalize(rd - diagonal), time));
}
