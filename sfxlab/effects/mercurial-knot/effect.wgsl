fn knot(a: f32,t: f32) -> vec3f {
    let r=0.226+0.099*cos(3.0*a);
    let p=vec3f(r*fxPolar(2.0*a+0.47*t),0.116*sin(3.0*a));
    return vec3f(p.x,fxRotate(0.37*sin(t*1.39))*p.yz);
}

fn braid(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let o=ro-vec3f(0,0.308,0);
    let silver=vec3f(0.74,0.83,0.96);
    let cold=vec3f(0.023,0.817,0.92);
    let heat=vec3f(1.0,0.392,0.039);
    var c=fxFloor(ro,rd,mix(cold,heat,0.5)*0.19,0.336);
    var a0=knot(0.0,t);
    var cut=7.0;
    var axis=vec3f(0);
    var phase=0.0;
    var halo=vec3f(0.0);
    for(var i=1;i<=122;i++){
        let a=f32(i)*fxTau/122.0;
        let b=knot(a,t);
        let p=fxTrail(o,rd,a0,b);
        let u=a-(1.0-p.y)*fxTau/122.0;
        let pulse=0.5+0.5*cos(6.0*u-5.1*t);
        let radius=0.029+0.011*pulse;
        let tint=mix(cold,heat,0.5+0.5*sin(3.0*u-2.55*t));
        if p.x<radius {
            let depth=p.z-sqrt(max(0.0,radius*radius-p.x*p.x));
            if depth<cut {
                cut=depth;
                axis=mix(a0,b,p.y);
                phase=u;
            }
        }
        halo=max(halo,tint*exp(-39.0*max(0.0,p.x-radius))*0.28);
        a0=b;
    }
    c+=halo;
    if cut<7.0 {
        let hit=o+rd*cut;
        for(var k=0;k<3;k++){
            axis=knot(phase,t);
            let tangent=(knot(phase+0.002,t)-knot(phase-0.002,t))*250.0;
            phase+=dot(hit-axis,tangent)/max(0.001,dot(tangent,tangent));
        }
        let n=normalize(hit-knot(phase,t));
        let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.47);
        let tint=mix(cold,heat,0.5+0.5*sin(3.0*phase-2.55*t));
        let pulse=0.5+0.5*cos(6.0*phase-5.1*t);
        let line=fxGlow(sin(27.0*phase-4.84*t),0.093);
        c=fxBrass(n,rd,mix(silver,tint,0.71))*0.79+tint*(0.117+0.63*edge+0.31*pulse);
        c+=silver*line*0.51;
    }
    for(var j=0;j<49;j++) {
        let f=f32(j);
        let u=f*fxTau/49.0+t*0.71;
        let offset=fxPolar(u*9.0+1.19*t);
        let q=knot(u,t)+vec3f(offset*0.078,0.059*cos(u*3.0+t));
        let delta=q-o;
        if dot(delta,rd)>cut {continue;}
        let tint=mix(cold,heat,0.5+0.5*sin(3.0*u-2.55*t));
        let size=0.0017+0.0011*cos(t*3.41+f);
        c+=tint*fxStar(delta,rd,size);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.228;
    return 0.5*(braid(ro,normalize(rd+delta),time)+braid(ro,normalize(rd-delta),time));
}
