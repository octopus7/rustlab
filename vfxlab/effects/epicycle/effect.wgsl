// Pitch radii: 18 : 12 : 42. A locked annulus gives carrier speed 3/10
// and planetary spin -3/4 of the sun's speed. The tooth phase closes after
// folding the three carriers into a single sector.
fn train(p: vec3f, a: f32) -> vec2f {
    let r = length(p.xy);
    let z = abs(p.z);
    let sun = fxRotate(-a)*p.xy;
    let theta = atan2(sun.y, sun.x);
    let orbit = fxFold(fxRotate(-0.3*a)*p.xy, 3.0);
    let wheel = fxRotate(1.05*a)*(orbit.xy-vec2f(0.243,0));
    let d = length(wheel);
    let tooth = clamp(1.55*cos(18.0*theta),-1.0,1.0);
    let toothP = clamp(1.55*cos(12.0*atan2(wheel.y,wheel.x)),-1.0,1.0);
    let toothR = clamp(1.55*cos(42.0*atan2(p.y,p.x)),-1.0,1.0);
    let spokes = fxFold(sun,6.0);
    let cut = length(spokes.xy-vec2f(0.093,0.0));
    let disk = max(max(r-0.141-0.011*tooth, 0.026-cut),z-0.023);
    let rim = max(abs(r-0.366)-0.023, z-0.024);
    let ring = max(max(0.345-0.011*toothR-r, r-0.382), z-0.022);
    let boss = min(max(r-0.062,z-0.037),length(vec2f(r-0.056,z-0.040))-0.006);
    var h = vec2f(min(min(rim,ring),min(disk,boss)),1.0);
    let window = length(fxFold(wheel,4.0).xy-vec2f(0.054,0));
    let planet = max(max(d-0.093+0.011*toothP,0.014-window),z-0.021);
    if planet<h.x {h=vec2f(planet,2);}
    let edge = min(length(vec2f(d-0.034,z-0.022))-0.008,length(vec2f(r-0.36,z-0.025))-0.006);
    if edge<h.x {h=vec2f(edge,3);}
    let light = min(length(p)-0.064,length(vec2f(d,z))-0.036);
    if light<h.x {h=vec2f(light,4);}
    return h;
}

fn shade(ro: vec3f,rd: vec3f,time:f32) -> vec3f {
    let a = time * 1.25;
    let tilt=fxRotate(0.33+0.15*sin(0.71*time));
    let swivel=fxRotate(-0.38+0.32*sin(0.42*time));
    let pos=ro-fxCenter;
    let e=swivel*pos.xz;
    let v=swivel*rd.xz;
    let o=vec3f(e.x,tilt*vec2f(pos.y,e.y));
    let d=vec3f(v.x,tilt*vec2f(rd.y,v.y));
    let reach=boxRange(o,d,vec3f(-0.4,-0.4,-0.08),vec3f(0.4,0.4,0.08));
    var t=reach.x;
    var end=20.0;
    let teal=vec3f(0.08,0.97,0.78);
    let solar=vec3f(1.0,0.49,0.1);
    var c=fxFloor(ro,rd,vec3f(0.09,0.066,0.032),0.29);
    for(var i=0;i<100 && t<reach.y;i++){
        let p=o+d*t;
        let hit=train(p,a);
        if hit.x<0.0007 {
            let eps=vec2f(0.0018,-0.0018);
            let n=normalize(eps.xyy*train(p+eps.xyy,a).x+eps.yxy*train(p+eps.yxy,a).x
                         +eps.yyx*train(p+eps.yyx,a).x+eps.xxx*train(p+eps.xxx,a).x);
            end=t;
            let r=length(p.xy);
            let k=fxFold(fxRotate(-0.30*a)*p.xy,3.0);
            let q=k.xy-vec2f(0.243,0);
            let color=select(vec3f(1.0,0.59,0.19),vec3f(0.04,0.43,0.46),hit.y==2.0);
            let key=normalize(vec3f(-0.53,0.64,0.40));
            let light=max(0.0,dot(n,key));
            c=fxBrass(n,d,color)*(0.65+0.58*light);
            let grain=noise3(p*437.0);
            let band=1.0-0.31*smoothstep(0.55,0.85,0.5+0.5*sin(551.0*r));
            c*=0.60+0.28*band+0.20*grain;
            if hit.y>3.5 {
                let energy=0.62+0.21*sin(4.0*time+2.1*k.z);
                c=select(solar,teal,r>0.12)*(energy+pow(max(0.0,-dot(n,d)),3.0));
            } else if r>0.388 && abs(p.z)<0.023 {
                let s=fxFold(p.xy,30.0);
                let motif=min(abs(abs(s.y)*0.56+abs(p.z)-0.013),abs(abs(p.z)-0.019));
                c*=0.28;
                c+=mix(solar,teal,0.51+0.49*cos(s.z*fxTau/10.0-time))*fxGlow(motif,0.002);
            } else if r>0.35 && abs(p.z)>0.021 {
                let s=fxFold(p.xy,72.0);
                let tick=abs(s.y)+max(abs(s.x-0.375)-0.008,0.0);
                c+=solar*fxGlow(tick,0.0018)*(0.86+0.53*sin(5.0*time-0.524*s.z));
            } else if hit.y<2.5 && abs(p.z)>0.017 {
                let size=select(r,length(q),r>0.158);
                let trim=select(abs(size-0.128),abs(size-0.073),r>0.158);
                c+=select(solar,teal,r>0.158)*fxGlow(trim,0.0016)*0.86;
            }
            break;
        }
        t+=max(0.0005,hit.x*0.47);
    }
    if dot(-o,d)<end+0.07 { c+=solar*fxStar(-o,d,0.020)*0.47; }
    // Luminous teeth at the rim leave helical afterimages.
    for(var i=0; i<48; i++){
        let j=f32(i%16)/16.0;
        let phase=a+fxTau*f32(i/16)/3.0-0.36*j;
        let delta=vec3f(fxPolar(phase)*0.412,0.060*sin(phase*3.0))-o;
        if dot(delta,d)<end {
            let falloff=(1.0-j)*(1.0-j);
            c+=teal*(fxGlow(fxRay(delta,d),0.004)*falloff+select(0.0,fxStar(delta,d,0.004),i%16==0));
        }
    }
    for(var j=0;j<3;j++){
        let dir=fxPolar(f32(j)*fxTau/3.0+0.30*a);
        let point=vec3f(0.243*dir,0);
        let delta=point-o;
        if dot(delta,d)<end+0.04 {c+=teal*fxStar(delta,d,0.009)*0.50;}
        let pulse=fract(0.69*time+f32(j)*0.333333);
        for(var side=-1;side<=1;side+=2){
            let z=f32(side)*0.054;
            let trail=fxTrail(o,d,vec3f(0.042*dir,z),vec3f(0.23*dir,z));
            if trail.z<end {
                c+=mix(solar,teal,trail.y)*fxGlow(trail.x,0.0016)*(0.23+1.3*exp(-203.0*(pulse-trail.y)*(pulse-trail.y)));
            }
        }
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
