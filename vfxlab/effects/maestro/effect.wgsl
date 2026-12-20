// A floating baton draws four beats in space. Gold stars persist at the ictus points.
fn ictus(t: f32) -> vec3f {
    let a=2.79*t;
    return vec3f(0.3*sin(a+0.281),0.313-0.132*cos(2.0*a+2.209)+0.051*sin(a),0.221*cos(a+0.4));
}
fn batonMap(p: vec3f, base: vec3f, end: vec3f) -> vec2f {
    let delta=end-base;
    let t=clamp(dot(p-base,delta)/dot(delta,delta),0.0,1.0);
    let r=length(p-mix(base,end,t));
    let reed=r-0.011+0.0066*t;
    let hilt=fxRod(p,base,mix(base,end,0.237))-0.025;
    let bevel=length(p-mix(base,end,0.246))-0.029;
    let gem=length(p-base)-0.033;
    var h=vec2f(reed,1);
    if hilt<h.x {h=vec2f(hilt,2);}
    if bevel<h.x {h=vec2f(bevel,3);}
    if gem<h.x {h=vec2f(gem,4);}
    return h;
}

fn conduct(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tip=ictus(time);
    let grip=vec3f(0.161+0.068*sin(2.79*time),0.574+0.065*cos(2.79*time),-0.193);
    let gold=vec3f(1.0,0.628,0.132);
    let cyan=vec3f(0.082,0.749,1.0);
    let pearl=vec3f(1,0.899,0.744);
    var rgb=fxFloor(ro,rd,cyan*0.128,0.373);
    let box=boxRange(ro,rd,min(grip,tip)-0.037,max(grip,tip)+0.037);
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<77 && t<box.y;i++){
        let p=ro+rd*t;
        let h=batonMap(p,grip,tip);
        if h.x<0.00036 {
            let e=vec2f(0.00039,-0.00039);
            let n=normalize(e.xxx*batonMap(p+e.xxx,grip,tip).x+e.xyy*batonMap(p+e.xyy,grip,tip).x+
                e.yxy*batonMap(p+e.yxy,grip,tip).x+e.yyx*batonMap(p+e.yyx,grip,tip).x);
            rgb=fxBrass(n,rd,pearl)+pearl*0.19;
            if h.y==2.0 {rgb=fxBrass(n,rd,vec3f(0.21,0.039,0.016));}
            if h.y==3.0 {rgb=fxBrass(n,rd,gold);}
            if h.y==4.0 {rgb=fxBrass(n,rd,cyan)+cyan*0.36;}
            depth=t;
            break;
        }
        t+=h.x*0.94;
    }
    for(var lane=0;lane<5;lane++){
        let g=f32(lane)-2.0;
        var prior=tip;
        var best=7.0;
        var age=0.0;
        for(var i=1;i<=72;i++){
            let w=f32(i)/72.0;
            let q=ictus(time-2.12*w)+vec3f(0,g*0.022,0)*smoothstep(0.0,0.23,w);
            let h=fxTrail(ro,rd,prior,q);
            if h.z<depth && h.x<best {
                best=h.x;
                age=w;
            }
            prior=q;
        }
        let tint=mix(cyan,vec3f(0.547,0.129,1),age);
        rgb+=tint*sqrt(1.0-age)*fxGlow(best,0.0028);
    }
    rgb+=gold*1.52*fxStar(tip-ro,rd,0.0093);
    for(var j=0;j<14;j++){
        let k=f32(j);
        let age=fract((6.22*time-k)/14.0);
        let p=ictus(time-age*14.0/6.22)+vec3f(0,0.022*(f32(j%5)-2.0),0);
        let stem=fxTrail(ro,rd,p,p+vec3f(0,0.054,0));
        let note=fxTrail(ro,rd,p,p+vec3f(-0.013,-0.005,0.008));
        if note.z<depth {rgb+=gold*(1.0-age)*(fxGlow(stem.x,0.0026)+fxGlow(note.x,0.009));}
    }
    for(var j=0;j<43;j++){
        let k=f32(j);
        let age=fract(time*0.76+k*0.618034);
        let point=ictus(time-age*1.31)+vec3f(sin(k),-age*1.66,cos(k*2.41))*age*0.121;
        if dot(point-ro,rd)<depth {rgb+=pearl*0.68*(1.0-age)*fxStar(point-ro,rd,0.0026);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(conduct(ro,normalize(rd+0.23*(du+dv)),time)
             + conduct(ro,normalize(rd-0.23*(du+dv)),time));
}
