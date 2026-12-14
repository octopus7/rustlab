// A hollow glass sphere carries its own wave field. The ship samples that
// field at the bow and stern, then rocks about its centre of buoyancy.
fn swell(p: vec2f, t: f32) -> f32 {
    return -0.076+0.014*sin(15.4*p.x+9.4*p.y-1.86*t)+0.009*sin(-12.1*p.x+17.1*p.y-2.9*t)
        +0.005*sin(39.6*p.x-7.1*p.y-3.6*t);
}

fn voyager(p: vec3f, t: f32) -> vec3f {
    let angle=atan2(swell(vec2f(0.101,0.0),t)-swell(vec2f(-0.101,0.0),t),0.202);
    let s=vec3f(fxRotate(-angle)*vec2f(p.x,p.y-swell(vec2f(0),t)),p.z);
    let width=0.066-2.43*s.x*s.x;
    let side=max(abs(s.z)-width,abs(s.x)-0.162);
    let hull=max(max(side-0.20*s.y,-s.y-0.024),s.y-0.052-0.68*s.x*s.x);
    let sideRail=length(vec2f(side-0.011,s.y-0.053-0.68*s.x*s.x))-0.0045;
    let mast=length(s.xz)-0.0052;
    let rig=max(mast,abs(s.y-0.152)-0.142);
    let lip=min(fxRod(s,vec3f(-0.14,0.077,0),vec3f(0,0.267,0)),fxRod(s,vec3f(0,0.267,0),vec3f(0.143,0.077,0)))-0.0016;
    let wing=abs(s.x)-0.074;
    let bound=max(0.011-abs(s.x),max(s.y+1.364*abs(s.x)-0.251,0.085-s.y));
    let billow=0.034*sin(24.0*abs(s.x))*sin(17.9*(s.y-0.08));
    let sail=max(bound,abs(abs(s.z)-abs(billow))-0.0023);
    let flag=max(max(-s.x-0.065,s.x),abs(s.y-0.279)-0.021+0.26*abs(s.x));
    let wind=max(flag,abs(s.z-0.011*sin(7.0*t+52.0*s.x))-0.0018);
    var hit=vec3f(hull,1.0,0);
    if min(sideRail,min(rig,lip))<hit.x {hit=vec3f(min(sideRail,min(rig,lip)),2,0);}
    let a=length(vec2f(wing+0.023,s.y-0.131));
    if sail<hit.x {hit=vec3f(sail,3,a);}
    if wind<hit.x {hit=vec3f(wind,4,0);}
    hit.x*=0.53;
    return hit;
}

fn insideSea(o: vec3f, d: vec3f, limit: f32, t: f32) -> vec3f {
    let sea=vec3f(0.022,0.31,0.59);
    let foam=vec3f(0.5,0.97,1.0);
    let gold=vec3f(1,0.63,0.16);
    let back=o+limit*d;
    let sunset=smoothstep(-0.01,0.245,back.y);
    var c=mix(vec3f(0.74,0.27,0.25),vec3f(0.083,0.042,0.28),sunset);
    var depth=limit;
    let cloud=fbm3(10.0*back+vec3f(0.59*t,0,0));
    c+=vec3f(0.34,0.17,0.28)*cloud;
    let moon=vec3f(-0.143,0.116,-0.16)-o;
    c+=gold*(0.86*fxGlow(fxRay(moon,d),0.046));
    let wet=o.y<swell(o.xz,t);
    var s=0.0;
    for(var i=0;i<133 && s<limit;i++){
        let p=o+d*s;
        let water=p.y-swell(p.xz,t);
        let ship=voyager(p,t);
        if ship.x<0.00042 {
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*voyager(p+e.xyy,t).x+e.yyx*voyager(p+e.yyx,t).x
                            +e.yxy*voyager(p+e.yxy,t).x+e.xxx*voyager(p+e.xxx,t).x);
            let key=0.49+0.55*abs(dot(n,normalize(vec3f(-0.45,0.39,0.79))));
            let wood=vec3f(0.51,0.18,0.048)*(0.65+0.41*noise3(p*vec3f(35,240,57)));
            c=wood*key;
            let local=vec2f(p.x,p.y-swell(vec2f(0),t));
            let plank=abs(fract(67.0*local.y-11.0*local.x*local.x)-0.5);
            c*=0.74+0.26*smoothstep(0.02,0.106,plank);
            let port=length(vec2f((fract(local.x*16.0+0.5)-0.5)/16.0,local.y-0.022));
            c+=gold*0.74*fxGlow(port-0.0068,0.0021)*(1.0-smoothstep(0.113,0.136,abs(local.x)));
            if ship.y>1.5 { c=gold*key; }
            if ship.y>2.5 {
                c=vec3f(0.99,0.89,0.65)*key;
                c=mix(c,vec3f(0.13,0.38,0.68),1.0-smoothstep(0.013,0.016,ship.z));
                c+=gold*0.63*fxGlow(ship.z-0.019,0.0015);
            }
            if ship.y>3.5 { c=vec3f(0.97,0.12,0.21); }
            depth=s;
            break;
        }
        if abs(water)<0.00047 {
            let q=p.xz;
            let n=normalize(vec3f(swell(q-vec2f(0.001,0),t)-swell(q+vec2f(0.001,0),t),0.002,
                                  swell(q-vec2f(0,0.001),t)-swell(q+vec2f(0,0.001),t)));
            let r=reflect(d,n);
            let wavelet=fbm3(vec3f(q*37.0,t));
            let glint=pow(max(0.0,dot(r,normalize(vec3f(-0.51,0.56,-0.74)))),14.0);
            c=sea*(0.55+0.73*wavelet)+foam*0.5*pow(max(0.0,1.0-abs(dot(n,d))),2.3);
            c+=gold*0.66*glint+foam*0.63*smoothstep(0.71,0.77,wavelet);
            let shade=exp(-dot(q*vec2f(5.4,13.2),q*vec2f(5.4,13.2)));
            c*=1.0-0.59*shade;
            depth=s;
            break;
        }
        s+=min(abs(water)*0.79,ship.x);
    }
    if wet {
        let q=o+d*depth;
        let net=abs(fbm3(q*23.0+vec3f(t*0.71,0,0))-0.54);
        c=mix(c,sea*(0.38+0.62*noise3(q*16.0))+foam*0.31*exp(-31.0*net),1.0-exp(-15.0*depth));
    }
    return c;
}

fn voyage(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let heading=fxRotate(-0.36+0.24*sin(time*1.47));
    let u=heading*ro.xz;
    let v=heading*rd.xz;
    let o=vec3f(u.x,ro.y-0.324-0.022*sin(1.27*time),u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let sphere=fxBall(o,d,0.284);
    var c=fxFloor(ro,rd,vec3f(0.06,0.17,0.29),0.32);
    if sphere.x<sphere.y {
        let enter=o+d*sphere.x;
        let n=normalize(enter);
        let ray=refract(d,n,0.891);
        let dist= -2.0*dot(ray,enter);
        let fres=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.4);
        let spec=reflect(d,n);
        let star=pow(max(0.0,dot(spec,normalize(vec3f(-0.56,0.83,0.27)))),84.0);
        c=insideSea(enter,ray,dist,time);
        c+=vec3f(0.52,0.89,1.0)*(fres+star+0.041*exp(-43.0*spec.x*spec.x));
    }
    for(var j=0;j<42;j++){
        let k=f32(j);
        let f=fract(0.31*time+k*0.618034);
        let q=fxPolar(k*2.23+f*1.85)*(0.32+0.065*hash21(vec2f(k,1)));
        let p=vec3f(q.x,0.571*(f-0.5),q.y)-o;
        if sphere.x<sphere.y && dot(p,d)>sphere.x {continue;}
        c+=vec3f(0.27,0.76,1.0)*fxStar(p,d,0.0027)*sin(3.14159*f);
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(voyage(ro, normalize(rd+offset), time) + voyage(ro, normalize(rd-offset), time));
}
