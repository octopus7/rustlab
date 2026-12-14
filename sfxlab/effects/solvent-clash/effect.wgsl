fn collide(p: vec3f,t: f32,surge: f32) -> f32 {
    let u=abs(p.x);
    let s=sign(p.x);
    let turn=15.8*u+t*5.15;
    let off=vec2f(s*cos(5.33*u+t*1.7),sin(7.1*u-2.17*t))*0.049*smoothstep(0.0,0.391,u);
    let jet=fxRotate(turn)*(p.yz-off);
    let twist=fxFold(jet,3.0);
    let gap=0.016+0.14*u;
    let radius=(0.025+0.006*sin(56.0*u+t*13.9+twist.z*2.09))*(1.0-smoothstep(0.295,0.43,u));
    let nozzle=length(twist.xy-vec2f(gap,0))-radius;
    let reaction=length(p*vec3f(1.31,1,1))-0.082-surge*0.043;
    let smoothness=max(0.0,1.0-abs(reaction-nozzle)/0.051);
    return min(reaction,nozzle)-0.01275*smoothness*smoothness;
}

fn splash(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let phase=fract(t*1.05+0.03);
    let surge=0.5+0.5*cos(fxTau*phase);
    let blue=vec3f(0.05,0.58,1.0);
    let lime=vec3f(0.52,1.0,0.043);
    let flash=vec3f(0.65,1.0,0.89);
    var c=fxFloor(ro,rd,flash*(0.043+0.14*surge),0.29);
    let tilt=fxRotate(0.21+0.23*sin(1.7*t));
    let turn=fxRotate(0.28*sin(1.45*t));
    let r=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(tilt*vec2f(r.x,ro.y-0.311),r.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let bounds=vec3f(0.43,0.16,0.16);
    let range=boxRange(o,d,-bounds,bounds);
    var depth=range.x;
    var limit=8.0;
    var aura=0.0;
    for(var i=0;i<95 && depth<range.y;i++){
        let p=o+d*depth;
        let sd=collide(p,t,surge);
        aura=max(aura,0.081*exp(-43.0*abs(sd)));
        if sd<0.00043 {
            limit=depth;
            let e=vec2f(0.001,-0.001);
            let n=normalize(e.xyy*collide(p+e.xyy,t,surge)+e.yyx*collide(p+e.yyx,t,surge)
                            +e.yxy*collide(p+e.yxy,t,surge)+e.xxx*collide(p+e.xxx,t,surge));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.4);
            let dye=mix(blue,lime,smoothstep(-0.053,0.053,p.x));
            let pulse=sin(56.0*abs(p.x)+13.9*t)*0.11;
            let stripe=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.82,0.55,0.49)))),24.0);
            c=fxBrass(n,d,dye)*0.51+dye*(0.27+pulse+edge*0.42)+flash*(0.48*stripe+0.49*edge);
            c+=flash*exp(-20.0*abs(p.x))*(0.19+0.39*surge);
            break;
        }
        depth+=sd*0.53;
    }
    c+=flash*aura;
    let g=fxRay(-o,d);
    c+=flash*fxGlow(g,0.058+0.027*surge)*0.38;
    c+=fxStar(-o,d,0.009)*flash*surge;
    for(var i=0;i<105;i++){
        let f=f32(i);
        let rnd=hash21(vec2f(f*11.79,21.36));
        let age=fract(t*(0.75+0.32*rnd)+f*0.6193);
        let dir=fxPolar(f*2.39996+age*0.44);
        let side=0.49*sin(f*8.417+3.1);
        let q=vec3f(side,dir)*(0.061+age*(0.153+0.18*rnd));
        let p=q-vec3f(0,0.099*age*age,0);
        let delta=p-o;
        if dot(delta,d)>limit {continue;}
        let tint=mix(blue,lime,0.5+side);
        let width=(0.0027+0.0071*rnd)*(1.0-age*age);
        let trail=fxTrail(o,d,p,p-q*(0.063+0.18*age));
        c+=tint*fxGlow(trail.x,0.001+0.47*width)*0.43*(1.0-trail.y)*(1.0-age);
        c+=tint*fxGlow(fxRay(delta,d)-width,0.0017)*sin(age*3.14159)*0.86;
        if i%6==0 {c+=flash*fxStar(delta,d,0.0027)*sin(age*3.14159);}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.239;
    return 0.5*(splash(ro,normalize(rd+delta),time)+splash(ro,normalize(rd-delta),time));
}
