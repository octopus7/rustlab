fn spiralOrigin(age:f32,arm:f32)->vec3f {
    let t=clamp(age,0.0,1.0);
    let collapse=max(0.0,1.0-t*t*t);
    let phi=arm+2.0*t+6.9*(1.0-sqrt(collapse));
    let drift=fxPolar(phi)*0.274*pow(collapse,0.61);
    return vec3f(drift.x,0.035*sin(phi*2.0)*collapse,drift.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    // View the orbital plane tilted away from the floor.
    let eye=ro-fxCenter;
    let lean=0.41*sin(0.49*time);
    let a=fxRotate(-lean)*eye.xy;
    let b=fxRotate(-lean)*rd.xy;
    let o=vec3f(a.x,fxRotate(0.49)*vec2f(a.y,eye.z));
    let d=vec3f(b.x,fxRotate(0.49)*vec2f(b.y,rd.z));
    let phase=fract((time+0.65)/4.8)*4.8;
    let age=phase/3.34;
    let cycle=fxTau*phase/4.8;
    let impact=phase-3.34;
    let amber=vec3f(1,0.365,0.095);
    let blue=vec3f(0.161,0.55,1.0);
    let rose=vec3f(1,0.12,0.54);
    let rho=fxRay(o,d);
    let event=exp(-8.6*abs(impact));
    var c=studio(rd)+mix(vec3f(0.069,0.031,0.092),rose,event)*exp(-22*rho*rho);
    let line=fxPlane(o,d,vec3f(0,1,0),0.0);
    if line>0.0 {
        let p=(o+d*line).xz;
        let r=length(p);
        let twist=atan2(p.y,p.x)-cycle;
        let bend=fxPolar(twist+10.0*r)*r*15;
        let nebula=fbm(bend+vec2f(time*0.26,0));
        let field=0.038+0.7*pow(nebula,3.8);
        let bands=0.6+0.4*sin(64.0*r-time*6.0+nebula*5.5+2.0*twist);
        let mask=(1.0-smoothstep(0.25,0.42,r))*smoothstep(0.0,0.2,abs(d.y));
        c+=mix(rose,blue,0.5+0.5*cos(twist+17*r))*field*bands*mask;
        if impact>0.0 {
            let spread=0.414*(1-exp(-3.1*impact));
            let wave=fxGlow(r-spread,0.008)+0.37*fxGlow(r-0.83*spread,0.004);
            c+=mix(amber,rose,saturate(r*2.2))*wave*1.45*exp(-1.4*impact)*mask*(1.0-smoothstep(1.19,1.46,impact));
        }
    }
    let onset=smoothstep(0.0,0.42,phase);
    if impact<0.45 {
        for(var k=0;k<2;k++){
            let arm=f32(k)*fxTau*0.5;
            let tint=select(blue,amber,k>0);
            let head=spiralOrigin(age,arm);
            let dr=fxRay(head-o,d);
            let glare=exp(-max(0.0,impact)*13.0)*onset;
            c+=tint*glare*fxGlow(dr,0.042)*1.44+vec3f(1.0)*glare*fxStar(head-o,d,0.013);
            if dr<0.041 {c+=glare*(tint+0.74)*smoothstep(0.0,0.008,0.041-dr);}
            var last=head;
            var streak=0.0;
            for(var j=1;j<=60;j++){
                let u=f32(j)/60.0;
                let t=age-u*0.365;
                let pos=spiralOrigin(t,arm);
                let path=fxTrail(o,d,last,pos);
                let tail=1.0-u+(1.0-path.y)/60.0;
                let w=0.0015+0.021*tail*tail;
                streak=max(streak,tail*fxGlow(path.x,w)*smoothstep(0.0,0.087,t));
                last=pos;
            }
            c+=tint*streak*(1-smoothstep(0.0,0.45,impact));
        }
    }
    let decay=1.0-smoothstep(0.79,1.46,impact);
    if impact>=0.0 {
        let burst=0.29*(1.0-exp(-3.2*impact));
        c+=rose*decay*fxGlow(rho-burst,0.007)*0.34;
        c+=mix(vec3f(1,0.84,0.32),rose,saturate(impact))*decay*fxGlow(rho,0.058-0.026*impact);
        c+=vec3f(0.97,0.78,0.51)*decay*smoothstep(0.0,0.075,impact)*fxStar(o,d,0.018);
    }
    c+=vec3f(1,0.85,0.73)*event*(fxStar(o,d,0.024)*1.2+fxGlow(rho,0.062)*0.56);
    // Each spark follows the impulse of a different ray of the explosion.
    for(var j=0;j<152;j++) {
        let id=f32(j);
        let seed=hash21(vec2f(0.23,id));
        let azimuth=2.39996*id+0.16*time;
        let tangent=fxPolar(azimuth);
        let dy=hash21(vec2f(id,9.3))-0.5;
        let u=max(0.0,impact-0.127*seed);
        let v=vec3f(tangent.x,dy*2.58,tangent.y);
        let speed=0.25+0.158*seed;
        let dust=normalize(v)*(speed+0.018);
        let twinkle=cos(id+1.42*time);
        c+=mix(rose,blue,seed)*(0.19+0.12*twinkle)*fxStar(dust-o,d,0.0018);
        var pos=normalize(v)*speed*(1.0-exp(-2.62*u));
        if impact<0.0 {
            pos=vec3f(tangent.x,dy*0.57,tangent.y)*speed*(1.0-0.96*pow(age,5.35));
        }
        let lengthFactor=0.11*exp(-2.7*u);
        let ray=fxTrail(o,d,pos,pos*(1.0-lengthFactor));
        let amount=select(0.4*onset,1.85*exp(-1.27*u)*decay,impact>0.0);
        c+=mix(blue,amber,seed)*fxGlow(ray.x,0.0017+seed*0.0016)*amount*(0.55+0.45*cos(time*3.0+id));
    }
    return c;
}
