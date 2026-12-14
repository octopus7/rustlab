fn ragePulse(t: f32) -> f32 {
    let p = fract(t * 0.79 - 0.28);
    return exp(-145.0*(p-0.30)*(p-0.30)) + 0.67*exp(-180.0*(p-0.49)*(p-0.49));
}

fn rageSdf(p: vec3f, surge: f32) -> vec3f {
    let q = vec3f(abs(p.x),p.y,p.z) / (1.0+0.11*surge);
    let lobe = length(vec3f(q.x-0.075,q.y-0.055,q.z*0.99)) - 0.109;
    let belly = max(q.x*0.81-q.y*0.58+0.37*abs(q.z)-0.135,abs(q.z)-0.102);
    let inset = min(lobe,max(max(belly,q.y-0.035),q.x*0.85+abs(q.z)*0.63-0.163));
    let seam = min(abs(q.x-0.052-q.y*0.37+0.009*sin(65.0*q.y)),abs(q.y+0.065-0.52*q.x));
    var res = vec3f(inset+0.004*exp(-seam*183.0),0.0,seam);
    // The horn follows a circular outer arc and narrows towards the crown.
    let h = q.xy - vec2f(0.166,0.159);
    let a = atan2(h.x,-h.y);
    let k = clamp((a+0.26)/2.69,0.0,1.0);
    let axis = vec3f(0.166+0.13*sin(k*2.69-0.26),0.159-0.13*cos(k*2.69-0.26),-0.02+0.061*k);
    let band = min(abs(k-0.2),abs(k-0.31));
    let horn = length(q-axis)-0.063*(1.0-k)*(1.0-k*0.18)-0.008*exp(-band*48.0);
    if horn<res.x { res = vec3f(horn,1.0,k); }
    return res;
}

fn rageRay(ro0: vec3f, rd0: vec3f, time: f32) -> vec3f {
    let surge = ragePulse(time);
    let turn = fxRotate(0.63*sin(1.14*time-2.0)+0.067*surge);
    let o = ro0 - vec3f(0,0.296+0.022*surge,0);
    let ro = vec3f(turn*o.xz,o.y).xzy;
    let rd = vec3f(turn*rd0.xz,rd0.y).xzy;
    let blood = vec3f(1.34,0.046,0.013);
    var color = fxFloor(ro0,rd0,blood*(0.088+0.18*surge),0.27);
    let span = fxBall(ro,rd,0.51);
    var t = select(8.0,span.x,span.y>span.x);
    var aura = 0.0;
    for(var j=0;j<76;j++){
        if t>span.y {break;}
        let p = ro+rd*t;
        let info = rageSdf(p,surge);
        if info.x<0.00055 {
            let e = vec2f(0.00065,0);
            let n = normalize(vec3f(rageSdf(p+e.xyy,surge).x,rageSdf(p+e.yxy,surge).x,rageSdf(p+e.yyx,surge).x)-info.x);
            if info.y<0.5 {
                color = fxBrass(n,rd,vec3f(0.183,0.032,0.043)) + blood*(0.026+0.083*surge);
                color += vec3f(1.35,0.215,0.032)*fxGlow(info.z,0.0026+0.0035*surge)*(1.2+2.5*surge);
            } else {
                let gold = min(abs(info.z-0.2),abs(info.z-0.31))<0.036;
                color = fxBrass(n,rd,select(vec3f(0.96,0.55,0.31),vec3f(1.44,0.70,0.12),gold));
                color += blood*0.34*(1.0-info.z)*surge;
            }
            break;
        }
        let step = min(0.018,0.79*info.x);
        aura += step*exp(-max(0.0,info.x)*41.0)*(1.0-smoothstep(0.415,0.51,length(p)));
        t+=step;
    }
    color += blood*aura*(0.82+1.26*surge);
    for(var i=0;i<42;i++){
        let f = f32(i);
        let dir = fxPolar(f*2.399+0.4*time);
        let h = fract(time*(0.61+0.29*hash21(vec2f(f,39)))+f*0.43);
        let b = vec3f(dir*(0.169+h*0.19),-0.085+h*0.366).xzy;
        let a = b-vec3f(dir*0.032,0.046+0.034*surge).xzy;
        let hit = fxTrail(ro,rd,a,b);
        if hit.z<t && hit.z>0.0 {
            color += vec3f(1.6,0.189,0.027)*fxGlow(hit.x,0.0019)*sin(3.14159*h)*hit.y*(0.56+1.5*surge);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (rageRay(ro, normalize(rd + diagonal), time)
                + rageRay(ro, normalize(rd - diagonal), time));
}
