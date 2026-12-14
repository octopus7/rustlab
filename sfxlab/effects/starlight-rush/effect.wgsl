// A curved axis through the local volume. Each star accelerates from
// the far threshold, skims the walls and vanishes at the near end.
fn rushPoint(h:f32,a:f32,r:f32,time:f32)->vec3f {
    let z=0.68*h-0.34;
    let bend=vec2f(0.051*sin(6.2*h+time),0.054*sin(h*4.4-1.2*time));
    let radius=r*(0.32+0.65*sin(2.39*h+0.31));
    let arc=fxPolar(a+0.34*h+0.24*sin(5.3*h+time))*radius;
    return vec3f(arc+bend,z);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let p=ro-fxCenter;
    let swing=fxRotate(0.24+0.49*cos(time*0.63));
    let u=swing*p.xz;
    let v=swing*rd.xz;
    let o=vec3f(u.x,fxRotate(-0.13)*vec2f(p.y,u.y));
    let d=vec3f(v.x,fxRotate(-0.13)*vec2f(rd.y,v.y));
    let gold=vec3f(1.0,0.543,0.13);
    let turquoise=vec3f(0.05,0.89,1.0);
    let indigo=vec3f(0.37,0.134,1.0);
    let thrust=0.5-0.5*cos(2.11*time);
    let clock=time*0.92-0.31*sin(2.11*time);
    let gate=rushPoint(0.02,0,0,time);
    let portal=fxRay(gate-o,d);
    var c=studio(rd)+vec3f(0.034,0.052,0.154)*exp(-14.0*portal*portal);
    c+=turquoise*fxGlow(portal,0.062)*0.51;
    c+=gold*fxStar(gate-o,d,0.006+0.009*thrust);
    for(var i=0;i<11;i++){
        let x=f32(i);
        let h=fract(x/11.0+clock*0.25);
        let center=rushPoint(h,0,0,time);
        let hit=fxPlane(o-center,d,vec3f(0,0,1),0.0);
        let plane=(o+d*hit-center).xy;
        let r=length(plane);
        let edge=length(rushPoint(h,0,0.314,time)-center);
        let seg=fxFold(fxRotate(0.6*h-time*0.52)*plane,12.0);
        let segment=1.0-smoothstep(0.013,0.042,abs(seg.y));
        let light=mix(turquoise,indigo,h);
        if hit>0 {
            let fade=sin(fxTau*0.5*h)*smoothstep(0.08,0.52,abs(d.z));
            c+=light*fade*(fxGlow(r-edge,0.0037)*(0.12+0.37*segment)+0.066*fxGlow(r-0.68*edge,0.005));
        }
    }
    for(var j=0;j<233;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,12.03));
        let radius=0.095+0.238*sqrt(hash21(vec2f(f,1.85)));
        let theta=f*2.39996+time*0.095;
        let age=fract(seed+clock*(0.65+0.78*hash21(vec2f(2.73,f))));
        let h=age*(0.56+0.44*age);
        let tint=select(mix(indigo,turquoise,seed),gold,seed>0.89);
        let intensity=(0.5+0.5*seed)*smoothstep(0,0.075,h)*(1-smoothstep(0.71,1.0,h));
        let head=rushPoint(h,theta,radius,time);
        let lengthFactor=(0.022+0.27*thrust)*(0.35+0.65*seed);
        let tail=rushPoint(max(0.0,h-lengthFactor),theta,radius,time-0.032);
        let streak=fxTrail(o,d,head,tail);
        let width=0.00125+0.00137*seed;
        let light=fxGlow(streak.x,width)*(1.0-streak.y);
        let sparkle=fxStar(head-o,d,width)*0.38;
        c+=tint*intensity*(1.24*light+sparkle);
    }
    // A single gold courier runs the length of the tunnel.
    let travel=fract(clock*0.64);
    let courier=rushPoint(travel,0.0,0.023,time);
    let dist=fxRay(courier-o,d);
    let age=smoothstep(0.0,0.15,travel)*(1.0-smoothstep(0.76,1.0,travel));
    c+=age*(gold*fxGlow(dist,0.019)*2.13+vec3f(1.0)*fxStar(courier-o,d,0.013));
    for(var j=0;j<3;j++) {
        var prev=courier;
        for(var i=1;i<=18;i++) {
            let h=f32(i)/18.0;
            let a=h*9.0+f32(j)*fxTau/3.0-time*4.5;
            let next=rushPoint(max(0.0,travel-h*0.52),a,0.093*h,time);
            let line=fxTrail(o,d,prev,next);
            c+=gold*fxGlow(line.x,0.0036)*(1.0-h)*age*0.36*smoothstep(0.0,0.08,travel-h*0.52);
            prev=next;
        }
    }
    return c;
}
