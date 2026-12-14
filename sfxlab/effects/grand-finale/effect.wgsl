// Three rockets rise from the stage and blossom into falling quavers.
fn festival(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let gold=vec3f(1.0,0.583,0.147);
    let cyan=vec3f(0.084,0.948,1.0);
    let pink=vec3f(1.0,0.061,0.397);
    let clock=time*0.388+0.101;
    var rgb=fxFloor(ro,rd,vec3f(0.149,0.058,0.116),0.367);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.005);
    if floorT>0.0 {
        let p=(ro+floorT*rd).xz;
        let r=length(p);
        let f=fxFold(fxRotate(-time*0.59)*p,36.0);
        rgb+=gold*(0.28*fxGlow(r-0.299,0.0032)+0.54*fxGlow(length(f.xy-vec2f(0.314,0)),0.0046));
    }
    for(var i=0;i<3;i++){
        let k=f32(i);
        let dir=fxPolar(0.45+2.0944*k+0.43*sin(time));
        let base=vec3f(dir.x*0.17,0.012,dir.y*0.17);
        let age=fract(clock-k/3.0);
        let launch=smoothstep(0.0,0.276,age);
        let burst=clamp((age-0.276)/0.724,0.0,1.0);
        let tint=select(select(pink,cyan,i==1),gold,i==2);
        let origin=base+vec3f(dir.x*0.029,0.365+0.046*k,dir.y*0.029)*launch;
        if floorT>0.0 {
            let q=(ro+floorT*rd-base).xz;
            let r=length(q);
            rgb+=tint*(0.39*fxGlow(r-0.082,0.003)+0.78*exp(-3.2*age)*fxGlow(r-0.31*age,0.006));
            let f=fxFold(fxRotate(time)*q,12.0);
            rgb+=gold*0.65*fxGlow(length(f.xy-vec2f(0.093,0)),0.004);
        }
        let beam=fxTrail(ro,rd,base,origin);
        rgb+=tint*(0.21+beam.y*beam.y)*exp(-7.2*burst)*fxGlow(beam.x,0.0067);
        rgb+=gold*1.08*exp(-7.7*burst)*fxStar(origin-ro,rd,0.014);
        if burst<=0.0 {continue;}
        for(var j=0;j<61;j++){
            let m=f32(j);
            let r=hash21(vec2f(k+8,m));
            let lift=1.0-2.0*(m+0.5)/61.0;
            let a=fxPolar(2.4*m+k)*sqrt(1.0-lift*lift);
            let v=vec3f(a.x,0.83*lift,a.y)*(0.129+0.109*r);
            let p=origin+v*(1.0-exp(-5.2*burst))-vec3f(0,0.293*burst*burst,0);
            let trail=p-v*exp(-4.6*burst)*0.33+vec3f(0,0.027*burst,0);
            let h=fxTrail(ro,rd,p,trail);
            let gain=1.17*pow(1.0-burst,0.81)*smoothstep(0.0,0.138,burst)*smoothstep(0.005,0.066,p.y);
            if j%5==0 {
                let top=p+vec3f(0.009,0.039,0);
                let stem=fxTrail(ro,rd,p+vec3f(0.008,0.002,0),top);
                let flag=fxTrail(ro,rd,top,top+vec3f(0.014,-0.012,0.005));
                rgb+=mix(tint,gold,0.36)*gain*(fxGlow(fxRay(p-ro,rd),0.0086)+fxGlow(min(stem.x,flag.x),0.0022));
            } else {
                rgb+=tint*gain*(fxGlow(h.x,0.0034)+0.56*fxStar(p-ro,rd,0.0033));
            }
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(festival(ro,normalize(rd+0.23*(du+dv)),time)
             + festival(ro,normalize(rd-0.23*(du+dv)),time));
}
