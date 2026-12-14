// The pulse transfers from hoop to hoop, returning after the far hoop answers.
fn chamber(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let spin=fxRotate(-0.63+0.36*sin(1.62*time));
    let tilt=fxRotate(-0.193-0.13*cos(2.08*time));
    let q=ro-fxCenter;
    let a=vec3f(spin*q.xz,q.y).xzy;
    let b=vec3f(spin*rd.xz,rd.y).xzy;
    let o=vec3f(tilt*a.xy,a.z);
    let d=vec3f(tilt*b.xy,b.z);
    let blue=vec3f(0.071,0.366,1);
    let mint=vec3f(0.017,1.0,0.716);
    let gold=vec3f(1.0,0.674,0.231);
    let charge=fract(0.623*time+0.21);
    let pos=1.0-abs(charge*2.0-1.0);
    let orb=vec3f((pos-0.5)*0.662,0,0);
    var rgb=fxFloor(ro,rd,blue*0.229,0.417);
    for(var i=0;i<9;i++){
        let k=f32(i);
        let u=k/8.0;
        let x=(u-0.5)*0.662;
        let power=exp(-8.0*abs(u-pos));
        let r=0.132+0.052*cos(u*fxTau)+0.068*power;
        let tint=mix(blue,mint,u);
        var prior=vec3f(x,r,0);
        var best=8.0;
        for(var j=1;j<=44;j++){
            let theta=fxTau*f32(j)/44.0;
            let p=vec3f(x,fxPolar(theta)*r);
            let h=fxTrail(o,d,prior,p);
            best=min(best,h.x);
            prior=p;
        }
        rgb+=tint*(0.27+0.88*power)*fxGlow(best,0.006);
        let t=fxPlane(o,d,vec3f(1,0,0),x);
        if t>0.0 {
            let v=(o+t*d).yz;
            let radius=length(v);
            let f=fxFold(fxRotate(k+time)*v,16.0);
            rgb+=gold*0.33*fxGlow(radius-r-0.014,0.0027);
            rgb+=gold*0.76*fxGlow(abs(f.y)+abs(f.x-r-0.032)*0.47,0.004);
            if radius<r {rgb+=tint*power*(0.106+0.091*sin(164.0*radius-14.2*time));}
        }
    }
    for(var i=0;i<5;i++){
        let k=f32(i);
        var prior=vec3f(-0.331,0,0);
        var near=10.0;
        for(var j=1;j<=47;j++){
            let u=f32(j)/47.0;
            let radius=(0.029+0.052*cos(5.3*time+9.7*u))*sin(3.14159*u);
            let dir=fxPolar(k*1.2566+u*8.36-time*4.8);
            let p=vec3f(0.662*u-0.331,radius*dir);
            let h=fxTrail(o,d,prior,p);
            near=min(near,h.x);
            prior=p;
        }
        rgb+=mint*0.38*fxGlow(near,0.0031);
    }
    let v=orb-o;
    rgb+=gold*fxStar(v,d,0.017)+mint*0.59*fxGlow(fxRay(v,d),0.057);
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(chamber(ro,normalize(rd+0.23*(du+dv)),time)
             + chamber(ro,normalize(rd-0.23*(du+dv)),time));
}
