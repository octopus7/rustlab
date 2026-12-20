// Chevron cross sections bevel into alternating layers of fired enamel,
// pale gold and the luminous core. Each has a separate lift phase.
fn chevrons(p: vec3f,t: f32) -> vec3f {
    var hit=vec3f(2.0,0.0,0.0);
    for(var i=0;i<3;i++) {
        let k=f32(i);
        let beat=0.5+0.5*sin(3.6*t-1.52*k+2.14);
        let lift=0.207+0.157*k+0.032*beat;
        let q=vec3f(abs(p.x),p.y-lift,abs(p.z));
        let thick=q.z+q.x*0.052;
        let ridge=abs(q.y-0.071+q.x*0.56)*0.871;
        let end=q.x+0.23*q.y;
        let d=max(ridge-0.046,end-0.189-k*0.018);
        let body=max(max(d,thick-0.032),d*0.70+thick*0.71-0.015)-0.002;
        if body<hit.x {hit=vec3f(body,d,beat);}
    }
    return hit;
}

fn ascension(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=fxRotate(0.33*sin(time*1.8)-0.14);
    let xz=yaw*ro.xz;
    let rv=yaw*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(rv.x,rd.y,rv.y);
    let mint=vec3f(0.06,0.89,0.83);
    let gold=vec3f(1.0,0.71,0.23);
    let navy=vec3f(0.016,0.16,0.23);
    var color=fxFloor(o,d,mint*0.17,0.39);
    var cutoff=8.0;
    let area=boxRange(o,d,vec3f(-0.32,0.015,-0.11),vec3f(0.32,0.72,0.11));
    var t=area.x;
    var nearest=1.0;
    for(var i=0;i<74 && t<area.y;i++) {
        let p=o+d*t;
        let c=chevrons(p,time);
        nearest=min(nearest,c.x);
        if c.x<0.00031 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*chevrons(p+e.xyy,time).x+e.yyx*chevrons(p+e.yyx,time).x+
                            e.yxy*chevrons(p+e.yxy,time).x+e.xxx*chevrons(p+e.xxx,time).x);
            let border=fxBrass(n,d,gold)*(0.86+0.12*sin(28.0*p.x+12.0*p.y+2.7*time))+gold*(0.13+0.13*c.z);
            let crosswise=fract(abs(p.x)*31.0);
            let inlay=smoothstep(0.55,0.9,crosswise)*(1.0-smoothstep(-0.003,0.002,c.y));
            let band=abs(p.z)+abs(p.x)*0.052;
            let goldSpine=fxGlow(c.y+0.009,0.0013)*0.33;
            let wash=smoothstep(0.0,0.33,p.y+0.10*sin(37.0*p.x));
            let gleam=fxGlow(p.x-0.24*sin(2.4*time-p.y*0.53),0.029);
            let pattern=0.18*noise3(p*32.0)+0.12*inlay;
            let enamel=fxBrass(n,d,navy)+mint*(0.042+0.42*c.z+0.19*gleam+pattern)+vec3f(0.49,0.79,0.64)*gleam*0.56;
            color=mix(enamel,border*(1.0-0.30*inlay)+goldSpine*gold,smoothstep(-0.018,-0.016,c.y));
            color+=gold*fxGlow(band-0.007,0.0015)*0.43;
            color+=mint*fxGlow(c.y+0.023,0.0014)*(0.12+0.57*c.z);
            color+=mint*0.06*wash;
            cutoff=t;
            break;
        }
        t+=max(0.00025,c.x*0.92);
    }
    let h=fxPlane(o,d,vec3f(0,1,0),0.017);
    if h>0.0 && h<cutoff {
        let pos=(o+d*h).xz;
        let r=length(pos);
        let segments=fxFold(fxRotate(time*0.52)*pos,36.0);
        let dots=fxFold(fxRotate(-time*0.87)*pos,8.0);
        let rise=fract(time*0.73);
        let scallop=abs(abs(dots.x-0.30)+abs(dots.y)-0.020);
        let tick=fxGlow(abs(segments.y)+max(abs(segments.x-0.24)-0.019,0.0),0.002);
        color+=mint*(fxGlow(r-0.265,0.0023)+fxGlow(r-0.208,0.002))*0.73;
        color+=gold*(tick+fxGlow(scallop,0.0023));
        color+=mint*fxGlow(r-rise*0.432,0.009)*sin(3.14159*rise);
    }
    if cutoff>7.0 {color+=mint*0.14*exp(-max(0.0,nearest)*47.0);}
    // Triangular splinters and streamers share a rising motion. Their
    // parallax and occlusion change as the camera travels around the badge.
    for(var i=0;i<78;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,1));
        let m=hash21(vec2f(k,2));
        let height=fract(0.35*time+0.20*seed*time+0.618034*k);
        let angle=k*2.39996+height*0.76;
        let x=fxPolar(angle)*(0.113+m*0.18+0.066*height);
        let pulse=sin(3.14159*height);
        let tint=select(gold,mint,m>0.43);
        let head=vec3f(x.x,0.029+height*(0.44+0.26*m),x.y);
        let trail=fxTrail(o,d,head,head-vec3f(0,(0.035+0.20*seed)*height,0));
        if trail.z>=cutoff || trail.x>0.08 {continue;}
        let thin=0.00067+0.0019*seed;
        color+=tint*fxGlow(trail.x,thin)*pow(1.0-trail.y,2.1)*pulse*0.59;
        if i%4==0 {
            color+=tint*fxStar(head-o,d,thin*1.28)*pulse;
        }
    }
    for(var i=0;i<12;i++){
        let k=f32(i);
        let age=fract(0.51*time+k*0.618034);
        let a=k*2.39996-time*0.72;
        let v=fxPolar(a);
        let pos=vec3f(v.x*0.307,0.052+0.57*age,v.y*0.307);
        let t0=fxPlane(o-pos,d,vec3f(v.x,0,v.y),0.0);
        if t0>0.0 && t0<cutoff {
            let rel=o+t0*d-pos;
            let side=abs(dot(rel.xz,vec2f(v.y,-v.x)));
            let shape=abs(rel.y+side*1.1)+max(0.0,side-0.029);
            color+=gold*fxGlow(shape,0.0031)*sin(3.14159*age);
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(ascension(ro,normalize(rd+footprint),time) + ascension(ro,normalize(rd-footprint),time));
}
