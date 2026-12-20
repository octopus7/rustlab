// The cast-iron bowl is hollow. The liquid, handle rings and feet all share
// the same distance query so front rim occlusion survives a camera orbit.
fn boil(p: vec2f, t: f32) -> f32 {
    let q = p*26.0;
    return 0.315 + 0.005*sin(q.x + 3.0*t)*sin(1.32*q.y - t*2.0)
        + 0.016*(noise3(vec3f(q,t*2.8))-0.5);
}

fn cauldron(p: vec3f, t: f32) -> vec2f {
    let r=length(p.xz);
    let bowl=length(vec2f(r,(p.y-0.215)*1.12))-0.223;
    let shell=max(abs(bowl)-0.009,p.y-0.328)*0.88;
    let rq=vec2f(r,p.y);
    let lip=length(rq-vec2f(0.191,0.333))-0.016;
    let lower=length(rq-vec2f(0.222,0.27))-0.007;
    let band=length(rq-vec2f(0.215,0.286))-0.004;
    let side=vec3f(abs(p.x)-0.233,p.y-0.295,p.z);
    let handle=length(vec2f(length(side.xy)-0.058,side.z))-0.011;
    let hinge=length(vec3f(abs(p.x)-0.211,p.y-0.270,p.z))-0.022;
    let foot=fxFold(fxRotate(1.58)*p.xz,3.0);
    let leg=fxRod(vec3f(foot.x,p.y,foot.y),vec3f(0.126,0.109,0),vec3f(0.163,0.022,0))-0.023;
    var hit=vec2f(min(shell,leg),1);
    let trim=min(min(lower,band),min(lip,min(handle,hinge)));
    if trim<hit.x { hit=vec2f(trim,2); }
    let liquid=max(p.y-boil(p.xz,t),bowl+0.005)*0.75;
    if liquid<hit.x { hit=vec2f(liquid,3); }
    return hit;
}

fn brew(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let green=vec3f(0.24,1.0,0.28);
    let amber=vec3f(0.97,0.57,0.20);
    var col=fxFloor(ro,rd,vec3f(0.07,0.16,0.044),0.39);
    if rd.y<0.0 {
        let ground=(ro-rd*ro.y/rd.y).xz;
        let radius=length(ground);
        let caustic = fbm3(vec3f(ground*21.0,2.2*time));
        col*=0.22+0.78*smoothstep(0.124,0.275,radius);
        col+=green*exp(-136.0*(radius-0.257)*(radius-0.257))*0.071*caustic;
    }
    let bounds=boxRange(ro,rd,vec3f(-0.31,-0.006,-0.25),vec3f(0.31,0.364,0.25));
    var depth=10.0;
    var s=bounds.x;
    for(var i=0;i<95 && s<bounds.y;i++) {
        let p=ro+rd*s;
        let h=cauldron(p,time);
        if h.x<0.00039 {
            depth=s;
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*cauldron(p+e.xyy,time).x+e.yyx*cauldron(p+e.yyx,time).x
                  +e.yxy*cauldron(p+e.yxy,time).x+e.xxx*cauldron(p+e.xxx,time).x);
            let r=length(p.xz);
            if h.y>2.5 {
                let streak=fbm3(vec3f(p.xz*33.0,time*2.0));
                let shine=pow(max(0.0,dot(n,normalize(vec3f(0.4,0.9,0.23)))),13.0);
                col=mix(vec3f(0.04,0.56,0.13),vec3f(0.72,1.0,0.18),streak)+shine*0.62;
            } else {
                let iron=vec3f(0.105,0.116,0.179);
                let wear=0.72+0.39*noise3(p*166.0);
                col=fxBrass(n,rd,select(iron,amber,h.y>1.5))*wear;
                col+=vec3f(0.21,0.15,0.28)*max(dot(n,normalize(vec3f(-0.7,0.62,-0.42))),0.0);
                let rune=fxFold(p.xz,12.0);
                let stamp=vec2f(rune.y,p.y-0.193);
                let star=fxFold(stamp,4.0);
                let d=abs(star.x*0.37+abs(star.y)-0.017);
                if h.y<1.5 && p.y<0.062 {
                    col+=vec3f(0.14,0.19,0.06)*(1.0-smoothstep(0.039,0.062,p.y));
                }
                if h.y<1.5 && r>0.205 {
                    let inlay=min(d,abs(length(stamp)-0.055));
                    col=mix(col,amber,0.85*(1.0-smoothstep(0.0012,0.0028,inlay)));
                    col+=green*fxGlow(length(stamp),0.005)*(0.66+0.3*cos(time*4.0+rune.z));
                }
                let reflection=clamp(dot(n,normalize(vec3f(0,0.395,0)-p)),0.0,1.0);
                col+=green*reflection*smoothstep(0.23,0.34,p.y)*(0.65+0.14*sin(time*5.1));
            }
            break;
        }
        s+=h.x*0.84;
    }

    let plume=boxRange(ro,rd,vec3f(-0.23,0.304,-0.23),vec3f(0.23,0.75,0.23));
    let step=min(plume.y,depth)-plume.x;
    if step>0 {
        var vapour=0.0;
        for(var i=0;i<40;i++){
            let p=ro+rd*(plume.x+step*(f32(i)+0.5)/40.0);
            let h=(p.y-0.31)/0.43;
            let vap=vec3f(p.x*11.0,p.y*8.0-2.2*time,p.z*11.0);
            let drift=vec2f(noise3(vap),noise3(vap+6.7))-0.5;
            let q=p.xz+drift*(0.035+0.18*h);
            let sample=fbm3(vap*1.81+vec3f(drift.x,0.0,drift.y));
            let fade=1.0-smoothstep(0.12,0.99,h);
            vapour+=smoothstep(0.41,0.74,sample)*fade*exp(-dot(q,q)*55.0);
        }
        col+=green*vapour*step*0.173;
    }
    for(var j=0;j<31;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f,2));
        let age=fract(0.8*time*(0.61+seed)+f*0.618034);
        let pos=fxPolar(f*2.39+0.41*sin(5.4*age+f))*(0.042+seed*0.121);
        let center=vec3f(pos.x,0.287+age*(0.26+0.202*hash21(vec2f(0.8,f))),pos.y);
        let radius=(0.007+0.021*seed)*smoothstep(0.0,0.12,age)*(1.0-smoothstep(0.81,1.0,age));
        let hit=fxBall(ro-center,rd,radius);
        if dot(center-ro,rd)-radius>depth {continue;}
        let mask=sin(age*3.14159);
        if hit.x<hit.y && radius>0.0002 {
            let normal=normalize(ro+rd*hit.x-center);
            let edge=pow(clamp(1.0+dot(normal,rd),0.0,1.0),2.0);
            let shine=pow(max(dot(normal,normalize(vec3f(-0.52,0.65,0.6))),0.0),14.0);
            col=col*0.56+green*(0.12+1.2*edge+0.31*max(-normal.y,0.0))+vec3f(0.93)*shine;
        }
        col+=green*fxGlow(fxRay(center-ro,rd)-radius,0.0012)*0.54*mask;
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let jitter=(dpdx(rd)+dpdy(rd))*0.235;
    return 0.5*(brew(ro,normalize(rd+jitter),time)+brew(ro,normalize(rd-jitter),time));
}
