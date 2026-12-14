const dawn=vec3f(1.0,0.67,0.19);
const evening=vec3f(0.41,0.19,0.95);
const dawnIce=vec3f(0.057,0.76,1.0);

fn stairPos(x:f32)->vec3f {
    let q=fxPolar(2.83-x*0.508);
    let radius=0.258-0.0058*x;
    return vec3f(q.x*radius,0.056+0.042*x,q.y*radius);
}

fn jump(x:f32)->vec3f {
    let i=floor(x);
    let f=fract(x);
    let a=stairPos(i);
    let b=stairPos(i+1.0);
    let p=mix(a,b,f);
    return p+vec3f(0,0.051+0.192*f*(1.0-f),0);
}

fn starlight(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract(time*0.241);
    let turn=fxRotate(0.42*sin(1.4*time)+0.43);
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let climb=clamp((phase-0.044)*26.9,0.0,10.0);
    let peak=smoothstep(0.419,0.487,phase);
    let fade=smoothstep(0.0,0.044,phase)*(1.0-smoothstep(0.788,0.99,phase));
    let hero=jump(climb)+vec3f(0,peak*(0.056+0.013*sin(time*4.71)),0);
    var col=fxFloor(ro,rd,evening*0.25+dawnIce*0.15,0.312);
    var last=8.0;
    let ground=fxPlane(o,d,vec3f(0,1,0),0.008);
    if ground>0 {
        let p=(o+ground*d).xz;
        let r=length(p);
        let seal=fxFold(fxRotate(0.39*time)*p,24.0);
        let spark=0.57*abs(seal.x-0.247)+abs(seal.y)-0.015;
        col+=dawnIce*fxGlow(r-0.28,0.0025)*0.6+evening*fxGlow(r-0.216,0.004)*0.48;
        col+=mix(evening,dawn,fade)*fxGlow(spark,0.002)*0.51;
        last=ground;
    }
    for(var i=0;i<11;i++){
        let k=f32(i);
        let ready=smoothstep(-1.3,0.11,climb*fade-k+2.3);
        let lit=smoothstep(-0.18,0.0,climb-k)*fade;
        let angle=2.83-k*0.508;
        let yaw=fxRotate(-angle);
        let pivot=stairPos(k);
        let q=o-pivot+vec3f(0,0.037*(1.0-ready),0);
        let xz=yaw*q.xz;
        let vv=yaw*d.xz;
        let eye=vec3f(xz.x,q.y,xz.y);
        let ray=vec3f(vv.x,d.y,vv.y);
        let size=vec3f(0.079,0.016,0.048-0.00075*k)*(0.53+0.47*ready);
        let span=boxRange(eye,ray,-size,size);
        if span.x>=span.y || span.x>last {continue;}
        let p=eye+ray*span.x;
        let edge=size-abs(p);
        let border=max(min(edge.x,edge.y),min(max(edge.x,edge.y),edge.z));
        let n=normalize(sign(p)*vec3f(1.0-smoothstep(vec3f(0),vec3f(0.004),edge)));
        let tint=mix(evening,dawnIce,0.54+0.42*sin(0.65*k));
        let tint2=mix(tint,dawn,0.92*lit);
        let glass=span.y-span.x;
        let caustic=noise3((p+ray*glass)*68.0+vec3f(0,time,0));
        col=fxBrass(n,ray,tint)*0.64+tint*(0.22+0.37*caustic)*exp(-10.0*glass);
        col+=tint2*fxGlow(border,0.0017)*(0.26+0.48*lit);
        if abs(n.y)>0.52 {
            let gem=abs(p.x)*0.63+abs(p.z);
            col+=tint2*fxGlow(gem-size.z*0.59,0.0019)*(0.38+0.64*lit);
            col+=dawn*exp(-0.94*abs(climb-k))*lit*0.34;
        } else {
            col+=dawnIce*lit*fxGlow(p.y,0.0015)*0.43;
        }
        col*=0.39+0.61*ready;
        last=span.x;
    }
    let ball=fxBall(o-hero,d,0.119);
    let glimmer=0.94+0.14*sin(6.1*time);
    let scale=(0.037+0.045*peak)*fade;
    if ball.x<ball.y && scale>0.002 {
        let spin=fxRotate(-0.58+0.66*sin(time*2.1));
        let tilt=fxRotate(0.31+0.19*cos(3.11*time));
        var t=ball.x;
        for(var j=0;j<44 && t<min(ball.y,last);j++){
            let p=o+d*t-hero;
            let q=spin*p.xz;
            let arms=fxFold(tilt*vec2f(q.x,p.y),5.0);
            let star=0.456*arms.x+abs(arms.y)-0.456*scale;
            let sdf=max(star,abs(q.y)+0.71*star-0.054*scale);
            if sdf<0.00041 {
                let side=select(0.38,1.03,arms.y>0.0);
                col=dawn*(side+0.23*glimmer)+vec3f(0.23,0.13,0.029);
                col+=vec3f(1.0,0.84,0.34)*fxGlow(arms.y,0.0017)*0.39;
                last=t;
                break;
            }
            t+=sdf*0.76;
        }
    }
    if dot(hero-o,d)<last+scale {
        col+=dawn*glimmer*fxGlow(fxRay(hero-o,d),max(0.001,scale*0.63))*0.63*fade;
    }
    for(var i=0;i<36;i++){
        let k=f32(i);
        let progress=k/36.0;
        let behind=climb-1.7*progress;
        if behind<0 {continue;}
        let trail=fxTrail(o,d,jump(behind),jump(max(0.0,behind-0.048)));
        if trail.z<last {col+=dawn*fxGlow(trail.x,0.0038)*(1.0-progress)*fade*(1.0-peak)*0.54;}
    }
    for(var j=0;j<69;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,0.66));
        let age=fract(time*0.56+seed);
        let dir=fxPolar(age*1.18+k*2.4);
        let xz=dir*(0.11+0.237*seed);
        let delta=vec3f(xz.x,0.048+0.602*age,xz.y)-o;
        if dot(delta,d)<last {
            col+=mix(dawnIce,dawn,seed)*fade*fxStar(delta,d,0.0018+0.003*seed)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(starlight(ro,normalize(rd+footprint),time) + starlight(ro,normalize(rd-footprint),time));
}
