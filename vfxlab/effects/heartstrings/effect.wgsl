// Traveling accents race around a braided heart and pluck the chord stretched through it.
fn loveArc(t: f32, layer: f32, pulse: f32, time: f32) -> vec3f {
    let s=sin(t);
    let x=0.286*s*s*s;
    let y=0.0168*(13.0*cos(t)-5.0*cos(2.0*t)-2.0*cos(3.0*t)-cos(4.0*t))+0.035;
    let braid=layer*2.0944+6.0*t-time*2.96;
    return vec3f(vec2f(x,y)*(1.0+0.14*pulse+0.066*cos(braid)),0.060*sin(braid)+0.055*cos(3.0*t));
}

fn heart(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let beat=fract(time*0.86+0.25);
    let pulse=exp(-11.0*beat)+0.64*exp(-15.0*fract(beat+0.796));
    let spin=fxRotate(0.55*sin(1.83*time));
    let tilt=fxRotate(0.08+0.21*cos(2.04*time));
    let q=ro-vec3f(0,0.338+0.018*sin(2.6*time),0);
    let a=vec3f(spin*q.xz,q.y).xzy;
    let b=vec3f(spin*rd.xz,rd.y).xzy;
    let o=vec3f(a.x,tilt*a.yz);
    let d=vec3f(b.x,tilt*b.yz);
    let rose=vec3f(1,0.021,0.176);
    let peach=vec3f(1.0,0.49,0.113);
    let violet=vec3f(0.79,0.047,0.76);
    var rgb=fxFloor(ro,rd,rose*(0.113+0.24*pulse),0.315);
    for(var lane=0;lane<3;lane++){
        let f=f32(lane);
        let base=select(select(rose,peach,lane==1),violet,lane==2);
        let tint=base+0.114*pulse;
        var nearest=10.0;
        var strength=0.0;
        var previous=loveArc(0.0,f,pulse,time);
        for(var i=1;i<=98;i++){
            let u=f32(i)/98.0;
            let p=loveArc(u*fxTau,f,pulse,time);
            let h=fxTrail(o,d,previous,p);
            if h.x<nearest {
                nearest=h.x;
                let phase=fract(3.0*(u-(1.0-h.y)/98.0)-0.86*time+0.31*f);
                strength=0.59+0.94*exp(-5.4*phase);
            }
            previous=p;
        }
        rgb+=tint*strength*(fxGlow(nearest,0.0061)+0.18*fxGlow(nearest,0.019));
        for(var j=0;j<3;j++){
            let u=(f32(j)+0.86*time-0.31*f)/3.0;
            let point=loveArc(u*fxTau,f,pulse,time);
            rgb+=mix(base,vec3f(1),0.36)*1.21*fxStar(point-o,d,0.0057);
        }
    }
    for(var i=0;i<13;i++){
        let k=f32(i);
        let x=0.038*(k-6.0);
        let t=asin(pow(abs(x)/0.286,1.0/3.0));
        let side=select(1.0,-1.0,x<0.0);
        let start=loveArc(t*side,1.0,pulse,time);
        let end=loveArc((3.14159-t)*side,1.0,pulse,time);
        let age=fract(beat-k/13.0);
        let strike=exp(-6.0*age);
        let tint=mix(peach,rose,k/12.0);
        var last=start;
        var near=10.0;
        for(var j=1;j<=9;j++){
            let u=f32(j)/9.0;
            let point=mix(start,end,u)+vec3f(0.008*cos(23.0*age),0,0.056*sin(27.0*age))*sin(3.14159*u)*strike;
            let h=fxTrail(o,d,last,point);
            near=min(near,h.x);
            last=point;
        }
        rgb+=tint*(0.26+strike)*fxGlow(near,0.0028);
        let bead=mix(start,end,age);
        rgb+=tint*(1.0-age)*fxStar(bead-o,d,0.0043);
    }
    for(var j=0;j<74;j++){
        let k=f32(j);
        let age=fract(beat+0.61803*k);
        let anchor=loveArc(k*2.4,0.0,pulse,time);
        let velocity=vec3f(anchor.x*0.37,0.112+0.048*cos(k*7.9),0.189*sin(k*2.1));
        let spark=anchor+velocity*age;
        rgb+=mix(peach,violet,age)*(1.0-age)*fxGlow(fxRay(spark-o,d),0.0027);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(heart(ro,normalize(rd+0.23*(du+dv)),time)
             + heart(ro,normalize(rd-0.23*(du+dv)),time));
}
