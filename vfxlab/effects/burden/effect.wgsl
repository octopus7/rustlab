// The round handle and iron collar are attached to the same truncated
// pyramid. The lower plane stays at the origin in the weight's own space.
fn weight(p: vec3f) -> vec2f {
    let q=vec3f(p.x,p.y-0.119,p.z);
    let width=0.169-0.40*q.y;
    let body=fxBox(q,vec3f(width,0.094,width*0.76))-0.016;
    let bands=fxBox(vec3f(q.x,abs(q.y)-0.079,q.z),vec3f(width+0.017,0.003,width*0.76+0.017))-0.004;
    let foot=fxBox(p-vec3f(0,0.020,0),vec3f(0.222,0.015,0.172))-0.005;
    let collar=min(max(length(p.xz)-0.073,abs(p.y-0.232)-0.015)-0.006,
        length(vec2f(length(p.xy-vec2f(0,0.326))-0.079,abs(p.z)-0.016))-0.004);
    let loopD=length(vec2f(length(p.xy-vec2f(0,0.326))-0.078,p.z))-0.017;
    let boltDelta=vec3f(abs(p.x)-width+0.022,abs(q.y)-0.080,abs(q.z)-width*0.76-0.019);
    let bolt=length(boltDelta)-0.009;
    let metal=min(min(bands,collar),bolt);
    let iron=min(min(body,foot),loopD);
    return select(vec2f(iron,1),vec2f(metal,2),metal<iron);
}

fn impact(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time/2.82)*2.82;
    let height=max(age-1.78,0.0);
    let fall=clamp((age-1.33)/0.45,0.0,1.0);
    let raise=smoothstep(0.16,1.04,age)*(1.0-fall*fall);
    let lift=raise*0.238 + 0.055*abs(sin(height*26.0))*exp(-12.0*height);
    let press=exp(-4.0*height)*step(1.78,age);
    let yaw=fxRotate(0.34+0.26*sin(time*1.93));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-lift,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let purple=vec3f(0.61,0.12,1.0);
    let rose=vec3f(1.0,0.3,0.84);
    let gold=vec3f(0.91,0.64,0.39);
    var color=fxFloor(ro,rd,purple*(0.11+0.24*press),0.38);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0);
    if floorT>0.0 {
        let tile=(ro+rd*floorT).xz;
        let r=length(tile);
        let a0=atan2(tile.y,tile.x);
        let tremor=0.031*noise3(vec3f(tile*36,7));
        let splits=abs(sin(12.0*a0+3.0*tremor+8.0*r+noise3(vec3f(tile*24.0,19))));
        let veins=exp(-24.0*splits)*(1.0-smoothstep(0.22,0.42,r));
        let ring=fxGlow(r-0.328,0.0026)+0.5*fxGlow(r-0.300,0.0021);
        let ink=fxGlow(r-(0.16+0.291*(1.0-exp(-6.3*height))),0.0065);
        color+=purple*(ring*0.52+veins*(0.16+press));
        color+=rose*ink*1.74*press;
        color*=0.42+0.58*smoothstep(0.17,0.31,r);
    }
    let clip=boxRange(o,d,vec3f(-0.24,-0.01,-0.19),vec3f(0.24,0.431,0.19));
    var t=clip.x;
    var limit=10.0;
    for(var i=0;i<72 && t<clip.y;i++){
        let p=o+d*t;
        let h=weight(p);
        if h.x<0.00045 {
            limit=t;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*weight(p+e.xyy).x+e.yyx*weight(p+e.yyx).x
                +e.yxy*weight(p+e.yxy).x+e.xxx*weight(p+e.xxx).x);
            let grain=noise3(p*198.0);
            let metal=select(vec3f(0.19,0.21,0.31),gold,h.y>1.5);
            color=fxBrass(n,d,metal)*(0.72+0.35*grain);
            let u=select(p.z,p.x,abs(n.z)>0.45);
            let chevron=abs(p.y-0.113-0.50*abs(u));
            let arrow=max(min(abs(chevron-0.034),chevron),abs(u)-0.074);
            if p.y>0.052 && p.y<0.190 && h.y<1.5 {
                color+=mix(purple,rose,press)*fxGlow(arrow,0.0067)*(0.81+0.41*raise);
            }
            color+=purple*press*exp(-12.0*p.y);
            break;
        }
        t+=h.x*0.78;
    }
    // Gravity streams accelerate downwards during the lift. Debris travels
    // outward on individual parabolic arcs, starting only after contact.
    for(var i=0;i<88;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,8.7));
        let angle=k*2.399;
        let dir=fxPolar(angle);
        var u=fract(k*0.618034+time*(0.76+0.63*seed));
        var pos=dir*(0.234+0.14*seed);
        var top=0.69*(1.0-0.42*u-0.58*u*u);
        var offset=vec3f(0.0,min(0.13,u*0.12),0.0);
        var shade=purple;
        var energy=(0.26+0.77*raise)*sin(u*3.14159);
        if i>35 {energy*=smoothstep(0.03,0.22,age)*(1.0-smoothstep(1.57,1.78,age));}
        if i>35 && height>0.0 {
            let speed=0.41+1.31*seed;
            top=height*(speed-2.34*height);
            if top<0.0 {continue;}
            let radial=dir*(0.21+0.22*hash21(dir));
            pos=0.19*dir+height*radial;
            offset=-vec3f(radial.x,speed-4.68*height,radial.y)*0.047;
            energy=1.53*pow(max(0.0,1.0-height),2.0)*smoothstep(0.0,0.036,top);
            shade=mix(rose,gold,seed);
        }
        let head=vec3f(pos.x,top,pos.y);
        let streak=fxTrail(ro,rd,head,head+offset);
        if streak.z<limit && streak.x<0.036 {
            color+=shade*energy*fxGlow(streak.x,0.0025)*(1.0-streak.y);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (impact(ro, normalize(rd + diagonal), time)
                + impact(ro, normalize(rd - diagonal), time));
}
