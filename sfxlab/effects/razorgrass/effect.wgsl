// A bent blade follows the passing pressure wave, then settles back
// independently. Rank and file describe the arc of the grass bed.
fn bladeRoot(i:f32,v:f32)->vec3f {
    let a=i*0.114+0.069*v;
    let r=0.293+0.037*v;
    return vec3f(r*sin(a),0.006,r*cos(a)-0.113);
}
fn bend(base:vec3f,u:f32,seed:f32,t:f32)->vec3f {
    let front=fract(0.419*t-0.354*base.x-0.21*base.z);
    let hit=smoothstep(0.0,0.183,front)*(1.0-smoothstep(0.273,0.887,front));
    let arc=sin(u*2.42);
    let height=(0.225+0.383*hit)*(0.69+0.31*seed);
    let dx=0.071*sin(t*3.84+seed*9.21)*(1.0-hit)-0.061*hit;
    let dz=0.169*cos(front*4.81)*hit-0.052;
    return base+vec3f(dx*u*u,arc*height*0.35+u*height*0.623,dz*u*u);
}
fn surge(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let jade=vec3f(0.116,0.831,0.462);
    let gold=vec3f(1.0,0.876,0.241);
    let dark=vec3f(0.026,0.163,0.081);
    var color=fxFloor(ro,rd,jade*0.117,0.382);
    var stop=4.0;
    let floorZ=fxPlane(ro,rd,vec3f(0,1,0),0.002);
    if floorZ>0.0 {
        let q=(ro+rd*floorZ).xz;
        let p=vec2f(q.x,q.y+0.113);
        let d=abs(length(p)-0.303);
        let edge=1.0-smoothstep(1.06,1.41,abs(atan2(p.x,p.y)));
        color+=jade*edge*(0.109+0.37*noise3(vec3f(q*69.0,t)))*fxGlow(d,0.071);
    }
    for(var j=0;j<105;j++){
        let f=f32(j);
        let i=floor(f/5.0)-10.0;
        let lane=f32(j%5)-2.0;
        let seed=hash21(vec2f(f,42.61));
        let base=bladeRoot(i,lane);
        let tip=bend(base,1.0,seed,t);
        if fxTrail(ro,rd,base,tip).x>0.129 {continue;}
        let phase=fract(0.419*t-0.354*base.x-0.21*base.z);
        let flash=smoothstep(0.058,0.226,phase)*(1.0-smoothstep(0.258,0.688,phase));
        let side=fxPolar(2.39996*f+t*0.17);
        let across=normalize(vec3f(side.x,0,side.y));
        var prev=base;
        for(var k=1;k<=7;k++){
            let u=f32(k)/7.0;
            let p=bend(base,u,seed,t);
            let normal=normalize(cross(across,p-prev));
            let z=fxPlane(ro-prev,rd,normal,0.0);
            if z>0.0 && z<stop {
                let local=ro+rd*z-prev;
                let w=local.y/(p.y-prev.y);
                let sidePos=dot(local-(p-prev)*w,across);
                let h=(f32(k)-1.0+w)/7.0;
                let width=(0.010+0.013*seed)*(1.0-h*h)*(1.0-0.27*h);
                if w>=0.0 && w<=1.0 && abs(sidePos)<width {
                    let light=0.53+0.53*abs(dot(normal,normalize(vec3f(-0.48,0.91,0.66))));
                    let tone=mix(dark,jade,clamp(0.16+0.71*h+0.16*seed,0.0,1.0));
                    let vein=fxGlow(sidePos,0.00113);
                    color=tone*light+gold*(0.211*vein+0.21*h*h);
                    color+=mix(jade,gold,h)*flash*fxGlow(h-1.74*phase,0.061);
                    stop=z;
                }
            }
            prev=p;
        }
    }
    for(var j=0;j<95;j++){
        let f=f32(j);
        let i=floor(f/5.0)-9.0;
        let lane=f32(j%5)-2.0;
        let seed=hash21(vec2f(f+5.0,42.61));
        let base=bladeRoot(i,lane);
        let age=fract(0.419*t-0.354*base.x-0.21*base.z-0.169-0.154*seed);
        let origin=bend(base,1.0,seed,t-age/0.419);
        let duration=clamp(age*1.69,0.0,1.0);
        let lift=sin(duration*3.14159);
        let d=origin+vec3f(0.111*duration,0.161*lift-0.177*duration,0.124*duration*(seed-0.53))-ro;
        if dot(d,rd)>stop {continue;}
        let width=0.0019+0.0021*seed;
        let trail=fxTrail(vec3f(0),rd,d,d+vec3f(-0.034,0.12*duration-0.067,-0.018));
        let c=mix(jade,gold,seed);
        color+=c*lift*(0.47*fxGlow(trail.x,width*0.64)*(1.0-trail.y)+fxGlow(fxRay(d,rd),width));
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let offset=0.249*(dpdx(rd)+dpdy(rd));
    return 0.5*(surge(ro,normalize(rd+offset),t)+surge(ro,normalize(rd-offset),t));
}
