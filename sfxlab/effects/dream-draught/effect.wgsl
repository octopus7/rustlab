fn flask(p: vec3f,t: f32) -> vec2f {
    let r=length(p.xz);
    let globe=max(length(p-vec3f(0,0.231,0))-0.169,0.106-p.y);
    let neck=length(vec2f(r,max(abs(p.y-0.411)-0.055,0.0)))-0.054;
    let rim=length(vec2f(r-0.067,p.y-0.451))-0.014;
    let collar=length(vec2f(r-0.086,p.y-0.381))-0.012;
    let foot=length(vec2f(r-0.113,p.y-0.105))-0.013;
    let glass=max(min(globe,neck),p.y-0.448);
    let metal=min(min(foot,collar),rim);
    let rise=0.5+0.5*sin(t*2.16-2.88);
    let q=p-vec3f(0,0.547+0.071*rise,0);
    let arc=length(q*vec3f(1,1,1.94))-0.077;
    let hole=length(q.xy-vec2f(0.029,0.019))-0.064;
    let moon=max(arc,-hole);
    let plug=max(abs(q.y+0.081)-0.014,length(q.xz)-0.037)-0.005;
    let stopper=min(moon,plug);
    return select(vec2f(glass,0),vec2f(min(metal,stopper),1),min(metal,stopper)<glass);
}

fn sleepPotion(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.53*cos(0.89*t));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.027*sin(1.54*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(1.0,0.62,0.159);
    let tint=vec3f(0.32,0.139,0.876);
    let blue=vec3f(0.11,0.38,0.81);
    var c=fxFloor(ro,rd,tint*0.219,0.316);
    let range=boxRange(o,d,vec3f(-0.185,0.071,-0.185),vec3f(0.185,0.71,0.185));
    var depth=range.x;
    var cut=6.0;
    for(var i=0;i<91 && depth<range.y;i++){
        let p=o+d*depth;
        let h=flask(p,t);
        if h.x<0.00035 {
            cut=depth;
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*flask(p+e.xyy,t).x+e.yyx*flask(p+e.yyx,t).x
                            +e.yxy*flask(p+e.yxy,t).x+e.xxx*flask(p+e.xxx,t).x);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),1.91);
            if h.y<0.5 {
                let angle=atan2(p.z,p.x);
                let noise=fbm3(p*22.61+vec3f(1.46*t,0,0));
                let h0=p.y-0.281-0.009*sin(3.0*angle+3.33*t);
                let level=1.0-smoothstep(-0.003,0.003,h0);
                let dye=mix(blue,tint,level);
                c=fxBrass(n,d,dye)*0.41+dye*(0.083+0.83*noise*level+edge*0.52);
                c+=vec3f(0.85,0.69,1.0)*(0.44*edge+0.41*fxGlow(h0,0.0029));
                let star=abs(p.y-0.206)+0.057*abs(sin(angle*5.0))-0.029;
                c+=gold*fxGlow(star,0.0029)*0.86;
                c+=gold*fxGlow(p.y-0.316+0.026*cos(angle*10.0),0.00163)*0.66;
            } else {c=fxBrass(n,d,gold)+gold*select(0.08,0.55,p.y>0.493);}
            break;
        }
        depth+=h.x*0.65;
    }
    var prev=vec3f(0,0.469,0);
    for(var j=0;j<73;j++){
        let f=f32(j);
        let age=f/72.0;
        let side=fxPolar(age*11.34+t*1.37)*(0.049+0.263*age);
        let p=vec3f(side.x,0.451-0.29*age+0.099*sin(6.28*age),side.y);
        let delta=p-o;
        if dot(delta,d)<cut {
            let a0=0.56+0.43*sin(t*3.41-f);
            let line=fxTrail(o,d,p,prev);
            c+=tint*fxGlow(line.x,0.00131)*0.47;
            if j%4==0 {c+=gold*fxStar(delta,d,0.0027+0.0021*a0)*a0;}
        }
        prev=p;
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.224;
    return 0.5*(sleepPotion(ro,normalize(rd+delta),time)+sleepPotion(ro,normalize(rd-delta),time));
}
