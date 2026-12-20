fn fractureField(n:vec3f) -> vec2f {
    let p=n*2.29+0.059*vec3f(noise3(n*17.1),noise3(n*21.2),noise3(n*19.3));
    let base=floor(p);
    var best=vec2f(11.0);
    for(var x=-1;x<=1;x++){
        for(var y=-1;y<=1;y++){
            for(var z=-1;z<=1;z++){
                let c=base+vec3f(f32(x),f32(y),f32(z));
                let seed=c.xy+vec2f(7.1,11.3)*c.z;
                let v=c+vec3f(hash21(seed),hash21(seed+6.13),hash21(seed-1.71))-p;
                let d=dot(v,v);
                if d<best.x {best=vec2f(d,best.x);}
                else if d<best.y {best.y=d;}
            }
        }
    }
    return vec2f(sqrt(best.y)-sqrt(best.x),sqrt(best.x));
}

fn brittleRay(ro0:vec3f,rd0:vec3f,t:f32) -> vec3f {
    let r=fxRotate(t*0.679);
    let o=ro0-vec3f(0,0.318+0.023*sin(2.7*t),0);
    let ro=vec3f(r*o.xz,o.y).xzy;
    let rd=vec3f(r*rd0.xz,rd0.y).xzy;
    let ice=vec3f(0.153,0.516,0.821);
    let gold=vec3f(1.61,0.647,0.121);
    let radius=0.234+0.013*sin(3.7*t);
    let span=fxBall(ro,rd,radius);
    var rgb=fxFloor(ro0,rd0,gold*0.082+ice*0.071,0.243);
    let crack=0.5+0.5*sin(t*1.87-1.6);
    if span.x<span.y {
        for(var j=0;j<2;j++){
            let p=ro+rd*select(span.y,span.x,j==1);
            let n=normalize(p);
            let f=fractureField(n);
            let rim=pow(1.0-abs(dot(n,rd)),1.9);
            let spread=smoothstep(-0.54,0.13,crack*2.0-1.2-n.y);
            let key=fxGlow(f.x,0.019+0.011*crack);
            rgb*=0.61;
            rgb+=ice*(0.059+0.44*rim+0.093*f.y);
            rgb+=gold*key*(0.053+spread)*select(0.249,1.0,j==1);
            if j==1 {rgb+=0.211*fxBrass(n,rd,ice)+gold*fxGlow(f.x,0.034)*fxGlow(crack*2.0-1.2-n.y,0.081);}
        }
    }
    rgb+=ice*fxGlow(fxRay(-ro,rd)-radius,0.0056)*0.51;
    for(var k=0;k<47;k++){
        let f=f32(k);
        let life=fract(t*0.718+hash21(vec2f(f,11.4)));
        let axis=normalize(vec3f(fxPolar(f*2.4),sin(f*3.72)));
        let point=axis*(radius+0.139*life)-vec3f(0,0.098*life*life,0);
        if span.x>span.y || dot(point-ro,rd)<span.x {
            rgb+=gold*fxStar(point-ro,rd,0.0027)*crack*sin(life*3.14159);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (brittleRay(ro, normalize(rd + diagonal), time)
                + brittleRay(ro, normalize(rd - diagonal), time));
}
