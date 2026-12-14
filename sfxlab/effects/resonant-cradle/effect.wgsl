// The outside bobs exchange momentum on zero crossings of theta, so
// the moving bob never intersects the stationary line of balls.
fn bob(k:f32,t:f32)->vec3f {
    let swing=0.84*sin(t*3.77+0.32);
    let angle=select(select(0.0,min(0.0,swing),k== -2.0),max(0.0,swing),k==2.0);
    return vec3f(k*0.112+0.277*sin(angle),0.531-0.277*cos(angle),0);
}

fn rack(p:vec3f,t:f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,abs(p.z));
    let base=fxBox(p-vec3f(0,0.051,0),vec3f(0.291,0.029,0.135))-0.019;
    let inset=fxBox(p-vec3f(0,0.075,0),vec3f(0.306,0.006,0.154))-0.006;
    let post=fxRod(q,vec3f(0.278,0.07,0.122),vec3f(0.278,0.56,0.122))-0.013;
    let stud=length(q-vec3f(0.278,0.558,0.122))-0.028;
    let rim=length(vec2f(length(q.xz-vec2f(0.278,0.122))-0.019,abs(p.y-0.319)-0.20))-0.008;
    let beam=max(abs(p.x)-0.31,length(vec2f(p.y-0.535,q.z-0.12))-0.012);
    let metal=min(min(post,stud),min(min(rim,beam),inset));
    var h=select(vec2f(base,1),vec2f(metal,2),metal<base);
    for(var j=-2;j<=2;j++){
        let k=f32(j);
        let pos=bob(k,t);
        let local=p-pos;
        let ball=length(local)-0.056;
        let band=length(vec2f(length(local.xy)-0.056,local.z))-0.002;
        let crown=length(vec2f(length(local.xy)-0.043,abs(local.z)-0.036))-0.004;
        let belt=min(band,crown);
        if ball<h.x {h=vec2f(ball,3);}
        if belt<h.x {h=vec2f(belt,2);}
    }
    return h;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(-0.27+0.18*sin(0.77*t));
    let q=spin*ro.xz;
    let w=spin*rd.xz;
    let o=vec3f(q.x*1.121,(ro.y-0.30)*1.121+0.300,q.y*1.121);
    let d=vec3f(w.x,rd.y,w.y);
    let blue=vec3f(0.11,0.79,1.0);
    let gold=vec3f(1.0,0.53,0.19);
    let cycle=t*3.77+0.32;
    let age=fract(cycle/3.14159);
    let flow=select(1.0,-1.0,cos(cycle-3.14159*age)<0.0);
    let charge=clamp(age*3.9,0.0,1.0)*4.0-2.0;
    let wave=flow*charge;
    var col=fxFloor(ro,rd,blue*0.124,0.42);
    let span=boxRange(o,d,vec3f(-0.495,0,-0.186),vec3f(0.495,0.622,0.186));
    var depth=span.x;
    var limit=50.0;
    for(var i=0;i<90 && depth<span.y;i++) {
        let p=o+d*depth;
        let h=rack(p,t);
        if h.x<0.00044 {
            let e=vec2f(0.00074,-0.00074);
            let n=normalize(e.xyy*rack(p+e.xyy,t).x+e.yxy*rack(p+e.yxy,t).x
                 +e.yyx*rack(p+e.yyx,t).x+e.xxx*rack(p+e.xxx,t).x);
            limit=depth;
            let material=select(select(vec3f(0.06,0.08,0.13),gold,h.y==2),vec3f(0.73,0.80,0.96),h.y==3);
            col=fxBrass(n,d,material);
            if h.y==3 {
                let k=clamp(round(p.x/0.112),-2.0,2.0);
                let uv=p-bob(k,t);
                let seam=abs(abs(uv.x)+abs(uv.y)-0.027);
                let mixPower=exp(-2.1*(k-wave)*(k-wave));
                col+=blue*mixPower*(0.82+0.46*fxGlow(seam,0.0017));
                col+=blue*fxGlow(seam,0.002)*0.69;
            }
            if h.y==1 && p.y>0.084 {
                let etch=min(abs(length(p.xz)-0.093),abs(abs(p.z)-0.119));
                col+=gold*fxGlow(etch,0.0017)*0.63;
            }
            if h.y==1 && p.y<0.065 {
                let trim=abs(abs(fract(p.x/0.055)-0.5)+abs(p.y-0.041)*17-0.32);
                col+=blue*fxGlow(trim,0.028)*(0.42+0.41*cos(53*p.x-t*5.3));
            }
            break;
        }
        depth+=h.x*0.85;
    }
    for(var j=-2;j<=2;j++){
        let k=f32(j);
        let center=bob(k,t);
        let amp=exp(-3*(k-wave)*(k-wave));
        if dot(center-o,d)<limit+0.0565 {
            col+=blue*amp*fxStar(center-o,d,0.021)*0.38;
        }
        for(var side=-1;side<=1;side+=2) {
            let pin=vec3f(k*0.112,0.533,0.12*f32(side));
            let cable=fxTrail(o,d,pin,center);
            if cable.z<limit {
                col+=mix(vec3f(0.34,0.42,0.55),blue,amp)*fxGlow(cable.x,0.0011);
            }
        }
    }
    for(var i=0;i<18;i++) {
        let fraction=f32(i)/18.0;
        let past=t-0.24*fraction;
        let side=2.0*sign(sin(past*3.77+0.32));
        let point=bob(side,past)-o;
        if dot(point,d)<limit {
            col+=blue*fxGlow(fxRay(point,d),0.008+0.019*(1.0-fraction))*0.13*(1.0-fraction);
        }
    }
    let ring=fxPlane(o,d,vec3f(0,1,0),0.114);
    if ring>0 && ring<limit {
        let p=(o+d*ring).xz;
        let r=length(p);
        let arc=fxGlow(r-0.05-0.42*age,0.0036);
        col+=blue*arc*exp(-age*2.1);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
