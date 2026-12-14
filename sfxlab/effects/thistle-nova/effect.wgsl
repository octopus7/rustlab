fn nova(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let hue=vec3f(0.497,0.123,0.896);
    let magenta=vec3f(1.0,0.206,0.587);
    let silver=vec3f(0.74,0.887,1.0);
    let phase=fract(t*0.611+0.526);
    let charge=pow(max(0.0,sin(phase*3.14159)),2.0);
    let center=vec3f(0,0.339+0.017*sin(3.17*t),0);
    let orb=fxBall(ro-center,rd,0.112+0.041*charge);
    var color=fxFloor(ro,rd,hue*0.21,0.319);
    var stop=4.0;
    if orb.x<orb.y {
        let p=ro+rd*orb.x-center;
        let n=normalize(p);
        let grain=fbm3(p*64.1+vec3f(t*1.418));
        color=fxBrass(n,rd,hue)+magenta*(grain+0.41*charge);
        stop=orb.x;
    }
    var light=vec3f(0);
    for(var i=0;i<221;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,41.77));
        let a=f*2.39996+t*0.716;
        let h=(f+0.5)/110.5-1.0;
        let axis=vec3f(fxPolar(a)*sqrt(max(0.0,1.0-h*h)),h).xzy;
        let bend=normalize(cross(axis,vec3f(0,1,0)));
        let reach=0.161+(0.028+0.063*seed)*(0.42+0.79*charge);
        let start=center+0.081*axis;
        let tip=center+axis*reach+bend*(0.016+0.019*sin(t*4.42+f));
        let d=fxTrail(ro,rd,start,tip);
        let width=0.002+0.011*(1.0-d.y);
        let z=d.z-sqrt(max(0.0,width*width-d.x*d.x));
        if d.x<width && z<stop {
            let gleam=0.49+0.51*sqrt(max(0.0,1.0-d.x/width));
            let tint=mix(hue,magenta,seed);
            color=mix(tint,silver,pow(d.y,3.1))*gleam;
            color+=silver*0.37*fxGlow(d.y-charge,0.069);
            stop=z;
        }
        if i%4==0 && dot(tip-ro,rd)<stop+0.005 {
            light+=hue*charge*fxGlow(fxRay(tip-ro,rd),0.0041);
        }
        let age=fract(phase-0.39-0.23*seed);
        let amount=1.0-pow(1.0-age,2.83);
        let r=mix(reach,0.341+0.057*seed,amount);
        let point=center+axis*r+bend*(0.021*sin(f+age*3.71));
        let power=smoothstep(0.0,0.061,age)*(1.0-smoothstep(0.18,0.79,age));
        if dot(point-ro,rd)<stop {
            let trace=fxTrail(ro,rd,point,point-axis*(0.011+0.049*(1.0-age)));
            let tint=mix(magenta,silver,seed);
            light+=tint*power*(fxGlow(fxRay(point-ro,rd),0.0034)+0.41*fxGlow(trace.x,0.0018)*(1.0-trace.y));
            if i%23==0 {light+=magenta*power*fxStar(point-ro,rd,0.0042);}
        }
    }
    return color+light+hue*(0.071+0.091*charge)*fxGlow(fxRay(center-ro,rd),0.163);
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let d=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(nova(ro,normalize(rd-d),t)+nova(ro,normalize(rd+d),t));
}
