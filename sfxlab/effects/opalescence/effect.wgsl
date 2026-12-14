// A moving thin film. Cosine interference is evaluated for three spectral
// bands, with the optical thickness shortened toward the rim of each shell.
fn film(p: vec3f,d: vec3f,t: f32,seed: f32) -> vec4f {
    let n=normalize(p);
    let r=reflect(d,n);
    let incidence=clamp(-dot(n,d),0.0,1.0);
    let glancing=pow(1.0-incidence,2.72);
    let spin=fxRotate(0.34*t+1.91*seed);
    let flow=vec3f(spin*n.xz,1.9*n.y+0.51*t);
    let eddy=fbm3(flow*1.41+vec3f(seed,0.0,0.0));
    let tide=noise3(flow*3.7+vec3f(1.2*eddy,3.5,0.0));
    let stripe=n.y+0.44*(eddy-0.5)+0.086*(tide-0.5);
    let thickness=568.0+164.0*seed-319.0*stripe+170.0*eddy+111.0*cos(1.18*t+seed*9.4);
    let distance=2.0*thickness*sqrt(0.77+incidence*incidence);
    let quantum=vec3f(654.0,529.0,441.0);
    let hue=0.5-0.5*cos(fxTau*distance/quantum);
    let tint=vec3f(0.064,0.041,0.11)+hue*vec3f(1.0,0.89,1.0);
    let panel=pow(max(0.0,dot(r,normalize(vec3f(-0.76,0.86,0.21)))),13.0);
    let strip=exp(-146.0*pow(abs(r.x-0.61),2.0))*smoothstep(-0.28,0.28,r.z);
    let glow=exp(-19.0*abs(r.y+0.61));
    let ceiling=exp(-221.0*abs(r.y-0.31))*max(0.0,r.z);
    let lobe=vec3f(0.88,0.95,1.0)*(panel+strip*0.39+0.42*glow+0.91*ceiling);
    let influence=0.19+0.36*(1.0-incidence)+0.64*glancing;
    let body=tint*influence+lobe+vec3f(0.32,0.69,0.92)*glancing;
    return vec4f(body,clamp(0.19+0.63*glancing+0.21*panel,0.0,1.0));
}

fn bubbleRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let seedLight=vec3f(0.48,0.24,0.73);
    var c=fxFloor(ro,rd,seedLight*0.25,0.38);
    if rd.y<0.0 {
        let q=(ro-rd*ro.y/rd.y).xz;
        let d=length(q);
        let sheen=vec3f(0.54,0.42,0.61)+0.4*cos(vec3f(0,2,4)+d*37.0+time*1.82);
        c+=sheen*0.31*fxGlow(d-0.212-0.021*sin(2.31*time),0.004);
    }
    let core=vec3f(0.032*sin(1.71*time),0.318+0.031*cos(1.52*time),0.031*sin(1.31*time));
    let radius=0.194+0.014*cos(time*2.76);
    let inner=fxBall(ro-core,rd,radius);
    let mainVisible=inner.x<inner.y;
    var background=vec3f(0);
    var overlay=vec3f(0);
    for(var j=0;j<25;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f*19.27+71.4,2.31));
        let age=fract(time*(0.23+0.17*seed)+f*0.618);
        let angle=f*3.941+1.73*age+6.27*hash21(vec2f(f*42.15,56.53));
        let pos=fxPolar(angle)*(0.196+0.137*hash21(vec2f(36.31,f*7.13)));
        let center=vec3f(pos.x,0.071+0.607*age,pos.y);
        let r=(0.019+0.061*pow(seed,1.9))*smoothstep(0.0,0.24,age)*(1.0-smoothstep(0.91,0.96,age));
        let hit=fxBall(ro-center,rd,r);
        var light=vec3f(0);
        if hit.x<hit.y && r>0.001 {
            let p=ro+rd*hit.x-center;
            let glass=film(p,rd,time*0.67,seed);
            light=glass.rgb*0.81;
        }
        if age>0.906 {
            let life=(age-0.906)/0.094;
            for(var k=0;k<6;k++){
                let g=f32(k);
                let lateral=fxPolar(g*2.399+1.77*f);
                let mote=center+vec3f(lateral.x,sin(g*2.7),lateral.y)*(0.023+0.065*life);
                light+=vec3f(0.49,0.73,1.0)*fxStar(mote-ro,rd,0.0025)*sin(life*3.14159);
            }
        }
        if mainVisible && dot(center-ro,rd)>inner.x {background+=light*(1.0-clamp(background*0.71,vec3f(0),vec3f(0.78)));}
        else {overlay+=light*(1.0-clamp(overlay*0.71,vec3f(0),vec3f(0.78)));}
    }
    c+=background;
    if mainVisible {
        let n=ro+rd*inner.x-core;
        let glass=film(n,rd,time,0.28);
        c=c*(1.0-glass.w)+glass.rgb;
        let tint=0.58+0.42*cos(vec3f(1.0,3.1,5.2)+time*2.1);
        c+=tint*fxStar(core+normalize(vec3f(-0.68,0.98,1.0))*radius-ro,rd,0.006);
    }
    c=c*(vec3f(1.0)-0.37*min(overlay,vec3f(1)))+overlay*0.91;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.235;
    return 0.5*(bubbleRay(ro,normalize(rd+delta),time)+bubbleRay(ro,normalize(rd-delta),time));
}
