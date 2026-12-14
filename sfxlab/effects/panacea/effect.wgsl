fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const rose = vec3f(0.97,0.114,0.43);
const lilac = vec3f(0.53,0.21,1.0);
const amber = vec3f(1.0,0.68,0.24);
const pearl = vec3f(1.0,0.76,0.86);

fn mandala(q: vec2f,t: f32) -> vec3f {
    let r = length(q);
    let theta = atan2(q.y,q.x);
    let layer = fxFold(fxRotate(t*0.43)*q,8.0);
    let inner = fxFold(fxRotate(-t*0.58)*q,8.0);
    let edge = fxFold(fxRotate(t*0.23)*q,24.0);
    let petal = length((layer.xy-vec2f(1.68,0))*vec2f(0.49,1.27))-0.617;
    let crossPetal = length((inner.xy-vec2f(1.17,0))*vec2f(0.55,1.29))-0.47;
    let diamond = abs(edge.x-3.011)+abs(edge.y)*1.39-0.24;
    let ticks = pow(max(cos(theta*96.0-t*3.58),0.0),6.0);
    let trim = fxGlow(r-2.76,0.024)+fxGlow(r-3.29,0.026);
    let a = amber*(0.71*fxGlow(diamond,0.023)+0.51*trim+0.57*ticks*fxGlow(r-3.45,0.069));
    let b = lilac*(0.55*fxGlow(petal,0.019)+0.61*fxGlow(crossPetal,0.022));
    let outline = fxGlow(r-1.59-0.14*sin(theta*8.0+t*4.61),0.036);
    return a+b+rose*(0.41*outline+0.28*exp(-sq(r/2.38)));
}

// Narrow curls rotate around a broad upward current. Each streamer is
// integrated along the viewing ray to preserve shafts at oblique angles.
fn shafts(o: vec3f,d: vec3f,t: f32) -> vec3f {
    let span = boxRange(o,d,vec3f(-3.47,-2.58,-3.47),vec3f(3.47,3.88,3.47));
    if (span.y<span.x) {return vec3f(0);}
    let size = (span.y-span.x)/54.0;
    var light = vec3f(0);
    for (var i=0;i<54;i++) {
        let p = o+d*(span.x+(f32(i)+0.5)*size);
        let h = (p.y+2.58)/6.46;
        let r = length(p.xz);
        let a = atan2(p.z,p.x);
        let low = 1.0-smoothstep(0.09,0.72,h);
        let high = 1.0-smoothstep(0.45,1.0,h);
        let whirl = a+1.17*h-t*0.89;
        let plume = noise3(vec3f(fxPolar(whirl)*4.15,h*3.4-t*1.89));
        let flare = pow(0.5+0.5*cos(whirl*11.0),8.0);
        let ring = exp(-sq((r-2.55+0.57*h)/0.29));
        let beam = exp(-sq(r/(0.28+0.21*h)));
        let fog = exp(-sq(r/2.13))*plume;
        let hue = mix(rose,lilac,h);
        light += size*(hue*(ring*low*plume*(0.44+0.83*flare)+fog*high*0.107)+pearl*beam*high*0.74);
    }
    return light;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o = (ro-fxCenter)*10.0;
    let ground = -2.58;
    var rgb = studio(rd);
    let z = fxPlane(o,rd,vec3f(0,1,0),ground);
    if (z>0.0) {
        let q = (o+z*rd).xz;
        rgb+=mandala(q,time);
    }
    rgb+=shafts(o,rd,time);
    let origin = vec3f(0,ground,0);
    for (var k=0;k<3;k++) {
        let j = f32(k);
        let u = fract(time*0.31+j/3.0);
        let radius = 0.66+3.24*u;
        let h = 1.0+0.51*(1.0-u);
        let p = (o-origin)/vec3f(1,h,1);
        let d = normalize(rd/vec3f(1,h,1));
        let hull = fxBall(p,d,radius);
        if (hull.x>hull.y) {continue;}
        for (var side=0;side<2;side++) {
            let q = p+d*select(hull.x,hull.y,side==1);
            if (q.y<0.0) {continue;}
            let n = normalize(q);
            let a = atan2(q.z,q.x);
            let rim = pow(1.0-abs(dot(d,n)),2.31);
            let phase = 2.31*time-j*2.09;
            let height = 0.41+0.25*sin(a*7.0+phase);
            let tracing = exp(-sq((n.y-height)/0.016));
            let run = fxFold(fxRotate(phase*0.41)*n.xz,14.0);
            let beam = exp(-sq(run.y/0.016))*smoothstep(0.34,0.81,n.y);
            let pattern = 0.39+0.61*noise3(n*4.2+vec3f(time));
            let tint = mix(rose,lilac,u);
            let glow = tint*(0.69*rim+0.28*tracing+0.16*beam)*pattern;
            rgb+=glow*sin(3.14159*u);
        }
    }
    // Seven sweeping ribbons of light carry dislodged sparks into the sky.
    for (var j=0;j<7;j++) {
        let f = f32(j);
        var prev = origin+radial(f*fxTau/7.0+time*0.74,2.9,0);
        var glow = vec3f(0);
        for (var i=1;i<=39;i++) {
            let u = f32(i)/39.0;
            let angle = f*fxTau/7.0+time*0.74+3.76*u;
            let r = 2.9*sq(1.0-u)+0.81*sin(1.47*3.14159*u);
            let p = origin+radial(angle,r,5.93*u);
            let line = fxTrail(o,rd,prev,p);
            let v = u+(line.y-1.0)/39.0;
            let spark = pow(0.5+0.5*cos(17.0*v-5.67*time+f),5.0);
            let tint = mix(rose,amber,spark);
            let width = 0.021+0.031*spark;
            let value = fxGlow(line.x,width)*sin(3.14159*v);
            glow=max(glow,tint*value*(0.49+0.44*spark));
            prev=p;
        }
        rgb+=glow;
    }
    for (var i=0;i<96;i++) {
        let j = f32(i);
        let age = fract(time*0.38+j*0.75487);
        let r = 0.34+3.03*hash21(vec2f(j,46.2))-0.26*age;
        let p = radial(j*2.39+0.84*age,r,ground+6.42*age);
        let w = 0.011+0.039*hash21(vec2f(j,86));
        let hue = mix(lilac,amber,age);
        rgb+=hue*fxStar(p-o,rd,w)*sin(3.14159*age)*(0.79+0.18*cos(time*4.67+j));
    }
    // A compact white core flashes when a new pulse is born.
    let launch = fract(time*0.93);
    let flare = exp(-sq((launch-0.13)/0.058));
    rgb += amber*flare*fxStar(origin-o,rd,0.109);
    return rgb;
}
