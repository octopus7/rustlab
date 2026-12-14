// Seven little voices jump from a staircase one syllable apart.
fn pitch(i: f32) -> vec3f {
    return 0.048+0.901*pow(vec3f(0.5)+0.5*cos(vec3f(0,-2.0944,2.0944)+0.801*i),vec3f(1.63));
}
fn landing(i: f32) -> vec3f {
    let dir=fxPolar(2.86-0.432*i);
    return vec3f(0.312*dir.x,0.064+i*0.051,0.30*dir.y-0.163);
}

fn chorus(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let angle=fxRotate(0.24*sin(time*1.14));
    let o=vec3f(angle*ro.xz,ro.y).xzy;
    let d=vec3f(angle*rd.xz,rd.y).xzy;
    var rgb=fxFloor(ro,rd,vec3f(0.154,0.096,0.143),0.358);
    var depth=10.0;
    let gold=vec3f(1.0,0.624,0.116);
    let clock=time*3.82;
    for(var i=0;i<7;i++){
        let k=f32(i);
        let step=landing(k);
        let tint=pitch(k);
        let phase=fract((clock-k)/7.0);
        let jump=pow(max(0.0,sin(3.14159*min(1.0,phase*2.61))),1.19);
        let p=step+vec3f(0,0.063+0.15*jump+0.008*sin(6.82*time+k),0);
        let box=boxRange(o-step,d,vec3f(-0.055,-0.027,-0.064),vec3f(0.055,0,0.064));
        if box.y>box.x && box.x<depth {
            let q=o-step+d*box.x;
            rgb=0.36*tint+gold*0.69*exp(-146.0*abs(q.y+0.017));
            if abs(q.y)<0.001 {rgb=tint*0.86+0.087;}
            depth=box.x;
        }
        let axes=vec3f(0.053-0.006*jump,0.051+0.012*jump,0.048);
        let h=fxBall((o-p)/axes,normalize(d/axes),1.0);
        let t=h.x/length(d/axes);
        if h.x<h.y && t<depth {
            let q=o+t*d-p;
            let n=normalize(q/(axes*axes));
            let lit=0.72+0.28*dot(n,normalize(vec3f(-0.37,0.78,0.67)));
            rgb=tint*lit+0.41*fxBrass(n,d,tint);
            if q.z>0.0 {
                let eye=length(vec2f(abs(q.x)-0.018,(q.y-0.012)*0.58));
                let mouth=length(vec2f(q.x,(q.y+0.009)/(0.41+1.21*jump)));
                let ink=min(eye-0.0046,mouth-0.009);
                rgb=mix(rgb,vec3f(0.043,0.008,0.045),1.0-smoothstep(-0.001,0.001,ink));
                let blush=vec2f(abs(q.x)-0.028,q.y+0.002);
                rgb+=vec3f(0.37,0.021,0.077)*exp(-17000.0*dot(blush,blush));
            }
            depth=t;
        }
        let bead=p+vec3f(0,axes.y+0.005,0);
        let b=fxBall(o-bead,d,0.011);
        if b.x<b.y && b.x<depth {
            rgb=fxBrass(normalize(o+d*b.x-bead),d,gold);
            depth=b.x;
        }
    }
    for(var i=0;i<7;i++){
        let k=f32(i);
        let step=landing(k);
        let tint=pitch(k);
        let age=fract((clock-k)/7.0);
        let wave=fxPlane(o,d,vec3f(0,1,0),step.y+0.003);
        if wave>0.0 && wave<depth {
            let p=o+d*wave-step;
            rgb+=tint*exp(-9.0*age)*fxGlow(length(p.xz)-0.057-0.27*age,0.0067);
        }
        for(var j=0;j<13;j++){
            let m=f32(j);
            let u=fract(age+0.071*m);
            let dir=fxPolar(m*2.4+time);
            let point=step+vec3f(0.069*dir.x,0.081+u*0.211,0.078*dir.y);
            if dot(point-o,d)<depth {rgb+=tint*exp(-3.4*age)*(1.0-u)*fxStar(point-o,d,0.0039);}
        }
        let post=fxTrail(o,d,step-vec3f(0,0.026,0),vec3f(step.x,0.002,step.z));
        if post.z<depth {rgb+=tint*0.56*fxGlow(post.x,0.0057);}
        let base=fxPlane(o,d,vec3f(0,1,0),0.003);
        if base>0.0 && base<depth {
            let r=length((o+base*d-step).xz);
            rgb+=tint*(0.33*fxGlow(r-0.042,0.0021)+0.25*exp(-317.0*r*r));
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(chorus(ro,normalize(rd+0.23*(du+dv)),time)
             + chorus(ro,normalize(rd-0.23*(du+dv)),time));
}
