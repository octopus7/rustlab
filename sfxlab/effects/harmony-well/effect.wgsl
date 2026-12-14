// Layered jets trace three different time divisions above a resonating pool.
fn fountain(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let sky=vec3f(0.051,0.546,1.0);
    let mint=vec3f(0.048,1.0,0.612);
    let amber=vec3f(1.0,0.546,0.112);
    var rgb=fxFloor(ro,rd,vec3f(0.024,0.151,0.236),0.379);
    let t=fxPlane(ro,rd,vec3f(0,1,0),0.01);
    if t>0.0 {
        let q=(ro+t*rd).xz;
        let r=length(q);
        let a=atan2(q.y,q.x);
        let ripple=abs(fract(14.0*r-1.2*time)-0.5);
        let petal=abs(r-0.184-0.116*sin(4.0*a+0.51*time));
        rgb+=sky*(0.25+0.39*fxGlow(ripple,0.041))*(1.0-smoothstep(0.267,0.361,r));
        rgb+=mint*(0.79*fxGlow(r-0.344,0.0047)+0.46*fxGlow(petal,0.0041));
        let f=fxFold(fxRotate(0.32*time)*q,32.0);
        rgb+=amber*fxGlow(length(f.xy-vec2f(0.362,0)),0.006);
    }
    for(var i=0;i<21;i++){
        let k=f32(i);
        let lane=f32(i%3);
        let dir=fxPolar(k*fxTau/21.0+time*0.48);
        let phase=fract(time*0.68+k*0.189);
        let height=0.294+0.093*lane+0.104*sin((3.1+0.49*lane)*time+4.64*k);
        let tint=select(select(sky,mint,lane==1.0),vec3f(0.86,0.105,0.781),lane==2.0);
        var prior=vec3f(dir.x*0.312,0.013,dir.y*0.312);
        var best=10.0;
        var pulse=0.0;
        for(var j=1;j<=31;j++){
            let u=f32(j)/31.0;
            let radius=0.312*(1.0-u)+0.061*u;
            let d=fxRotate((0.61+0.24*lane)*u)*dir;
            let p=vec3f(radius*d.x,0.013+4.0*height*u*(1.0-u),radius*d.y);
            let h=fxTrail(ro,rd,prior,p);
            if h.x<best {
                best=h.x;
                pulse=exp(-31.0*fract(phase-u));
            }
            if j==15 {
                let v=p-ro;
                rgb+=tint*0.82*fxStar(v,rd,0.006);
                if lane==2.0 {
                    let stem=fxTrail(ro,rd,p,p+vec3f(0.004,0.054,0));
                    rgb+=amber*(fxGlow(stem.x,0.0027)+fxGlow(fxRay(v,rd),0.009));
                }
            }
            prior=p;
        }
        rgb+=tint*(0.275+0.87*pulse)*fxGlow(best,0.0045);
        let point=dir*0.312;
        let ring=fxPlane(ro,rd,vec3f(0,1,0),0.016);
        if ring>0.0 {
            let q=ro+ring*rd;
            rgb+=tint*(1.0-phase)*fxGlow(length(q.xz-point)-0.065*phase,0.0038);
        }
    }
    for(var j=0;j<72;j++){
        let k=f32(j);
        let u=fract(0.721*time+0.61803*k);
        let dir=fxPolar(k*2.4+u*0.76);
        let point=vec3f(dir.x*u*0.32,0.016+u*(1.0-u)*(0.21+0.78*hash21(vec2f(k,4))),dir.y*u*0.32);
        rgb+=mint*0.84*fxGlow(fxRay(point-ro,rd),0.0034);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(fountain(ro,normalize(rd+0.23*(du+dv)),time)
             + fountain(ro,normalize(rd-0.23*(du+dv)),time));
}
