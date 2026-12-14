fn release(t:f32)->f32 {
    let a=fract(0.27*t);
    return smoothstep(0.21,0.46,a)*(1.0-smoothstep(0.71,0.98,a));
}

fn seal(p:vec3f,t:f32)->vec2f {
    let op=release(t);
    let q=p-vec3f(0,0.258,0);
    let casing=fxBox(q,vec3f(0.161,0.108,0.069))-0.027;
    let trim=fxBox(vec3f(q.x,abs(q.y)-0.093,q.z),vec3f(0.181,0.008,0.085))-0.013;
    let edge=length(vec2f(length(q.xy)-0.094,abs(q.z)-0.099))-0.019;
    let plate=max(length(q.xy)-0.092,abs(q.z)-0.107);
    let guards=max(length(vec2f(abs(q.x)-0.119,q.z))-0.042,abs(q.y-0.128)-0.022);
    let latch=fxRotate(-smoothstep(0.53,0.98,op)*0.56)*(p.xz+vec2f(0.119,0))-vec2f(0.119,0);
    let arch=vec3f(latch.x,p.y-0.50-0.105*op,latch.y);
    let loopSide=vec2f(length(vec2f(arch.x,max(0.0,arch.y)))-0.119,arch.z);
    let shackle=max(length(loopSide)-0.026,-arch.y-select(0.25,0.128,arch.x>0));
    let pearls=length(vec3f(abs(q.x)-0.149,abs(q.y)-0.064,abs(q.z)-0.093))-0.012;
    let trimD=min(min(edge,trim),min(guards,shackle));
    let body=min(casing,plate);
    var hit=select(vec2f(body,1),vec2f(trimD,2),trimD<body);
    if pearls<hit.x {hit=vec2f(pearls,3);}
    let side=vec3f(abs(p.x),p.y-0.258,p.z);
    let swing=sin(3.9*t+sign(p.x))*0.12-0.44*op;
    let position=fxRotate(swing)*(side.xy-vec2f(0.179+0.073*op,0));
    let link=clamp(round(position.x/0.108),0.0,1.0);
    let mid=clamp(round((position.x-0.054)/0.108),0.0,1.0);
    let around=fxRotate(0.41)*vec2f(position.y,side.z);
    let span=vec2f(max(abs(position.x-link*0.108)-0.014,0),around.x);
    let crossSpan=vec2f(max(abs(position.x-0.054-mid*0.108)-0.014,0),around.y);
    let chainA=length(vec2f(length(span)-0.022,around.y));
    let chainB=length(vec2f(length(crossSpan)-0.022,around.x));
    let chain=min(chainA,chainB)-0.007;
    if chain<hit.x {hit=vec2f(chain,4);}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let op=release(t);
    let a=fxRotate(-0.21+0.22*cos(t*1.77));
    let u=a*ro.xz;
    let v=a*rd.xz;
    let o=vec3f(u.x,ro.y-0.314,u.y)*1.08+vec3f(0,0.301,0);
    let d=vec3f(v.x,rd.y,v.y);
    let gold=vec3f(1.0,0.58,0.185);
    let light=mix(vec3f(0.83,0.09,0.11),vec3f(0.08,0.96,0.86),op);
    let ext=boxRange(o,d,vec3f(-0.65,0.02,-0.18),vec3f(0.65,0.76,0.25));
    var depth=ext.x;
    var limit=50.0;
    var col=fxFloor(ro,rd,light*0.078,0.33);
    for(var i=0;i<118 && depth<ext.y;i++) {
        let p=o+d*depth;
        let h=seal(p,t);
        if h.x<0.00055 {
            let e=vec2f(0.00098,-0.00098);
            let n=normalize(e.xyy*seal(p+e.xyy,t).x+e.yxy*seal(p+e.yxy,t).x
                +e.yyx*seal(p+e.yyx,t).x+e.xxx*seal(p+e.xxx,t).x);
            let tint=select(vec3f(0.11,0.105,0.24),gold,h.y==2);
            let silver=vec3f(0.62,0.68,0.77);
            let brushed=0.84+0.19*noise3(p*vec3f(119,409,127));
            col=fxBrass(n,d,select(tint,silver,h.y>3.5))*brushed;
            let q=p.xy-vec2f(0,0.258);
            if h.y==3 {col=light;}
            if h.y==1 && abs(p.z)>0.098 {
                let moon=fxRotate(op*2.62)*q;
                let crescent=max(length(moon)-0.052,0.047-length(moon-vec2f(0.022,0.018)));
                let star=abs(moon.x-0.021)+abs(moon.y-0.010)-0.014;
                let tick=fxFold(q,24.0);
                let rim=abs(tick.y)+max(abs(tick.x-0.067)-0.004,0);
                col+=light*fxGlow(rim,0.0014);
                col+=light*(0.82*(1.0-smoothstep(0.0,0.002,min(crescent,star)))+0.48*fxGlow(min(crescent,star),0.0034));
            }
            if h.y==4 && op>0.15 {col+=light*pow(op,3)*0.48;}
            limit=depth;
            break;
        }
        depth+=h.x*0.75;
    }
    for(var i=0;i<45;i++) {
        let k=f32(i);
        let phase=fract(0.27*t)-0.31-0.067*hash21(vec2f(k,0.92));
        if phase<0.0 || phase>0.47 {continue;}
        let s=select(-1.0,1.0,i%2==1);
        let base=vec3f(s*0.183,0.258,0);
        let velocity=vec3f(0.94*cos(2.4*k),0.85+0.61*sin(6.1*k),sin(k*0.73));
        let p=base+velocity*phase-vec3f(0,3.1*phase*phase,0);
        let hit=fxTrail(o,d,p,p-0.024*(velocity-vec3f(0,6.2*phase,0)));
        if hit.z<limit && p.y>0 {
            col+=light*fxGlow(hit.x,0.0026)*(1.0-smoothstep(0.15,0.41,phase));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
