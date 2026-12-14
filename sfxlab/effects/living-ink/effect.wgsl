fn stroke(a: f32) -> vec3f {
    let phase=fxTau*a;
    let q=vec2f(0.225*sin(phase),0.111*sin(phase*2.0));
    return vec3f(q.x+0.013*sin(4.0*phase),0.275+q.y+0.015*cos(phase*3.0),0.118*cos(phase+0.65));
}

fn feather(q: vec3f) -> vec2f {
    let h=clamp((q.y-0.058)/0.314,0.0,1.0);
    let p=q-vec3f(0.066*h*h,0.0,0.037*h*h);
    let nib=max(length(p.xz)-0.003-0.18*p.y,abs(p.y-0.039)-0.039);
    let hoop=length(vec2f(length(p.xz)-0.016,p.y-0.072))-0.005;
    let shaft=max(length(p.xz)-0.0054+0.0029*h,abs(p.y-0.202)-0.164);
    let side=abs(p.x);
    let spread=0.079*pow(max(0.0,sin(3.14159*h)),0.82);
    let fold=p.z+0.27*side+0.22*p.x;
    let ridge=abs(sin(179.0*(p.y-1.07*side)));
    let cut=pow(0.5+0.5*cos(88.0*(p.y-1.15*side)),12.0);
    let vane=max(max(side-spread+0.017*cut,abs(fold)-0.003-0.001*ridge),abs(p.y-0.214)-0.151);
    let gold=min(min(nib,hoop),shaft);
    return select(vec2f(gold*0.73,1),vec2f(vane*0.43,2),vane<gold);
}

fn inkwell(p: vec3f) -> vec2f {
    let r=length(p.xz);
    let prism=fxFold(p.xz,8.0);
    let body=max(prism.x-0.076,abs(p.y-0.065)-0.046)-0.007;
    let neck=max(abs(r-0.042)-0.008,abs(p.y-0.125)-0.020);
    let roll=length(vec2f(r-0.048,p.y-0.144))-0.006;
    let foot=max(r-0.088,abs(p.y-0.012)-0.009)-0.003;
    let rim=length(vec2f(prism.x-0.078,abs(p.y-0.063)-0.034))-0.006;
    let metal=min(min(rim,foot),min(neck,roll));
    return select(vec2f(body,3),vec2f(metal,1),metal<body);
}

fn penLocal(p: vec3f,t: f32) -> vec3f {
    let phase=t*0.17;
    let q=p-stroke(phase);
    let a=fxRotate(0.319+0.22*cos(phase*fxTau))*q.xy;
    let b=fxRotate(-0.33*sin(t*2.11))*vec2f(a.x,q.z);
    return vec3f(b.x,a.y,b.y);
}

fn stationery(p: vec3f,t: f32) -> vec2f {
    let pen=penLocal(p,t)*1.075;
    let a=feather(pen);
    let b=inkwell(p-vec3f(-0.227,0,-0.038));
    return select(a,b,b.x<a.x);
}

fn inkRay(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let violet=vec3f(0.52,0.13,1.0);
    let blue=vec3f(0.13,0.63,1.0);
    let brass=vec3f(1.0,0.67,0.16);
    let phase=fract(t*0.17);
    let tip=stroke(phase);
    var color=fxFloor(ro,rd,violet*0.18,0.37);
    let span=boxRange(ro,rd,vec3f(-0.48,0,-0.33),vec3f(0.55,0.87,0.33));
    var depth=span.x;
    var limit=8.0;
    for(var i=0;i<112 && depth<span.y;i++){
        let p=ro+rd*depth;
        let h=stationery(p,t);
        if h.x<0.00036 {
            limit=depth;
            let e=vec2f(0.00045,-0.00045);
            let n=normalize(e.xyy*stationery(p+e.xyy,t).x+e.yyx*stationery(p+e.yyx,t).x
                     +e.yxy*stationery(p+e.yxy,t).x+e.xxx*stationery(p+e.xxx,t).x);
            if h.y<1.5 {color=fxBrass(n,rd,brass);}
            else if h.y<2.5 {
                let q=penLocal(p,t)*1.075;
                let u=clamp((q.y-0.058)/0.314,0.0,1.0);
                let side=abs(q.x-0.066*u*u);
                let fiber=abs(sin(341.0*(q.y-1.13*side)));
                let silk=mix(vec3f(0.54,0.25,0.83),vec3f(0.99,0.94,0.89),u);
                color=silk*(0.71+0.28*fiber)*(0.76+0.24*abs(n.z));
                color+=vec3f(0.87,0.48,0.23)*exp(-abs(u-0.74)*95.0);
            } else {
                color=fxBrass(n,rd,vec3f(0.13,0.056,0.26));
                let local=p-vec3f(-0.227,0.064,-0.038);
                let facet=fxFold(local.xz,8.0);
                let mark=abs(abs(facet.y)+abs(local.y)-0.018);
                color+=brass*0.72*fxGlow(mark,0.0014);
            }
            break;
        }
        depth+=h.x*0.93;
    }
    var a=tip;
    var trail=vec3f(0.0);
    for(var i=1;i<=103;i++) {
        let age=f32(i)/103.0;
        let b=stroke(phase-age);
        let h=fxTrail(ro,rd,a,b);
        a=b;
        if h.z>limit || h.x>0.14 {continue;}
        let u=age+(h.y-1.0)/103.0;
        let width=0.002+0.009*pow(0.5+0.5*cos((phase-u)*fxTau*6.0),2.0);
        let tint=mix(violet,blue,0.5+0.5*sin(10.0*u-3.1*t));
        let intensity=(fxGlow(h.x,width)+0.18*fxGlow(h.x-0.013,0.0016))*(0.21+0.79*(1.0-smoothstep(0.14,1.01,u)));
        trail=max(trail,tint*intensity*1.57);
    }
    color+=trail+vec3f(1.0,0.68,0.31)*fxStar(tip-ro,rd,0.009);
    for(var i=0;i<69;i++) {
        let f=f32(i);
        let age=fract(0.74*t+f*0.618);
        let offset=fxPolar(2.11*f+age*0.7+2.31*hash21(vec2f(f,3.9)))*0.103*age;
        let point=stroke(phase-0.23*age)+vec3f(offset.x,age*(0.137-0.22*age),offset.y);
        let delta=point-ro;
        if dot(delta,rd)<limit {color+=brass*0.65*fxStar(delta,rd,0.00178)*(1.0-age);}
    }
    for(var j=0;j<14;j++){
        let f=f32(j);
        let age=fract(0.83*t+f*0.618);
        let swirl=fxPolar(f*2.31+age*4.0)*0.032;
        let delta=vec3f(-0.227+swirl.x,0.143+0.123*age,-0.038+swirl.y)-ro;
        if dot(delta,rd)<limit {
            color+=violet*fxStar(delta,rd,0.0025)*sin(3.14*age)*0.68;
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.227*(dpdx(rd)+dpdy(rd));
    return 0.5*(inkRay(ro,normalize(rd+shift),time)+inkRay(ro,normalize(rd-shift),time));
}
