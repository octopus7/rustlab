// A stone and orichalcum portal. The stars occupy a second volume behind
// the aperture. Moving the camera slides the foreground rim across them.
fn gateShape(p: vec3f) -> vec2f {
    let s = fxFold(p.xy,16.0);
    let r = length(p.xy);
    let ring = max(abs(r-0.331)-0.024,abs(p.z)-0.022);
    let rim = max(ring, abs(s.y)-0.060) - 0.002;
    let flange = length(vec2f(abs(r-0.332)-0.025,abs(p.z)-0.021))-0.006;
    let star = fxFold(p.xy,8.0);
    let crest = dot(abs(vec3f(star.x-0.359, star.y,p.z)),vec3f(0.56,1.1,0.83))-0.029;
    let inset = dot(abs(vec3f(star.x-0.358,star.y,abs(p.z)-0.023)),vec3f(0.52,1.0,0.7))-0.018;
    var hit = vec2f(rim,1);
    if min(flange,crest)<hit.x {hit=vec2f(min(flange,crest),2.0);}
    if inset<hit.x {hit=vec2f(inset,3.0);}
    return hit;
}

fn galaxy(point: vec2f, rd: vec3f, time: f32) -> vec3f {
    let q = point + rd.xy*0.093 + vec2f(0.034,-0.023);
    let p = fxRotate(-0.17*time) * (q*vec2f(0.91,1.26));
    let r = length(p);
    let a = atan2(p.y,p.x);
    let spiral = fxRotate(7.7*r + 1.4*log(r+0.04))*p;
    let dust = fbm3(vec3f(spiral*21.0, time*0.24));
    let ridge = fbm3(vec3f(spiral*57.0,time*0.14));
    let lane = 0.5+0.5*cos(3.0*a + 24.0*r + 3.5*log(r+0.04) + 4.3*dust);
    let tint = mix(vec3f(0.18,0.21,0.90),vec3f(0.84,0.21,0.89),ridge);
    var c = vec3f(0.018,0.012,0.091) + tint*(0.08+dust*dust)*(0.28 + lane*1.44);
    c += vec3f(0.45,0.91,1.0)*exp(-28.0*r) * (1.0+1.15*lane);
    c += vec3f(1.0,0.72,0.95)*fxStar(vec3f(p,0), vec3f(0,0,1),0.006);
    // Two depths of stars make different displacements under parallax.
    for(var j=0;j<2;j++){
        let uv=(point + (0.036+0.14*f32(j))*rd.xy)*(44.0 + 21.0*f32(j));
        let cell = floor(uv);
        let seed = hash21(cell);
        let pos = fract(uv)-0.18-0.64*vec2f(hash21(cell+5.2),hash21(cell+8.1));
        let lum = smoothstep(0.83,1.0,seed)*(0.67+0.33*cos(4.0*time+seed*143.0));
        c += vec3f(0.82,0.92,1.0)*lum*exp(-dot(pos,pos)*121.0);
    }
    let lip = abs(length(point)-0.303);
    return c + vec3f(0.18,0.66,1.0)*fxGlow(lip,0.005);
}

fn portal(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let heading = fxRotate(-0.28);
    let eye = ro-fxCenter-vec3f(0.0,0.01,0.0);
    let v = heading*eye.xz;
    let w = heading*rd.xz;
    let o = vec3f(v.x,eye.y*1.10,v.y);
    let d0 = vec3f(w.x,rd.y*1.10,w.y);
    let d = normalize(d0);
    var color = fxFloor(ro,rd,vec3f(0.08,0.10,0.39),0.35);
    let box = boxRange(o,d,vec3f(-0.47,-0.47,-0.12),vec3f(0.47,0.47,0.12));
    let aperture = fxPlane(o,d,vec3f(0,0,1),0.0);
    var limit = 20.0;
    if aperture > 0.0 && length((o+d*aperture).xy)<0.312 {
        limit = aperture;
        color = galaxy((o+d*aperture).xy,d,time);
    }
    var march = box.x;
    let turn = fxRotate(-time*0.16);
    for(var i=0; i<75 && march<min(box.y,limit); i++) {
        let pt = o + d*march;
        let p = vec3f(turn*pt.xy,pt.z);
        let dist = gateShape(p);
        if dist.x<0.00045 {
            let e = vec2f(0.0006,-0.0006);
            let n = normalize(e.xyy*gateShape(p+e.xyy).x + e.yyx*gateShape(p+e.yyx).x
                + e.yxy*gateShape(p+e.yxy).x + e.xxx*gateShape(p+e.xxx).x);
            let mat = select(vec3f(0.143,0.22,0.36),vec3f(1.0,0.59,0.21),dist.y>1.5);
            color = fxBrass(n,vec3f(turn*d.xy,d.z),mat)*(0.81+0.27*noise3(p*172.0));
            let b = fxFold(p.xy,48.0);
            let glyph = abs(abs(b.x-0.332)+abs(b.y)*0.96-0.010);
            if dist.y<1.5 && abs(p.z)>0.019 {
                color+=vec3f(0.43,0.88,1)*fxGlow(glyph,0.0015)*(0.53+0.38*sin(time*2.7+b.z*0.5));
            }
            if dist.y>2.5 {
                let sparkle = dot(n,normalize(vec3f(-0.8,0.9,0.4)));
                color=vec3f(0.09,0.58,0.82)*(0.75+0.64*sparkle) + 0.42*pow(abs(sparkle),4.0);
            }
            limit = march;
            break;
        }
        march+=dist.x*0.69;
    }
    for (var j=0;j<2;j++){
        let t = fxPlane(o,d,vec3f(0,0,1),select(-0.052,0.052,j==0));
        if t<=0 || t>limit {continue;}
        let q = (o+d*t).xy;
        let r = length(q);
        let a = atan2(q.y,q.x);
        let s = fxFold(fxRotate(time*0.48)*q,36.0);
        let tick = abs(s.y) + max(0.0,abs(s.x-0.397)-0.007);
        let edge = fxGlow(r-0.393,0.0012)*(0.5+0.45*sin(a*6.0+time*3.5));
        let rune = fxGlow(tick,0.0013)*smoothstep(-0.4,0.9,cos(s.z*fxTau/6.0));
        color += vec3f(0.89,0.55,0.22)*(edge+rune);
        color += vec3f(0.12,0.43,0.81)*fxGlow(r-0.302+0.006*sin(12.0*a+time*4.0),0.003);
    }
    for(var i=0;i<40;i++){
        let f=f32(i);
        let phase=fract(0.22*time+f*0.618);
        let angle = f*2.254+1.49*phase;
        let q=fxPolar(angle)*(0.29+0.126*phase);
        let delta=vec3f(q,sin(f*6.03)*phase*0.30)-o;
        if dot(delta,d)<limit {
            color+=vec3f(0.4,0.75,1)*sin(phase*3.14159)*fxStar(delta,d,0.0019+0.0017*hash21(vec2f(f,2)));
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let dx = dpdx(rd);
    let dy = dpdy(rd);
    return (portal(ro, normalize(rd + 0.27*dx - 0.13*dy), time)
          + portal(ro, normalize(rd - 0.26*dx - 0.23*dy), time)
          + portal(ro, normalize(rd + 0.02*dx + 0.34*dy), time))/3.0;
}
