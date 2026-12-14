fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

// A travelling wave propagates from the spine to both flexible fin tips.
fn wave(x: f32,z: f32,t: f32) -> f32 {
    let s=x/0.396;
    return 0.021*sin(t*3.2+7.0*z)+s*s*0.172*sin(t*3.2+5.5*z-2.3*s);
}

fn tail(z: f32,t: f32) -> vec3f {
    let u=clamp((-z-0.075)/0.313,0.0,1.0);
    return vec3f(0.068*u*sin(t*3.2-4.7*u),wave(0,z,t)+0.11*u*u*sin(t*2.89-3.6*u),-0.075-0.313*u);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y-wave(abs(p.x),p.z,t),p.z);
    let s=clamp(q.x/0.396,0.0,1.0);
    let lead=0.151-0.097*s-0.062*s*s;
    let aft=-0.186+0.251*sqrt(s+0.01)-0.082*s*s;
    let distance=min(lead-q.z,min(q.z-aft,0.397-q.x));
    let width=(0.022-0.017*s)*smoothstep(-0.009,0.046,distance);
    let wing=max(abs(q.y)-width,-distance)*0.82;
    let torso=oval(q-vec3f(0,0.006,0.012),vec3f(0.124,0.057,0.179));
    var hit=vec2f(min(torso*0.84,wing*0.53),1.0);
    let horn=fxRod(q,vec3f(0.045,-0.003,0.122),vec3f(0.088,-0.038,0.234))-0.020+0.12*(q.z-0.122);
    hit=nearer(hit,horn*0.83,2);
    hit=nearer(hit,length(q-vec3f(0.085,0.032,0.126))-0.017,3);
    let l=length(p-tail(p.z,t))-0.006-0.026*max(0.0,p.z+0.277);
    hit=nearer(hit,l*0.65,4);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn rayColor(ro: vec3f,rd: vec3f,time: f32) -> vec4f {
    let center=fxCenter+vec3f(0,-0.004+0.024*sin(time*3.2),0.033);
    let turn=fxRotate(0.45*sin(time*0.72));
    let tilt=fxRotate(-0.81+0.17*sin(time*1.2));
    let a=turn*(ro-center).xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,tilt*vec2f(ro.y-center.y,a.y));
    let d=vec3f(b.x,tilt*vec2f(rd.y,b.y));
    let span=boxRange(o,d,vec3f(-0.43,-0.25,-0.42),vec3f(0.43,0.25,0.29));
    var t=span.x;
    for(var i=0;i<112 && t<span.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00038 {
            let n=surfaceNormal(p,time);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.6);
            let q=vec3f(abs(p.x),p.y-wave(abs(p.x),p.z,time),p.z);
            let s=clamp(q.x/0.396,0.0,1.0);
            let lead=0.151-0.097*s-0.062*s*s;
            let aft=-0.186+0.251*sqrt(s+0.01)-0.082*s*s;
            let crest=abs(lead-p.z);
            let light=0.45+0.23*n.y+0.17*n.x+0.23*sin(6.0*p.z-4.0*time+4.0*s);
            let aura=mix(vec3f(0.63,0.31,0.99),vec3f(0.0,0.89,0.91),0.5+0.5*sin(19.0*s+4.0*p.z-3.7*time));
            var c=fxBrass(n,d,aura)*0.72+vec3f(0.07,0.059,0.18)*light;
            if hit.y<1.5 {
                let folds=0.5+0.5*sin(203.0*(p.z+0.035*s)+2.25*sin(s*8.0));
                let veins=vec2f(q.x,q.z+0.23*s*s)*49.0;
                let uv=fract(veins+vec2f(0.5*floor(veins.y),0))-0.5;
                let spots=exp(-dot(uv,uv)*21.0);
                let tattoo=max(0.0,1.0-abs(sin(6.0*s+21.0*q.z-time*1.55)));
                c+=aura*(folds*0.19+0.65*spots*tattoo);
                c+=vec3f(0.31,0.94,1.0)*0.57*fxGlow(min(crest,abs(aft-p.z)),0.0038);
                c+=aura*0.76*fxGlow(abs(q.z+0.006)-0.020+s*0.071,0.004);
            } else if hit.y==3.0 {
                let pupil=length(vec2f(q.x-0.086,0.7071*(q.y-q.z+0.094)));
                c=vec3f(0.023,0.056,0.096)+vec3f(1.0,0.80,0.24)*fxGlow(pupil-0.012,0.0028);
                c+=vec3f(0.83,0.96,1.0)*fxGlow(length(q.xy-vec2f(0.088,0.045)),0.0032);
            } else {
                c+=vec3f(0.21,0.71,0.93)*0.67;
            }
            return vec4f(c+vec3f(0.39,0.87,0.91)*edge,t);
        }
        t+=hit.x*0.79;
    }
    return vec4f(0,0,0,20);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let front=rayColor(ro,rd,time);
    var col=studio(rd);
    if front.w<19.0 {
        col=front.rgb;
    } else if rd.y < -0.001 {
        let surface=ro-rd*(ro.y-0.034)/rd.y;
        let r=length(surface.xz);
        if r<1.38 {
            let wavelet=noise3(surface*vec3f(39,1,127)+vec3f(time,0,2*time));
            let normal=normalize(vec3f(0.015*wavelet,1,0.021*sin(r*104.0-time*7.0)+0.015*wavelet));
            let reflection=rayColor(surface,reflect(rd,normal),time);
            let ripple=fxGlow(sin(49.0*r-time*4.2)+0.11*wavelet,0.19);
            col+=vec3f(0.04,0.21,0.34)*(0.41+0.53*ripple)*exp(-5.0*r*r);
            col+=reflection.rgb*exp(-3.2*r*r)*0.48;
        }
    }
    for(var i=0;i<44;i++){
        let k=f32(i);
        let u=fract(time*0.43+k*0.618);
        let s=hash21(vec2f(k,3.1));
        let pos=vec3f((s-0.5)*(0.33+u*0.66),u*0.50,0.18*cos(k*2.4));
        let delta=pos-ro;
        if dot(delta,rd)<front.w {
            col+=vec3f(0.24,0.86,1.0)*fxGlow(fxRay(delta,rd)-0.005*s,0.0015)*sin(u*3.14159);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
