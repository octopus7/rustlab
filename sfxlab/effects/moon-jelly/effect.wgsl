// The dome is the upper part of a pulsing ellipsoid. Its two interfaces
// straddle the tentacles so interior veins show through the front surface.
fn bell(p: vec3f, d: vec3f, r: vec3f, t: f32) -> vec4f {
    let q = p/r;
    let a = atan2(q.z,q.x);
    let h = q.y + 0.052*cos(12.0*a);
    if h < -0.06 { return vec4f(0); }
    let n = normalize(q/r);
    let rim = pow(max(0.0,1.0-abs(dot(n,d))),2.4);
    let vein = abs(sin(6.0*a+0.5*sin(5.0*q.y+t)));
    let line = exp(-18.0*vein*vein);
    let grain = noise3(p*58.0+vec3f(1,t,4));
    let pulse = pow(0.5+0.5*sin(7.0*h+3.6*t),5.0);
    let frill = fxGlow(h+0.039,0.043);
    let color = mix(vec3f(0.42,0.17,0.87),vec3f(0.12,0.85,1.0),0.42+0.37*q.y);
    let sheen = pow(max(dot(reflect(d,n),normalize(vec3f(-0.6,0.8,0.57))),0.0),51.0);
    let light = color*(0.22+rim*1.02+0.15*grain+0.56*line*(0.6+pulse)) +
        vec3f(0.75,0.47,1.0)*frill*(0.49+0.29*grain) + vec3f(0.75,1,1)*sheen;
    return vec4f(light,0.22+0.48*rim+0.21*line);
}

fn filament(a: f32, u: f32, phase: f32, seed: f32, width: vec2f) -> vec3f {
    let lag=phase-5.7*u;
    let r=width*(0.99-0.42*u+0.09*u*sin(lag));
    let xz=fxPolar(a+0.34*sin(lag+seed)*u)*r + u*vec2f(0.078*sin(a+lag+0.81*seed),0.052*cos(lag+a*2.0));
    return vec3f(xz.x,0.027-u*(0.28+0.20*seed),xz.y);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=3.6*time;
    let pulse=sin(phase);
    let center=vec3f(0.044*sin(time),0.463+0.048*sin(phase-1.12),0.018*cos(time));
    let o=ro-center;
    let r=vec3f(0.212+0.021*pulse,0.153-0.023*pulse,0.192+0.022*pulse);
    let dir=rd/r;
    let span=fxBall(o/r,normalize(dir),1.0)/length(dir);
    var c=studio(rd)+vec3f(0.053,0.072,0.24)*exp(-11.0*pow(fxRay(fxCenter-ro,rd),2.0));
    var front=vec4f(0);
    if span.y>span.x {
        c+=bell(o+span.y*rd,rd,r,time).rgb*0.53;
        front=bell(o+span.x*rd,rd,r,time);
    }
    // Four horseshoe organs below the cap, seen from every orbit.
    for(var j=0;j<4;j++){
        let pos=fxPolar(f32(j)*1.570796+time*0.37)*0.058;
        let delta = vec3f(pos.x,0.043,pos.y)-o;
        let l=fxRay(delta,rd);
        c+=vec3f(0.89,0.25,0.66)*fxGlow(l-0.032,0.0062)*0.54;
        c+=vec3f(0.69,0.34,0.58)*exp(-l*l*290.0)*0.26;
    }
    for(var i=0;i<16;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,2.4));
        let thick=i%4==0;
        let angle=f*fxTau/16.0+time*0.17;
        let w=select(r.xz,vec2f(0.079),thick);
        var previous=filament(angle,0.0,phase,seed,w);
        for(var j=1;j<=18;j++){
            let u=f32(j)/18.0;
            let cur=filament(angle,u,phase,seed,w);
            let s=fxTrail(o,rd,previous,cur);
            previous=cur;
            if s.x>0.074 {continue;}
            let at=u+(s.y-1.0)/18.0;
            let band=0.5+0.5*sin(10.0*at-phase+seed);
            let tint=mix(vec3f(0.08,0.72,1.0),vec3f(0.86,0.24,0.92),at*0.82+seed*0.18);
            let width=select(0.0021,0.0075+0.004*sin(at*35.0-phase),thick);
            c+=tint*fxGlow(s.x,width*(1.0-at*0.43))*(0.20+0.42*band)*(1.0-at*0.56)*mix(0.14,1.0,smoothstep(0.0,0.24,at));
            if thick && at<0.80 {
                let hem=sin(31.0*at-2.0*phase+f)*0.007+0.022*(1.0-at);
                c+=tint*(0.068*exp(-s.x*39.0)+0.11*fxGlow(s.x-abs(hem),0.0028))*(1.0-at/0.80)*smoothstep(0.0,0.22,at);
            }
        }
        c+=vec3f(0.79,0.35,1.0)*fxStar(previous-o,rd,0.0019+0.0021*seed);
    }
    c=c*(1.0-front.w)+front.rgb;
    for(var j=0;j<47;j++){
        let f=f32(j);
        let seed=hash21(vec2f(4.6,f));
        let life=fract(f*0.618+time*(0.12+0.06*seed));
        let pos=fxPolar(f*4.0+life*0.47)*(0.20+0.21*seed);
        let dist=fxRay(vec3f(pos.x,0.71*life,pos.y)-ro,rd);
        c+=vec3f(0.23,0.57,0.82)*sin(3.14159*life)*fxGlow(dist-0.004*seed,0.0014)*0.74;
    }
    return c;
}
