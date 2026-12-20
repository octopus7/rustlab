fn rock(p:vec3f,t:f32)->vec2f {
    let q=fxRotate(0.81*t)*p.xz;
    let v=vec3f(q.x,fxRotate(1.13*t)*vec2f(p.y,q.y));
    let radius=length(v);
    let rough=noise3(14.6*v)-0.5;
    let fleck=noise3(36.0*v)-0.5;
    let vein=abs(fbm3(7.6*v+vec3f(0.6*rough))-0.496);
    return vec2f((radius-0.15-0.077*rough-0.031*fleck)*0.46,vein);
}

fn mold(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let moldFace=max(r-0.274,abs(p.y-0.026)-0.019);
    let rim=length(vec2f(r-0.267,p.y-0.049))-0.012;
    var hit=vec2f(min(moldFace,rim),0);
    for(var j=0;j<3;j++){
        let f=f32(j);
        let q=fxRotate(0.74+1.57*f)*p.xz;
        let y=0.075+f*0.064;
        let shift=select(0.068,0.0,j==2);
        let v=vec3f(q.x,p.y-y,abs(q.y)-shift);
        let taper=0.011*clamp((v.y+0.032)/0.064,0.0,1.0);
        let level=0.5+0.5*sin(2.1*t+2.18);
        let height=select(0.023,0.004+0.019*level,j==2);
        let box=fxBox(v+vec3f(0,0.023-height,0),vec3f(0.156-taper,height,0.058-taper))-0.007;
        if box<hit.x {hit=vec2f(box,f+1.0);}
    }
    return hit;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let center=vec3f(0.036*sin(1.73*time),0.507+0.048*sin(2.4*time),0.043*cos(1.3*time));
    let amber=vec3f(1.0,0.374,0.032);
    let gold=vec3f(1.0,0.694,0.156);
    var col=fxFloor(ro,rd,amber*0.23,0.299);
    var depth=9.0;
    let ore=fxBall(ro-center,rd,0.226);
    var t=ore.x;
    for(var j=0;j<91 && t<ore.y;j++){
        let p=ro+t*rd-center;
        let h=rock(p,time);
        if h.x<0.00054 {
            depth=t;
            let e=vec2f(0.0021,-0.0021);
            let n=normalize(e.xyy*rock(p+e.xyy,time).x+e.yxy*rock(p+e.yxy,time).x
                           +e.xxx*rock(p+e.xxx,time).x+e.yyx*rock(p+e.yyx,time).x);
            let gravel=vec3f(0.248,0.217,0.231)*(0.48+0.56*noise3(p*96.0)+0.33*max(0.0,n.y));
            let mined=fxBrass(n,rd,gold)+amber*0.64;
            col=mix(mined,gravel,smoothstep(0.026,0.041,h.y));
            col+=amber*fxGlow(h.y,0.025)*(0.46+0.33*cos(34.0*p.y+4.7*time));
            break;
        }
        t+=h.x*0.84;
    }
    let turn=fxRotate(0.27*time);
    let q=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(q.x,ro.y,q.y);
    let d=vec3f(v.x,rd.y,v.y);
    let bounds=boxRange(o,d,vec3f(-0.29,0,-0.29),vec3f(0.29,0.246,0.29));
    t=bounds.x;
    for(var j=0;j<87 && t<min(depth,bounds.y);j++){
        let p=o+t*d;
        let h=mold(p,time);
        if h.x<0.0004 {
            depth=t;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*mold(p+e.xyy,time).x+e.yxy*mold(p+e.yxy,time).x
                           +e.xxx*mold(p+e.xxx,time).x+e.yyx*mold(p+e.yyx,time).x);
            let tint=mix(vec3f(0.268,0.176,0.163),gold,step(0.5,h.y));
            col=fxBrass(n,d,tint)+amber*(0.12+0.11*h.y);
            let lines=abs(abs(p.y-0.022)-0.008);
            if h.y<0.5 {
                let radius=length(p.xz);
                col*=0.47+0.53*smoothstep(0.121,0.256,radius);
                col+=amber*fxGlow(lines,0.0027);
                let stud=fxFold(p.xz,24.0);
                col+=gold*fxGlow(length(vec2f(stud.x-0.237,stud.y)),0.0032);
            }
            let fresh=0.5+0.5*sin(2.1*time+2.18);
            if h.y>2.5 {col+=amber*0.97*(1.0-fresh);}
            if h.y>2.5 && p.y>0.186+0.038*fresh {
                let stamp=fxRotate(3.88)*p.xz;
                let brand=abs(abs(stamp.x)+1.67*abs(stamp.y)-0.041);
                col*=0.24+0.76*smoothstep(0.002,0.005,brand);
            }
            break;
        }
        t+=h.x*0.82;
    }
    for(var k=0;k<108;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,4.63));
        let age=fract(0.73*time+f*0.61803);
        let a=f*2.731+age*2.96+0.23*time;
        let r=0.136+0.089*sin(age*3.14)-0.051*age*age+0.051*(seed-0.5);
        let q0=fxPolar(a)*r+(1.0-age)*center.xz;
        let y=mix(center.y,0.124+0.062*seed,age*age);
        let pos=vec3f(q0.x,y,q0.y);
        let radius=(0.0031+0.0096*seed)*sin(3.14159*age);
        let delta=pos-ro;
        let bead=fxBall(-delta,rd,radius);
        if bead.x<bead.y && bead.x<depth {
            depth=bead.x;
            let n=normalize(bead.x*rd-delta);
            col=fxBrass(n,rd,gold)+amber*0.56;
        }
        if dot(delta,rd)<depth+0.021 {
            col+=gold*fxStar(delta,rd,0.0017+0.0012*seed)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
