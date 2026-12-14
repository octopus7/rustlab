fn mailNormal(i: f32) -> vec3f {
    let y = 1.0-2.0*(i+0.5)/62.0;
    return vec3f(fxPolar(2.3999632*i)*sqrt(1.0-y*y),y).xzy;
}

fn barbHit(ro: vec3f,rd: vec3f,normal: vec3f,h: f32) -> vec2f {
    let tip=normal*(0.169+h);
    let v=tip-ro;
    let axial=dot(v,normal);
    let angle=dot(rd,normal);
    let ratio=1.0+0.00102/(h*h);
    let a=1.0-angle*angle*ratio;
    let b=axial*angle*ratio-dot(v,rd);
    let c=dot(v,v)-axial*axial*ratio;
    let disc=b*b-a*c;
    if disc<0.0 || abs(a)<1e-6 {return vec2f(8,0);}
    let d=(-b-sqrt(disc))/a;
    let y=axial-angle*d;
    if y<0.0 || y>h {return vec2f(8,0);}
    return vec2f(d,1.0-y/h);
}

fn mailRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let spin=fxRotate(0.617*t);
    let center=vec3f(0,0.325+0.019*sin(2.82*t),0);
    let o=ro0-center;
    let ro=vec3f(spin*o.xz,o.y).xzy;
    let rd=vec3f(spin*rd0.xz,rd0.y).xzy;
    let cycle=0.91*t-0.291;
    let phase=fract(cycle);
    let attack=normalize(vec3f(fxPolar(1.79*floor(cycle)+0.631),0.25).xzy);
    let hue=vec3f(0.134,1.01,0.497);
    let amber=vec3f(1.31,0.437,0.064);
    var rgb=fxFloor(ro0,rd0,hue*0.139,0.277);
    var block=8.0;
    let core=fxBall(ro,rd,0.173);
    if core.x<core.y {
        let n=normalize(ro+rd*core.x);
        let angle=acos(clamp(dot(n,attack),-1.0,1.0));
        let wave=fxGlow(angle-4.23*(phase-0.19),0.137);
        let water=fbm3(n*vec3f(4.7,6.1,4.7)+vec3f(0,t,0));
        rgb=fxBrass(n,rd,vec3f(0.044,0.226,0.139))*0.65+hue*(0.034+water*water*0.31)+amber*wave;
        block=core.x;
    }
    for(var k=0;k<62;k++){
        let n=mailNormal(f32(k));
        let angle=acos(clamp(dot(n,attack),-1.0,1.0));
        let delta=angle-4.23*(phase-0.19);
        let wave=exp(-2.21*delta*delta);
        let h=0.063+0.131*wave+0.016*sin(5.21*t+2.1*f32(k));
        let hit=barbHit(ro,rd,n,h);
        if hit.x<block {
            block=hit.x;
            let p=ro+rd*hit.x;
            let normal=normalize(p-dot(p,n)*n+n*(0.031*0.031/h)*(1.0-hit.y));
            let jade=fxBrass(normal,rd,vec3f(0.091,0.471,0.238));
            rgb=jade*0.72+hue*(0.14+hit.y*hit.y*(0.49+wave));
            rgb+=amber*wave*pow(hit.y,4.0);
            if abs(hit.y-0.151)<0.035 {rgb=fxBrass(normal,rd,vec3f(1.13,0.699,0.161));}
        }
    }
    for(var j=0;j<34;j++){
        let n=mailNormal(f32(j)*1.8);
        let angle=acos(clamp(dot(n,attack),-1.0,1.0));
        let age=clamp((phase-0.11-angle*0.161)*3.41,0.0,1.0);
        let point=n*(0.247+0.168*age);
        let trail=fxTrail(ro,rd,point-0.039*n,point);
        if trail.z<block {
            rgb+=hue*fxGlow(trail.x,0.0023)*trail.y*sin(age*3.14159);
        }
    }
    if phase<0.262 {
        let p=attack*(0.17+max(0.19-phase,0.0)*1.17);
        let delta=p-ro;
        if dot(delta,rd)<block+0.031 {
            let u=min(1.0,phase*5.1)*(1.0-smoothstep(0.205,0.262,phase));
            rgb+=amber*fxStar(delta,rd,0.017)*u;
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (mailRay(ro, normalize(rd + diagonal), time)
                + mailRay(ro, normalize(rd - diagonal), time));
}
