// A running mallet excites four traveling antinodes in the water.
fn bronzeBowl(p: vec3f, t: f32) -> vec2f {
    let r=length(p.xz);
    let shell=abs(length(vec2f(r,p.y-0.317))-0.26)-0.009;
    let cup=max(shell,max(0.081-p.y,p.y-0.315));
    let foot=max(abs(r-0.136)-0.028,abs(p.y-0.064)-0.026);
    let top=length(vec2f(r-0.26,p.y-0.316))-0.014;
    let cord=length(vec2f(r-0.264,p.y-0.267))-0.0051;
    let braid=length(vec2f(r-0.217,p.y-0.155))-0.006;
    let cushion=length(vec2f(r-0.117,1.8*(p.y-0.028)))-0.049;
    let body=min(cup,foot);
    var h=vec2f(body,1);
    let etch=min(top,min(cord,braid));
    if etch<h.x {h=vec2f(etch,2);}
    if cushion<h.x {h=vec2f(cushion,3);}
    let angle=fxRotate(-2.08*t);
    let m=vec3f(angle*p.xz,p.y).xzy;
    let head=vec3f(0.312,0.318,0);
    let end=vec3f(0.341,0.594,0.122);
    let shaft=fxRod(m,head,end)-0.021;
    let knob=length(m-end)-0.028;
    let felt=fxRod(m,head-vec3f(0.004,0.053,0.019),mix(head,end,0.16))-0.039;
    let collar=min(length(m-mix(head,end,0.262)),length(m-mix(head,end,0.901)))-0.028;
    if min(shaft,knob)<h.x {h=vec2f(min(shaft,knob),4);}
    if felt<h.x {h=vec2f(felt,3);}
    if collar<h.x {h=vec2f(collar,2);}
    return h;
}

fn waterLevel(q: vec2f, phase: f32) -> f32 {
    let angle=atan2(q.y,q.x);
    let r=length(q);
    let crest=sin(4.0*(angle-phase));
    return 0.285+0.013*crest*crest*(r/0.249)+0.007*sin(139.0*r-8.0*phase)+0.002*sin(181.0*r+5.2*phase);
}

fn resonate(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=2.08*time;
    let gold=vec3f(1.0,0.64,0.23);
    let bronze=vec3f(0.70,0.32,0.09);
    let cool=vec3f(0.079,0.842,0.868);
    var rgb=fxFloor(ro,rd,vec3f(0.19,0.109,0.053),0.364);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.001);
    if plane>0.0 {
        let q=(ro+plane*rd).xz;
        let r=length(q);
        let wave=abs(fract(r*10.7-1.64*time)-0.5);
        rgb+=gold*0.43*fxGlow(wave,0.055)*(1.0-smoothstep(0.233,0.428,r));
    }
    let box=boxRange(ro,rd,vec3f(-0.406,0,-0.406),vec3f(0.406,0.631,0.406));
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<101 && t<box.y;i++){
        let p=ro+t*rd;
        let h=bronzeBowl(p,time);
        if h.x<0.00038 {
            let e=vec2f(0.00042,-0.00042);
            var n=normalize(e.xxx*bronzeBowl(p+e.xxx,time).x+e.xyy*bronzeBowl(p+e.xyy,time).x+
                e.yxy*bronzeBowl(p+e.yxy,time).x+e.yyx*bronzeBowl(p+e.yyx,time).x);
            let angle=atan2(p.z,p.x);
            let grain=noise3(p*137.0);
            let lit=0.71+0.29*dot(n,normalize(vec3f(-0.34,0.85,0.42)));
            n=normalize(n+0.043*vec3f(grain-0.5,noise3(p*74.0)-0.5,noise3(p*103.0)-0.5));
            rgb=fxBrass(n,rd,bronze)*(0.84+0.21*grain);
            if h.y==1.0 && length(p.xz)>0.192 {
                let mark=fxFold(p.xz,18.0);
                let y=p.y-0.212;
                let lotus=abs(length(vec2f(abs(mark.y)-0.026,y))-0.025);
                let gem=abs(abs(y)+1.48*abs(mark.y)-0.043);
                let line=abs(abs(y)-0.037);
                let etch=1.0-smoothstep(0.001,0.0034,min(gem,min(lotus,line)));
                rgb=mix(rgb,gold*lit*(1.0+0.43*cos(4.0*(angle-phase))),etch);
            }
            if h.y==2.0 {rgb=fxBrass(n,rd,gold);}
            if h.y==3.0 {rgb=vec3f(0.46,0.018,0.051)*lit*(0.71+0.42*grain);}
            if h.y==4.0 {rgb=vec3f(0.65,0.323,0.083)*lit*(0.54+0.74*noise3(p*vec3f(231,28,231)));}
            depth=t;
            break;
        }
        t+=0.87*h.x;
    }
    if rd.y<0.0 {
        let span=boxRange(ro,rd,vec3f(-0.25,0.274,-0.25),vec3f(0.25,0.309,0.25));
        var z=span.x;
        for(var j=0;j<93 && z<min(span.y,depth);j++){
            let p=ro+z*rd;
            let h=max(p.y-waterLevel(p.xz,phase),length(p.xz)-0.249);
            if h<0.00049 {
                let delta=vec2f(0.001,0.0);
                let grad=vec2f(waterLevel(p.xz+delta.xy,phase)-waterLevel(p.xz-delta.xy,phase),
                    waterLevel(p.xz+delta.yx,phase)-waterLevel(p.xz-delta.yx,phase));
                let n=normalize(vec3f(-grad.x,0.002,-grad.y));
                let edge=pow(1.0-abs(dot(rd,n)),2.0);
                let light=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.38,0.91,0.51)))),8.0);
                rgb=cool*(0.19+0.48*edge+0.28*abs(grad.x)*500.0)+gold*(light+0.081);
                let sweep=fract(1.51*time);
                rgb+=cool*(1.0-sweep)*0.82*fxGlow(length(p.xz)-0.251*(1.0-sweep),0.0045);
                depth=z;
                break;
            }
            z+=h*0.47;
        }
    }
    for(var i=0;i<76;i++){
        let k=f32(i);
        let u=fract(1.59*time+hash21(vec2f(k,3)));
        let rand=hash21(vec2f(k,2));
        let angle=k*fxTau/8.0+phase+0.3927-0.48*u+0.42*u*sin(k*8.9);
        let q=fxPolar(angle)*(0.198-0.145*u*rand);
        let p=vec3f(q.x,0.295+u*(1.0-u)*(0.36+0.772*rand),q.y);
        let delta=p-ro;
        let w=0.0036+0.0068*rand;
        if dot(delta,rd)<depth {
            rgb+=mix(gold,cool,rand)*0.46*fxGlow(fxRay(delta,rd),w);
            let hit=fxBall(-delta,rd,w);
            if hit.x<hit.y {
                let n=normalize(rd*hit.x-delta);
                rgb=fxBrass(n,rd,cool)+0.21*cool;
                depth=hit.x;
            }
        }
    }
    let tip=vec3f(fxPolar(phase)*0.272,0.316).xzy-ro;
    if dot(tip,rd)<depth+0.046 {rgb+=gold*1.4*fxStar(tip,rd,0.008);}
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(resonate(ro,normalize(rd+0.23*(du+dv)),time)
             + resonate(ro,normalize(rd-0.23*(du+dv)),time));
}
