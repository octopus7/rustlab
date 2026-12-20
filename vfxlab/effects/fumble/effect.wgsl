fn gloveShape(p: vec3f,t: f32) -> vec2f {
    let q=p-vec3f(-0.041,0.194,0);
    let palm=(length(q/vec3f(0.119,0.041,0.109))-1.0)*0.041;
    let cuff=max(length(q.yz)-0.071,abs(q.x+0.124)-0.041);
    let band=length(vec2f(length(q.yz)-0.067,q.x+0.159))-0.011;
    let thumb=fxRod(q,vec3f(-0.054,0.003,0.058),vec3f(-0.003,0.068,0.138))-0.029;
    var shape=min(palm,thumb);
    for(var i=0;i<4;i++){
        let f=f32(i)-1.5;
        let twitch=sin(t*5.13+f);
        let root=vec3f(0.054,0.006,f*0.045);
        let joint=vec3f(0.136,0.004+0.021*twitch,f*0.051);
        let tip=joint+vec3f(0.061-0.018*abs(f),0.058+0.031*twitch,0.004*f);
        shape=min(shape,min(fxRod(q,root,joint)-0.023,fxRod(q,joint,tip)-0.021));
    }
    var hit=vec2f(shape,0);
    if cuff<hit.x {hit=vec2f(cuff,1);}
    if band<hit.x {hit=vec2f(band,2);}
    return hit;
}

fn droppedBall(f: f32,t: f32) -> vec3f {
    let age=fract(0.73*t+0.33333*f);
    let toss=sin(3.14159*age);
    let miss=smoothstep(0.63,0.977,age);
    return vec3f(-0.079+0.174*toss-0.069*age+0.206*miss+0.136*(f-1.0)*toss,0.231+0.334*toss-0.188*miss,0.162*sin(6.283*age+f*1.53)+0.141*miss);
}

fn jesterRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let rot=fxRotate(0.55*sin(1.16*t-1.97)+0.26);
    let ro=vec3f(rot*ro0.xz,ro0.y).xzy;
    let rd=vec3f(rot*rd0.xz,rd0.y).xzy;
    let tilt=fxRotate(0.33*sin(4.2*t));
    let origin=vec2f(-0.097,0.194);
    let local=vec3f(tilt*(ro.xy-origin)+origin,ro.z);
    let dir=vec3f(tilt*rd.xy,rd.z);
    let gold=vec3f(1.34,0.69,0.137);
    let range=boxRange(local,dir,vec3f(-0.236,0.093,-0.174),vec3f(0.218,0.347,0.196));
    var rgb=fxFloor(ro0,rd0,vec3f(0.156,0.061,0.073),0.261);
    var block=8.0;
    var d=range.x;
    for(var k=0;k<74;k++){
        if d>range.y {break;}
        let p=local+dir*d;
        let obj=gloveShape(p,t);
        if obj.x<0.00047 {
            let e=vec2f(0.00052,0);
            let n=normalize(vec3f(gloveShape(p+e.xyy,t).x,gloveShape(p+e.yxy,t).x,gloveShape(p+e.yyx,t).x)-obj.x);
            let key=0.341+0.679*max(0.0,dot(n,normalize(vec3f(0.19,0.79,0.61))));
            rgb=vec3f(0.849,0.868,1.04)*key*(0.94+0.102*noise3(p*186.0));
            if p.x>0.026 && p.x<0.035 {rgb*=vec3f(0.59,0.39,0.761);}
            if obj.y==1.0 {
                rgb=vec3f(0.271,0.091,0.562)*key;
                let frill=fxFold(p.yz-vec2f(0.194,0),8.0);
                let pattern=abs(abs(p.x+0.165)+abs(frill.y)-0.017);
                rgb+=gold*fxGlow(pattern,0.00148);
            }
            if obj.y==2.0 {rgb=fxBrass(n,dir,gold);}
            block=d;
            break;
        }
        d+=obj.x*0.87;
    }
    let tones=array<vec3f,3>(vec3f(1.28,0.087,0.21),vec3f(0.083,0.791,1.21),gold);
    for(var j=0;j<3;j++){
        let f=f32(j);
        let hue=tones[j];
        let age=fract(0.73*t+f*0.33333);
        let fade=smoothstep(0.0,0.101,age)*(1.0-smoothstep(0.908,0.997,age));
        let center=droppedBall(f,t);
        let ball=fxBall(ro-center,rd,0.052*fade);
        if ball.x<ball.y && ball.x<block {
            let n=normalize(ro+rd*ball.x-center);
            let seam=abs(dot(n,normalize(vec3f(0.46,sin(f+t*7.0),cos(f+t*6.3)))));
            rgb=fxBrass(n,rd,hue)*0.67+hue*0.26;
            if seam<0.071 {rgb=fxBrass(n,rd,gold);}
            block=ball.x;
        }
        for(var k=1;k<9;k++){
            let life=f32(k)/9.0;
            let tip=droppedBall(f,t-0.213*life);
            if dot(tip-ro,rd)<block && age>0.156*life {
                rgb+=hue*fxStar(tip-ro,rd,0.0037)*(1.0-life)*fade;
            }
        }
    }
    for(var j=0;j<3;j++){
        let f=f32(j);
        let age=fract(0.73*t+f*0.33333);
        let tip=droppedBall(f,t);
        if dot(tip-ro,rd)<block+0.064 {
            let fade=smoothstep(0.0,0.101,age)*(1.0-smoothstep(0.906,0.998,age));
            rgb+=tones[j]*fxGlow(fxRay(tip-ro,rd),0.041)*0.25*fade;
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (jesterRay(ro, normalize(rd + diagonal), time)
                + jesterRay(ro, normalize(rd - diagonal), time));
}
