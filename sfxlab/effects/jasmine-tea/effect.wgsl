fn teaTime(p: vec3f,tilt: f32) -> vec2f {
    let cup=p-vec3f(0.167,0.103,0);
    let radius=length(cup.xz);
    let profile=0.091+0.23*cup.y;
    let body=max(abs(radius-profile)-0.006,abs(cup.y)-0.061);
    let foot=length(vec2f(max(radius-0.072,0.0),cup.y+0.061))-0.009;
    let lip=length(vec2f(radius-0.107,cup.y-0.061))-0.005;
    let ear=length(vec2f(length(cup.xy-vec2f(0.11,0))-0.042,cup.z))-0.009;
    let china=min(min(body,foot),min(ear,lip));
    let brew=max(radius-0.095,abs(cup.y-0.039)-0.008);
    let pivot=vec3f(0.131,0.384,0);
    let q=vec3f(fxRotate(tilt)*(p-pivot).xy,p.z)+vec3f(0.261,0.112,0.0);
    let r=length(q.xz);
    let belly=max(length(vec2f(r,q.y*1.14))-0.151,abs(q.y)-0.105);
    let top=length(vec2f(r-0.097,q.y-0.104))-0.012;
    let lid=max(length(vec2f(r,(q.y-0.092)*1.83))-0.098,0.107-q.y);
    let knob=length(vec2f(r,q.y-0.16))-0.021;
    let base=length(vec2f(r-0.079,q.y+0.11))-0.011;
    let handle=length(vec2f(length(q.xy+vec2f(0.145,-0.015))-0.082,q.z))-0.017;
    let start=fxRod(q,vec3f(0.097,-0.042,0),vec3f(0.179,0.009,0))-0.043;
    let arc=fxRod(q,vec3f(0.178,0.009,0),vec3f(0.221,0.097,0))-0.029;
    let end=fxRod(q,vec3f(0.217,0.097,0),vec3f(0.265,0.112,0))-0.024;
    let pot=min(min(min(belly,lid),min(knob,handle)),min(min(top,base),min(start,min(arc,end))));
    var result=select(vec2f(china,1),vec2f(brew,2),brew<china);
    if pot<result.x {result=vec2f(pot,0);}
    return result;
}

fn pour(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let tilt=0.579+0.09*cos(t*2.07);
    let o=ro-vec3f(0.013,0.0,0.0);
    let gold=vec3f(1.0,0.52,0.054);
    let cream=vec3f(0.93,0.91,0.86);
    let blue=vec3f(0.036,0.21,0.53);
    var c=fxFloor(ro,rd,vec3f(0.16,0.104,0.063),0.324);
    let range=boxRange(o,rd,vec3f(-0.437,0.017,-0.163),vec3f(0.35,0.72,0.163));
    var depth=range.x;
    var cut=8.0;
    for(var i=0;i<98 && depth<range.y;i++) {
        let p=o+rd*depth;
        let h=teaTime(p,tilt);
        if h.x<0.00033 {
            cut=depth;
            let e=vec2f(0.00074,-0.00074);
            let n=normalize(e.xyy*teaTime(p+e.xyy,tilt).x+e.yyx*teaTime(p+e.yyx,tilt).x
                            +e.yxy*teaTime(p+e.yxy,tilt).x+e.xxx*teaTime(p+e.xxx,tilt).x);
            if h.y>1.5 {
                let r=length(p.xz-vec2f(0.167,0.0));
                c=gold*(0.611+0.135*cos(217.0*r-t*13.0))+vec3f(0.5,0.4,0.02)*exp(-29.0*r);
            } else {
                let local=vec3f(fxRotate(tilt)*(p.xy-vec2f(0.131,0.384)),p.z)+vec3f(0.261,0.112,0);
                let q=select(local,p-vec3f(0.167,0.103,0),h.y>0.5);
                let angle=atan2(q.z,q.x);
                let a=select(0.095,0.056,h.y>0.5);
                let k=0.018*sin(5.0*angle);
                let stem=abs(q.y-k)-0.0024;
                let leaf=length(vec2f(0.052*sin(5.0*angle+0.77+q.y*13.0),q.y-k-0.012))-0.011;
                let b=vec2f(0.059*sin(3.0*angle),q.y+0.027);
                let blossom=length(b)-0.014-0.005*cos(5.0*atan2(b.y,b.x));
                let ink=1.0-smoothstep(0.0,0.002,min(min(stem,leaf),blossom));
                let stripe=1.0-smoothstep(0.0,0.002,abs(abs(q.y)-a+0.01)-0.006);
                let tint=mix(cream,blue,max(ink,stripe));
                let diffuse=0.29+0.58*max(0.0,dot(n,normalize(vec3f(-0.42,0.75,0.43))));
                c=tint*diffuse+fxBrass(n,rd,cream)*0.25;
                if abs(abs(q.y)-a)<0.004 || q.y>0.142 || q.x< -0.157 || q.x>0.235 || length(b)<0.004 {
                    c=fxBrass(n,rd,gold);
                }
                c+=gold*0.071*exp(-12.0*length(p-vec3f(0.167,0.181,0)));
            }
            break;
        }
        depth+=h.x*0.76;
    }
    for(var j=0;j<47;j++) {
        let f=f32(j);
        let u=fract(f/47.0+t*1.92);
        let q=vec3f(0.145+0.047*u-0.022*u*u+0.003*sin(19.0*u-t*6.6),0.388-0.244*u*u,0.0);
        let delta=q-o;
        if dot(delta,rd)>cut {continue;}
        let width=0.006+0.008*(1.0-u);
        c+=gold*fxGlow(fxRay(delta,rd),width)*0.31*smoothstep(0.0,0.27,u);
    }
    for(var j=0;j<48;j++){
        let f=f32(j);
        let u=fract(f*0.618+t*0.51);
        let seed=hash21(vec2f(f*13.7,7.41));
        let spin=fxPolar(f*2.4+u*3.44)*(0.048+u*0.183*seed);
        let q=vec3f(0.168+spin.x,0.143+u*(0.154+seed*0.324),spin.y);
        let delta=q-o;
        if dot(delta,rd)>cut {continue;}
        let fade=sin(3.14159*u);
        c+=mix(gold,cream,seed)*fxStar(delta,rd,0.00115+0.00164*seed)*fade;
        if j%4==0 {
            let normal=normalize(vec3f(0.76*cos(t+f),0.44,0.71));
            let h=fxPlane(-delta,rd,normal,0.0);
            if h>0.0 {
                let b=rd*h-delta;
                let axis=normalize(cross(normal,vec3f(0,1,0)));
                let uv=fxRotate(f+t*2.6)*vec2f(dot(b,axis),dot(b,cross(normal,axis)));
                let v=fxFold(uv,5.0);
                let shape=length(vec2f(v.x-0.0065,v.y*1.56))-0.0071;
                c+=cream*(1.0-smoothstep(-0.001,0.001,shape))*fade;
            }
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.224;
    return 0.5*(pour(ro,normalize(rd+delta),time)+pour(ro,normalize(rd-delta),time));
}
