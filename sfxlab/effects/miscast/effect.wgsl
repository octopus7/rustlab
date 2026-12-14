fn miscastPath(u: f32,f: f32,t: f32,collapse: f32) -> vec3f {
    let k = f*2.094395;
    let a = 6.3*u+t*3.0+k;
    let radius = (0.157+0.151*u)*(1.0-0.79*collapse);
    let p = vec3f(fxPolar(a)*radius,(0.257-0.444*u)*(1.0-collapse));
    return vec3f(fxRotate(k+0.62)*p.xy,p.z).xzy;
}

fn crossForm(q: vec3f, scale: f32) -> vec2f {
    let p=vec3f(fxRotate(0.785398)*q.xy,q.z);
    let arm=fxBox(p,vec3f(0.202,0.038,0.029)*scale)-0.003*scale;
    let other=fxBox(p,vec3f(0.038,0.202,0.029)*scale)-0.003*scale;
    let groove=min(abs(abs(p.x)-0.031*scale),abs(abs(p.y)-0.031*scale));
    return vec2f(min(arm,other),groove);
}

fn failedRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let cycle=fract(t*0.713+0.236);
    let collapse=smoothstep(0.293,0.532,cycle);
    let decay=1.0-smoothstep(0.742,0.981,cycle);
    let age=clamp((cycle-0.496)/0.489,0.0,1.0);
    let flash=exp(-800.0*(cycle-0.519)*(cycle-0.519));
    let bloom=smoothstep(0.517,0.62,cycle)*decay;
    let turn=fxRotate(0.96*sin(t*2.1-3.96));
    let o=ro0-vec3f(0,0.329+0.016*sin(t*7.3),0);
    let ro=vec3f(turn*o.xz,o.y).xzy;
    let rd=vec3f(turn*rd0.xz,rd0.y).xzy;
    let blue=vec3f(0.076,0.573,1.28);
    let red=vec3f(1.63,0.063,0.047);
    var rgb=fxFloor(ro0,rd0,mix(blue,red,bloom)*(0.083+0.21*flash),0.294);
    let plane=fxPlane(ro0,rd0,vec3f(0,1,0),0.004);
    if plane>0.0 {
        let p=ro0+rd0*plane;
        let glyph=fxFold(fxRotate(0.81*t)*p.xz,9.0);
        let arc=abs(length(p.xz)-0.226);
        let pin=abs(abs(glyph.x-0.226)+abs(glyph.y)*0.57-0.019);
        let seal=fxGlow(pin,0.0027)+fxGlow(arc,0.0031)*smoothstep(0.026,0.039,abs(glyph.y));
        rgb+=mix(blue,red,bloom)*seal*(0.42+0.51*decay);
    }
    var block=8.0;
    if bloom>0.018 {
        let range=fxBall(ro,rd,0.25);
        var d=range.x;
        for(var i=0;i<56;i++){
            if d>range.y {break;}
            let p=ro+rd*d;
            let obj=crossForm(p,bloom);
            if obj.x<0.00044 {
                block=d;
                let e=vec2f(0.00053,0);
                let n=normalize(vec3f(crossForm(p+e.xyy,bloom).x,crossForm(p+e.yxy,bloom).x,crossForm(p+e.yyx,bloom).x)-obj.x);
                rgb=fxBrass(n,rd,red)*0.77+red*0.41+vec3f(1.16,0.421,0.108)*fxGlow(obj.y,0.0021);
                break;
            }
            d+=obj.x*0.91;
        }
    }
    let spellPower = smoothstep(0.0,0.134,cycle)*(1.0-smoothstep(0.47,0.596,cycle));
    if spellPower>0.001 {
        for(var j=0;j<3;j++){
            let f=f32(j);
            var prev=miscastPath(0.0,f,t,collapse);
            var light=0.0;
            for(var k=1;k<=40;k++){
                let s=f32(k)/40.0;
                let next=miscastPath(s,f,t,collapse);
                let strand=fxTrail(ro,rd,prev,next);
                let flow=0.62+0.43*cos(5.0*s+4.1*t+f);
                light=max(light,fxGlow(strand.x,0.0052+0.003*flow)*(1.0-s*s)*(0.61+flow));
                prev=next;
            }
            let point=miscastPath(0.0,f,t,collapse);
            let tint=mix(blue,vec3f(0.291,1.34,1.03),f*0.5);
            rgb+=tint*(light+fxStar(point-ro,rd,0.0083))*spellPower;
        }
    }
    rgb+=vec3f(1.16,0.86,0.62)*fxStar(-ro,rd,0.027)*flash;
    for(var k=0;k<58;k++){
        let f=f32(k);
        let y=1.0-(f+0.5)/29.0;
        let v=vec3f(fxPolar(2.39996*f)*sqrt(1.0-y*y),y);
        let pos=v*(0.032+sqrt(age)*(0.281+0.108*sin(f*4.32)))-vec3f(0,0.132*age*age,0);
        let ray=fxTrail(ro,rd,pos-v*0.062,pos);
        let energy=sin(3.14159*age)*1.51;
        if ray.z<block {rgb+=blue*fxGlow(ray.x,0.0032)*ray.y*energy;}
    }
    for(var i=0;i<17;i++){
        let f=f32(i);
        let u=fract(hash21(vec2f(f,1.0))+0.72*t);
        let pos=vec3f(fxPolar(f*2.4-3.24*u)*(0.227+0.058*sin(f)),-0.301+0.562*u).xzy;
        if dot(pos-ro,rd)<block {rgb+=blue*fxStar(pos-ro,rd,0.0024)*sin(3.14*u)*0.62;}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (failedRay(ro, normalize(rd + diagonal), time)
                + failedRay(ro, normalize(rd - diagonal), time));
}
