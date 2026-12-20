fn puff(p: vec3f, scale: vec3f) -> f32 {
    return (length(p/scale)-1.0)*min(min(scale.x,scale.y),scale.z);
}

fn lamb(p: vec3f, phase: f32) -> vec2f {
    let q=vec3f(p.x,p.y,abs(p.z));
    let cloud=puff(p,vec3f(0.106,0.081,0.079));
    var wool=cloud;
    if cloud<0.045 {
        let folded=fxFold(vec2f(p.x*0.81,p.y),8.0);
        let curl=length(vec3f(folded.x-0.063,folded.y,q.z-0.026))-0.038;
        let tuft=length(vec3f(folded.x-0.039,folded.y,q.z-0.062))-0.029;
        wool=min(wool,min(curl,tuft));
    }
    let head=puff(q-vec3f(0.107,0.024,0),vec3f(0.044,0.054,0.052));
    let crown=puff(q-vec3f(0.101,0.072,0),vec3f(0.045,0.025,0.055));
    let ear=puff(q-vec3f(0.111,0.051,0.054),vec3f(0.012,0.016,0.035));
    let snout=puff(q-vec3f(0.136,-0.001,0),vec3f(0.027,0.027,0.038));
    let eye=length(q-vec3f(0.134,0.034,0.037))-0.011;
    let dotEye=length(q-vec3f(0.14,0.035,0.044))-0.0051;
    let tail=length(q-vec3f(-0.125,0.031,0))-0.026;
    let swing=sin(phase*13.8+sign(p.z)*1.7+sign(p.x)*2.4);
    let leg=fxRod(vec3f(abs(q.x),q.y,q.z),vec3f(0.057,-0.033,0.036),
                 vec3f(0.072+0.028*swing,-0.111+0.021*cos(phase*17.0),0.043))-0.014;
    var h=vec2f(min(min(wool,crown),tail),1.0);
    let dark=min(min(head,leg),min(snout,ear));
    if dark<h.x {h=vec2f(dark,2);}
    if eye<h.x {h=vec2f(eye,3);}
    if dotEye<h.x {h=vec2f(dotEye,2);}
    return h;
}

fn fence(p: vec3f) -> vec2f {
    let u=vec3f(p.x,p.y,abs(p.z));
    let tower=fxBox(u-vec3f(0,0.121,0.172),vec3f(0.022,0.126,0.022))-0.003;
    let plank=fxBox(vec3f(u.x,abs(u.y-0.125)-0.047,u.z),vec3f(0.02,0.019,0.182))-0.003;
    let top=length(u-vec3f(0,0.267,0.172))-0.028;
    let knob=length(vec2f(length(u.xz-vec2f(0,0.172))-0.027,abs(u.y-0.129)-0.094))-0.005;
    let wood=min(tower,plank);
    return select(vec2f(wood,4),vec2f(min(top,knob),5),min(top,knob)<wood);
}

fn countRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(-0.47+0.08*sin(1.5*time));
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let gold=vec3f(1.0,0.69,0.22);
    let violet=vec3f(0.31,0.21,0.87);
    var color=fxFloor(ro,rd,vec3f(0.12,0.11,0.37),0.34);
    var limit=8.0;
    for(var j=0;j<4;j++) {
        let f=f32(j);
        let age=fract(time*0.31+f/3.0+0.88);
        let x=2.0*age-1.0;
        let pos=vec3f(0.434*x,0.476-0.393*x*x,0.048*sin(4.0*age+f));
        let angle=fxRotate(0.86*x);
        let scale=max(0.001,1.0-0.62*abs(x)-0.39*smoothstep(0.68,1.0,abs(x)));
        if scale<0.016 && j!=3 {continue;}
        let orig=select(vec3f(angle*(o-pos).xy,o.z-pos.z)/scale,o,j==3);
        let dir=select(vec3f(angle*d.xy,d.z),d,j==3);
        let factor=select(scale,1.0,j==3);
        var bounds=fxBall(orig,dir,0.207);
        if j==3 {bounds=boxRange(orig,dir,vec3f(-0.068,-0.02,-0.208),vec3f(0.068,0.32,0.208));}
        var t=bounds.x;
        for(var k=0;k<80 && t<min(bounds.y,limit/factor);k++){
            let p=orig+dir*t;
            var hit=vec2f(0);
            if j==3 {hit=fence(p);} else {hit=lamb(p,age);}
            if hit.x<0.0004 {
                limit=t*factor;
                let e=vec2f(0.00053,-0.00053);
                var n=vec3f(0);
                if j==3 {
                    n=normalize(e.xyy*fence(p+e.xyy).x+e.yyx*fence(p+e.yyx).x+
                                e.yxy*fence(p+e.yxy).x+e.xxx*fence(p+e.xxx).x);
                } else {
                    n=normalize(e.xyy*lamb(p+e.xyy,age).x+e.yyx*lamb(p+e.yyx,age).x+
                                e.yxy*lamb(p+e.yxy,age).x+e.xxx*lamb(p+e.xxx,age).x);
                }
                let key=0.45+0.54*max(0.0,dot(n,normalize(vec3f(0.27,0.85,0.54))));
                let rim=pow(1.0-clamp(-dot(n,dir),0.0,1.0),2.46);
                let wool=vec3f(0.91,0.85,1.0)*(0.84+0.24*noise3(p*341.0));
                color=wool*key+violet*rim*0.61+0.11;
                if hit.y>1.5 {color=vec3f(0.207,0.159,0.301)*key+0.11*rim;}
                if hit.y>2.5 {color=vec3f(1.0,0.97,0.84);}
                if hit.y>3.5 {
                    color=vec3f(0.29,0.16,0.42)*key*(0.7+0.51*noise3(p*vec3f(126,10,107)));
                    let pattern=abs(abs(fract(p.z*12.0+0.5)-0.5)-0.21)+abs(abs(p.y-0.125)-0.047)*9.1;
                    color+=gold*0.76*fxGlow(pattern,0.056);
                    color+=gold*fxGlow(abs(abs(p.y-0.125)-0.047)-0.017,0.0018)*0.41;
                    if hit.y>4.5 {color=fxBrass(n,dir,gold)+gold*0.23;}
                }
                break;
            }
            t+=hit.x*0.76;
        }
    }
    for(var j=0;j<36;j++){
        let f=f32(j);
        let x=2.0*fract(time*0.31+f*0.618034)-1.0;
        let offset=vec3f(x*0.434,0.431-0.342*x*x+0.092*sin(13.0*f),0.15*cos(f*2.4))-o;
        if dot(offset,d)<limit {
            color+=mix(gold,vec3f(0.66,0.48,0.99),hash21(vec2f(f,2.35)))*
                fxStar(offset,d,0.002+0.0031*hash21(vec2f(f,2.85)))*(1.0-x*x);
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(countRay(ro, normalize(rd+offset), time) + countRay(ro, normalize(rd-offset), time));
}
