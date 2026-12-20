fn anchorForm(p: vec3f) -> vec2f {
    let q = vec3f(abs(p.x),p.y,p.z);
    let shaft = fxBox(p-vec3f(0,-0.009,0),vec3f(0.021,0.21,0.023))-0.005;
    let eye = length(vec2f(length(p.xy-vec2f(0,0.233))-0.047,p.z))-0.012;
    let arm = max(abs(length(vec2f(p.x,p.y-0.047))-0.257)-0.021,abs(p.z)-0.023);
    let arc = max(arm,p.y+0.066);
    let head = vec3f(fxRotate(0.51)*(q.xy-vec2f(0.219,-0.072)),q.z);
    let fluke = max(max(abs(head.x)+0.552*head.y-0.032,abs(head.z)-0.024),-head.y-0.049);
    let stock = fxBox(p-vec3f(0,0.134,0),vec3f(0.161,0.014,0.019))-0.004;
    let button = length(q-vec3f(0.165,0.134,0))-0.027;
    let collar = max(length(p.xz)-0.031,abs(abs(p.y+0.019)-0.106)-0.013);
    let rivet = length(vec3f(q.x-0.212,q.y+0.087,abs(q.z)-0.025))-0.013;
    let boss = length(vec3f(p.x,p.y-0.134,abs(p.z)-0.02))-0.024;
    let trim = min(min(button,collar),min(eye,min(rivet,boss)));
    let body = min(min(shaft,arc),min(fluke,stock));
    let r = length(p.xz);
    let theta = atan2(p.z,p.x);
    let rope = max(length(vec2f(r-0.031,(fract(p.y*48.0-theta/fxTau)-0.5)/48.0))-0.009,abs(p.y+0.018)-0.049);
    var hit=vec2f(body,0);
    if trim<hit.x {hit=vec2f(trim,1);}
    if rope<hit.x {hit=vec2f(rope,2);}
    return hit;
}

fn anchorRay(ro: vec3f, rd: vec3f,t: f32) -> vec3f {
    let phase=fract(0.473*t+0.178);
    let height = 0.235+0.176*smoothstep(0.57,0.91,phase)*(1.0-smoothstep(0.91,1.0,phase));
    let turn=fxRotate(0.69*sin(1.51*t-2.76));
    let o = ro-vec3f(0,height,0);
    let local = vec3f(turn*o.xz,o.y).xzy;
    let dir = vec3f(turn*rd.xz,rd.y).xzy;
    let tide = vec3f(0.047,0.814,1.021);
    var rgb=fxFloor(ro,rd,tide*0.137,0.267);
    let plane = fxPlane(ro,rd,vec3f(0,1,0),0.004);
    if plane>0.0 {
        let p = ro+rd*plane;
        let r = length(p.xz);
        let ripple = abs(r-0.294+0.007*sin(4.2*t+p.z*19.0)*cos(17.0*p.x));
        rgb+=tide*fxGlow(ripple,0.0031)*(0.41+0.23*cos(7.1*t-11.0*p.z));
        for(var j=0;j<3;j++){
            let age = clamp(phase*1.73-0.141*f32(j),0.0,1.0);
            let wave = r-0.427*age+0.012*sin(22.0*p.z+age*9.0)*cos(17.0*p.x);
            rgb+=tide*fxGlow(wave,0.0056)*(1.0-age)*smoothstep(0.0,0.071,age);
        }
    }
    let span = fxBall(local,dir,0.308);
    var d=span.x;
    var block=8.0;
    for(var k=0;k<92;k++){
        if d>span.y {break;}
        let p=local+dir*d;
        let hit=anchorForm(p);
        if hit.x<0.00047 {
            let e=vec2f(0.00052,0);
            let n=normalize(vec3f(anchorForm(p+e.xyy).x,anchorForm(p+e.yxy).x,anchorForm(p+e.yyx).x)-hit.x);
            let key=0.29+0.71*max(0.0,dot(n,normalize(vec3f(-0.53,0.78,0.56))));
            let steel=fxBrass(n,dir,vec3f(0.483,0.65,0.847));
            rgb=steel*(0.853+0.287*noise3(p*173.0))+vec3f(0.036,0.064,0.089);
            let trim = abs(length(vec2f(p.x,p.y-0.047))-0.252);
            if p.y< -0.098 {rgb+=tide*fxGlow(trim,0.0029)*(0.39+0.25*cos(23.0*p.x+4.8*t));}
            if hit.y==1.0 {rgb=fxBrass(n,dir,vec3f(1.27,0.67,0.17));}
            if hit.y==2.0 {rgb=vec3f(0.849,0.479,0.184)*key;}
            block=d;
            break;
        }
        d+=hit.x*0.76;
    }
    for(var i=0;i<49;i++){
        let f=f32(i);
        let life=clamp(phase*(2.75+0.64*cos(f*2.08)),0.0,1.0);
        let u=fxPolar(2.4*f);
        let h=0.013+(0.61+0.36*cos(f*6.03))*life*(1.0-life);
        let pos=vec3f(u*(0.042+life*(0.28+0.12*sin(f))),h).xzy;
        if dot(pos-ro,rd)<block {
            rgb+=tide*fxStar(pos-ro,rd,0.0029)*sin(3.14159*life);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (anchorRay(ro, normalize(rd + diagonal), time)
                + anchorRay(ro, normalize(rd - diagonal), time));
}
