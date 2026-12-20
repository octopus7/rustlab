fn rogueMask(p: vec3f) -> vec3f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let h=fxRotate(-0.27)*(q.xy-vec2f(0.089,0.0));
    let eye=(length(h/vec2f(0.058,0.029))-1.0)*0.029;
    let satin=(length(h/vec2f(0.111,0.068))-1.0)*0.068;
    let nose=max(q.x-0.039,max(-q.y+q.x*0.9-0.094,q.y-0.031));
    let surface=max(min(satin,nose),-eye);
    let z=p.z+1.69*p.x*p.x;
    let shell=max(surface,abs(z)-0.012);
    let pupil=length(vec3f(h.x*1.96,h.y,z+0.019))-0.023;
    return vec3f(min(shell,pupil),select(0.0,1.0,pupil<shell),surface);
}

fn boonOrigin(f: f32,t: f32) -> vec3f {
    let a=f*fxTau/6.0+0.81*t;
    return vec3f(fxPolar(a)*0.251,0.161+0.032*sin(a*2.0+t)).xzy;
}

fn theftPath(start: vec3f, goal: vec3f, age: f32) -> vec3f {
    let curve=vec3f(-0.214,0.51,0.218);
    return mix(mix(start,curve,age),mix(curve,goal,age),age);
}

fn stolenRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let r=fxRotate(0.48*sin(1.11*t-1.86));
    let ro=vec3f(r*ro0.xz,ro0.y).xzy;
    let rd=vec3f(r*rd0.xz,rd0.y).xzy;
    let center=vec3f(0.046*sin(2.13*t),0.468+0.031*cos(2.93*t),0);
    let gold=vec3f(1.51,0.68,0.154);
    let azure=vec3f(0.073,0.509,1.39);
    let loopTime=0.59*t+0.271;
    let age=smoothstep(0.164,0.747,fract(loopTime));
    let gem=theftPath(boonOrigin(1.0,t),center+vec3f(0,0.039,0.046),age);
    let segment=boxRange(ro-center,rd,vec3f(-0.224,-0.119,-0.088),vec3f(0.224,0.127,0.028));
    var rgb=fxFloor(ro0,rd0,azure*0.149,0.263);
    var d=segment.x;
    var block=8.0;
    for(var i=0;i<83;i++){
        if d>segment.y {break;}
        let p=ro+rd*d-center;
        let hit=rogueMask(p);
        if hit.x<0.00043 {
            let e=vec2f(0.00051,0);
            let n=normalize(vec3f(rogueMask(p+e.xyy).x,rogueMask(p+e.yxy).x,rogueMask(p+e.yyx).x)-hit.x);
            let trim=fxBrass(n,rd,gold);
            rgb=vec3f(0.063,0.023,0.141)*(0.54+0.57*noise3(p*181.0))+0.047*trim;
            if hit.z> -0.005 {rgb=trim+gold*0.27;}
            if hit.y>0.5 {rgb=vec3f(0.263,1.36,0.682)+0.19*trim;}
            block=d;
            break;
        }
        d+=hit.x*0.74;
    }
    for(var j=0;j<6;j++){
        let f=f32(j);
        let point=select(boonOrigin(f,t),gem,j==1);
        let hue=select(azure,gold,j==1);
        let fade=select(1.0,smoothstep(0.0,0.093,fract(loopTime))*(1.0-smoothstep(0.869,1.0,fract(loopTime))),j==1);
        let span=fxBall(ro-point,rd,0.039*fade);
        if span.x<span.y && span.x<block {
            let n=normalize(ro+rd*span.x-point);
            rgb=fxBrass(n,rd,hue)*0.64+hue*0.37;
            block=span.x;
        }
        if dot(point-ro,rd)<block+0.04 {
            rgb+=hue*fxGlow(fxRay(point-ro,rd),0.035)*0.31*fade;
            rgb+=vec3f(0.726,0.89,1.02)*fxStar(point-ro+vec3f(-0.012,0.018,0.029),rd,0.0041)*fade;
        }
    }
    var orbit=0.0;
    var tail=boonOrigin(0.0,t);
    for(var k=1;k<=72;k++){
        let f=f32(k)/12.0;
        let point=boonOrigin(f,t);
        let trail=fxTrail(ro,rd,tail,point);
        if trail.z<block {orbit=max(orbit,fxGlow(trail.x,0.0021));}
        tail=point;
    }
    rgb+=azure*orbit*0.39;
    var prev=gem;
    var energy=0.0;
    for(var k=1;k<=32;k++){
        let life=f32(k)/32.0;
        let point=theftPath(boonOrigin(1.0,t),center+vec3f(0,0.039,0.046),age*(1.0-life));
        let trail=fxTrail(ro,rd,prev,point);
        if trail.z<block {energy=max(energy,fxGlow(trail.x,0.0048)*(1.0-life));}
        prev=point;
    }
    rgb+=gold*energy*sin(3.14159*age);
    for(var i=0;i<16;i++){
        let f=f32(i);
        let life=fract(t*1.24+hash21(vec2f(f,4.1)));
        let origin=theftPath(boonOrigin(1.0,t),center+vec3f(0,0.039,0.046),age*(1.0-life));
        let point=origin+vec3f(fxPolar(f*2.4+life*5.2)*(0.013+life*0.063),0);
        if dot(point-ro,rd)<block {rgb+=gold*fxStar(point-ro,rd,0.0023)*sin(life*3.14159)*sin(age*3.14159);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (stolenRay(ro, normalize(rd + diagonal), time)
                + stolenRay(ro, normalize(rd - diagonal), time));
}
