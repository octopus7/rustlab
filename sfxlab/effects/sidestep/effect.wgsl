fn dodgePoint(k: f32) -> vec3f {
    let x=fract(k);
    let hop=sin(3.14159*smoothstep(0.19,0.889,x));
    return vec3f(0.137*hop,0.236+0.226*hop,0.143*hop*cos(3.14159*floor(k)));
}

fn dodgeRay(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let aqua=vec3f(0.064,0.803,1.231);
    let red=vec3f(1.487,0.071,0.038);
    let cycle=0.778*t+0.073;
    let q=fract(cycle);
    let pos=dodgePoint(cycle);
    var rgb=fxFloor(ro,rd,aqua*0.113,0.261);
    let spirit=fxBall(ro-pos,rd,0.092);
    var block=8.0;
    if spirit.x<spirit.y {
        block=spirit.x;
        let n=normalize(ro+rd*block-pos);
        rgb=fxBrass(n,rd,aqua)*0.39+aqua*0.591;
        let eye=abs(n.y-0.213-0.49*(abs(n.x)-0.342));
        if eye<0.064 && abs(abs(n.x)-0.341)<0.229 && n.z>0.0 {rgb=vec3f(0.009,0.061,0.149);}
    }
    for(var i=1;i<=9;i++){
        let f=f32(i)/9.0;
        let p=dodgePoint(cycle-0.267*f);
        if dot(p-ro,rd)<block {
            let shell=fxRay(p-ro,rd)-0.089;
            rgb+=aqua*fxGlow(shell,0.0029)*(1.0-f)*0.49;
        }
    }
    let head=vec3f(0.942*q-0.462,0.231,0.023);
    let fade=smoothstep(0.023,0.229,q)*(1.0-smoothstep(0.798,0.971,q));
    let ray=fxTrail(ro,rd,head-vec3f(0.209,0,0),head);
    if ray.z<block {rgb+=red*fxGlow(ray.x,0.0093)*ray.y*fade;}
    rgb+=red*fxStar(head-ro,rd,0.012)*fade;
    rgb+=vec3f(1.18,0.512,0.217)*fxGlow(fxRay(head-ro,rd),0.012)*fade;
    for(var i=0;i<34;i++){
        let f=f32(i);
        let u=fract(2.3*t+hash21(vec2f(f,1.47)));
        let pt=head+vec3f(-0.241*u,fxPolar(f*2.4)*0.061*u);
        if dot(pt-ro,rd)<block {
            rgb+=vec3f(1.271,0.386,0.083)*fxGlow(fxRay(pt-ro,rd),0.0021)*sin(u*3.14)*fade;
        }
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.003);
    if plane>0.0 {
        let p=ro+plane*rd;
        let radius=length(p.xz)-0.109-0.139*sin(q*3.14159);
        rgb+=aqua*fxGlow(radius,0.0038)*0.63;
    }
    for(var i=0;i<16;i++){
        let f=f32(i);
        let v=fract(t+f*0.553);
        let point=dodgePoint(cycle-0.273*v)+vec3f(fxPolar(2.4*f+2.1*v)*0.132,0.038*sin(f));
        rgb+=aqua*fxStar(point-ro,rd,0.0024)*sin(3.14159*v)*0.61;
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (dodgeRay(ro, normalize(rd + diagonal), time)
                + dodgeRay(ro, normalize(rd - diagonal), time));
}
