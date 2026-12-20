fn mouseSdf(p: vec3f) -> vec2f {
    let q = vec3f(p.xy,abs(p.z));
    let body = (length((p-vec3f(-0.039,0.012,0))/vec3f(0.151,0.089,0.089))-1.0)*0.089;
    let head = (length((p-vec3f(0.119,0.059,0))/vec3f(0.108,0.085,0.083))-1.0)*0.083;
    let snout = (length((p-vec3f(0.21,0.042,0))/vec3f(0.066,0.043,0.047))-1.0)*0.043;
    let ear = q-vec3f(0.067,0.134,0.073);
    let rim = (length(ear/vec3f(0.067,0.07,0.029))-1.0)*0.029;
    let lobe = (length((ear-vec3f(0.012,0.005,0.011))/vec3f(0.047,0.05,0.024))-1.0)*0.024;
    let eye = length(q-vec3f(0.175,0.083,0.062))-0.024;
    let nose = length(p-vec3f(0.275,0.047,0))-0.019;
    let back = fxRod(q,vec3f(-0.107,-0.023,0.05),vec3f(-0.187,-0.094,0.071))-0.029;
    let fore = fxRod(q,vec3f(0.059,-0.008,0.046),vec3f(0.15,-0.054,0.062))-0.021;
    let ankle = fxRod(q,vec3f(-0.189,-0.095,0.073),vec3f(-0.243,-0.106,0.079))-0.017;
    let paw = fxRod(q,vec3f(0.15,-0.054,0.062),vec3f(0.193,-0.052,0.071))-0.015;
    let fur = min(min(body,min(head,snout)),min(rim,min(back,fore)));
    let pink = min(min(ankle,paw),min(lobe,nose));
    var result=vec2f(fur,0);
    if pink<result.x {result=vec2f(pink,1);}
    if eye<result.x {result=vec2f(eye,2);}
    return result;
}

fn mouseTail(s: f32,t: f32) -> vec3f {
    return vec3f(-0.168-0.254*s+0.072*s*s,0.009+0.095*s*sin(5.51*s+0.17*sin(t*21.0)),0.036*s*sin(3.02*s));
}

fn shockRay(ro0: vec3f, rd0: vec3f,t: f32) -> vec3f {
    let shock = pow(max(0.0,cos(t*6.2)),3.0);
    let jitter = 0.018*sin(t*91.1)*shock;
    let origin=vec3f(jitter,0.303+0.031*sin(t*3.61)+jitter,0);
    let r=fxRotate(0.63*sin(t*1.31-2.04));
    let o=ro0-origin;
    let ro=vec3f(r*o.xz,o.y).xzy;
    let rd=vec3f(r*rd0.xz,rd0.y).xzy;
    let spark=vec3f(1.18,0.814,0.051);
    var rgb=fxFloor(ro0,rd0,spark*(0.071+0.147*shock),0.265);
    var block=8.0;
    let range=boxRange(ro,rd,vec3f(-0.279,-0.14,-0.136),vec3f(0.318,0.235,0.136));
    var d=range.x;
    for(var i=0;i<76;i++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let obj=mouseSdf(p);
        if obj.x<0.00041 {
            block=d;
            let e=vec2f(0.00054,0.0);
            let n=normalize(vec3f(mouseSdf(p+e.xyy).x,mouseSdf(p+e.yxy).x,mouseSdf(p+e.yyx).x)-obj.x);
            let light=0.37+0.63*max(0.0,dot(n,normalize(vec3f(-0.42,0.74,0.67))));
            let white = smoothstep(0.013,0.032,-p.y);
            let fur = mix(vec3f(0.417,0.277,0.194),vec3f(0.859,0.711,0.563),white);
            rgb=fur*light*(0.8+0.39*noise3(p*241.0));
            if obj.y==1.0 {rgb=vec3f(0.986,0.437,0.382)*light;}
            if obj.y==2.0 {rgb=vec3f(0.015,0.009,0.021)+fxGlow(length(n-vec3f(0.21,0.49,sign(p.z)*0.851)),0.181);}
            rgb+=spark*pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.74)*(0.24+0.79*shock);
            break;
        }
        d+=obj.x*0.78;
    }
    var tail=mouseTail(0.0,t);
    var stroke=2.0;
    for(var k=1;k<=32;k++){
        let s=f32(k)/32.0;
        let next=mouseTail(s,t);
        let part=fxTrail(ro,rd,tail,next);
        let width=0.012-0.008*s;
        if part.z<block {stroke=min(stroke,part.x/width);}
        tail=next;
    }
    if stroke<1.0 {rgb=vec3f(0.987,0.418,0.376)*(0.89-0.53*stroke);}
    for(var i=0;i<6;i++){
        let f=f32(i%3)-1.0;
        let side=select(-1.0,1.0,i>2);
        let root=vec3f(0.229,0.047+f*0.004,0.036*side);
        let tip=root+vec3f(0.063+0.01*f,f*0.035+jitter,side*0.081);
        let line=fxTrail(ro,rd,root,tip);
        if line.z<block {rgb+=vec3f(0.869,0.665,0.403)*fxGlow(line.x,0.00114)*(1.0-0.5*line.y);}
    }
    for(var i=0;i<8;i++){
        let f=f32(i);
        let a=f*fxTau/8.0+0.12*sin(6.1*t);
        let axis=normalize(vec3f(fxPolar(a),0.61*sin(f*2.4)));
        let start=axis*vec3f(0.218,0.157,0.166);
        var prev=start;
        var energy=0.0;
        for(var j=1;j<=6;j++){
            let x=f32(j)/6.0;
            let noise=hash21(vec2f(f+3.141*f32(j),floor(19.0*t)));
            let bend=vec3f(fxPolar(a+1.5708),0.38)*(noise-0.5)*0.119;
            let point=start+axis*0.152*x+bend;
            let bolt=fxTrail(ro,rd,prev,point);
            if bolt.z<block {energy=max(energy,fxGlow(bolt.x,0.00267)*(1.15-0.6*x));}
            prev=point;
        }
        rgb+=spark*energy*(0.78+0.91*shock);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (shockRay(ro, normalize(rd + diagonal), time)
                + shockRay(ro, normalize(rd - diagonal), time));
}
