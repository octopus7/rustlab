fn blendDroplet(a: f32,b: f32,r: f32) -> f32 {
    let h=max(0.0,r-abs(a-b))/r;
    return min(a,b)-0.25*r*h*h;
}

fn mercury(p: vec3f,t: f32) -> f32 {
    let radius=length(p.xz);
    let shore=0.248+0.028*sin(5.0*atan2(p.z,p.x)+t)*smoothstep(0.20,0.24,radius);
    let pool=length(vec2f(max(radius-shore,0.0),p.y-0.031))-0.026
             -0.0065*sin(radius*64.0+5.8*t)*exp(-4.0*radius);
    let lift=sin(2.1*t)*0.075;
    let core=p-vec3f(0.029*sin(3.6*t),0.422+lift,0.03*cos(2.7*t));
    let globe=length(core)-0.139+0.008*sin(core.x*37.0+t*3.0)*sin(core.z*41.0-t*1.32);
    var d=blendDroplet(pool,globe,0.074);
    // Slightly different periods keep reunions between droplets irregular.
    for(var i=0;i<8;i++){
        let seed=f32(i);
        let phase=fract(seed*0.618+t*(0.48+0.25*hash21(vec2f(seed,4.7))));
        let orbit=fxPolar(seed*2.43+phase*3.9);
        let spread=0.165*(1.0-smoothstep(0.18,0.90,phase));
        let center=vec3f(orbit.x*spread,phase*(0.443+lift),orbit.y*spread);
        let blob=length((p-center)*vec3f(1,0.82,1))-0.032-0.026*hash21(vec2f(seed,3.6));
        d=blendDroplet(d,blob,0.051);
    }
    let old=fxRotate(1.32*t)*p.xz;
    let sector=fxFold(old,5.0);
    let angle=sector.z*2.10-t*3.9;
    let h=0.32+0.206*sin(angle);
    let q=vec3f(sector.x-0.214, p.y-h,sector.y-0.046*cos(angle));
    let free=length(q)-0.027-0.009*cos(angle);
    return blendDroplet(d, free,0.052)*0.75;
}

fn silverLobe(ray: vec3f, position: vec3f, t: f32) -> vec3f {
    let sky=smoothstep(-0.04,0.62,ray.y);
    var c=mix(vec3f(0.115,0.104,0.18),vec3f(0.68,0.80,0.92),sky);
    c+=vec3f(0.14,0.55,0.99)*exp(-54.0*abs(ray.y+0.141))*1.17;
    c+=vec3f(0.52,0.45,0.88)*exp(-9.0*abs(ray.y+0.76));
    let v=fxRotate(0.22*sin(t*1.9))*ray.xz;
    let gold=exp(-27.0*(v.x+0.78)*(v.x+0.78))*max(0.0,v.y+0.16);
    let strip=exp(-125.0*(v.x-0.39)*(v.x-0.39))*abs(v.y);
    let shine=pow(max(0.0,dot(ray,normalize(vec3f(-0.69,0.59,0.32)))),15.0);
    c+=vec3f(0.91,0.42,0.10)*gold+vec3f(0.67,0.87,1.0)*strip+0.95*shine;
    if ray.y< -0.015 {
        let floorP=position.xz-position.y*ray.xz/ray.y;
        c+=vec3f(0.04,0.59,0.98)*fxGlow(length(floorP)-0.337,0.008);
    }
    let attenuation=0.78+0.22*smoothstep(0.0,0.15,position.y);
    return c*attenuation/(vec3f(1.0)+max(c-0.76,vec3f(0.0))*0.65);
}

fn mercuryRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    var c=fxFloor(ro,rd,vec3f(0.105,0.153,0.28),0.39);
    let box=boxRange(ro,rd,vec3f(-0.34,0,-0.34),vec3f(0.34,0.697,0.34));
    if rd.y<0 {
        let q=(ro-rd*ro.y/rd.y).xz;
        let angle=atan2(q.y,q.x);
        let r=length(q);
        c*=0.15+0.85*smoothstep(0.244,0.343,r);
        let ink=fxGlow(abs(r-0.337)-0.008,0.0015);
        let ticks=abs(sin(angle*48.0+time*6.0));
        c+=vec3f(0.11,0.73,1.0)*(0.47*ink+0.61*exp(-9.0*ticks)*fxGlow(r-0.356,0.0047));
    }
    var s=box.x;
    var limit=8.0;
    for(var i=0;i<104 && s<box.y;i++){
        let p=ro+rd*s;
        let h=mercury(p,time);
        if h<0.00042 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*mercury(p+e.xyy,time)+e.yyx*mercury(p+e.yyx,time)
                           +e.yxy*mercury(p+e.yxy,time)+e.xxx*mercury(p+e.xxx,time));
            let reflected=reflect(rd,n);
            let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),3.0);
            let ao=clamp(mercury(p+0.05*n,time)/0.036,0.0,1.0);
            c=silverLobe(reflected,p,time)*(0.47+0.53*ao);
            c+=vec3f(0.26,0.74,1.0)*(0.65*edge+0.27*exp(-39.0*p.y));
            limit=s;
            break;
        }
        s+=h*0.92;
    }
    for(var j=0;j<24;j++){
        let f=f32(j);
        let age=fract(0.506*time+f*0.618);
        let u=fxPolar(2.37*f+time*1.72)*(0.34-0.21*age);
        let point=vec3f(u.x,0.061+0.46*age,u.y);
        let delta=point-ro;
        if dot(delta,rd)<limit {
            c+=vec3f(0.22,0.63,1.0)*fxStar(delta,rd,0.0029)*sin(3.14159*age);
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(mercuryRay(ro,normalize(rd+shift),time)+mercuryRay(ro,normalize(rd-shift),time));
}
