fn melt(a: f32,b: f32,w: f32) -> f32 {
    let k=max(0.0,1.0-abs(a-b)/w);
    return min(a,b)-0.25*w*k*k;
}

fn crown(p: vec3f,t: f32,age: f32) -> f32 {
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let lift=smoothstep(0.0,0.26,age)*(1.0-smoothstep(0.28,0.68,age));
    let radius=0.282+0.057*lift+0.024*sin(4.0*a-1.8*t)+0.015*sin(9.0*a+0.92*t);
    let wave=sin(56.0*r-23.0*t);
    let pool=length(vec2f(max(0.0,r-radius),p.y-0.027-0.0062*wave))-0.024;
    let rim=0.117+0.092*age+0.245*p.y+0.016*cos(5.0*a-0.7*t);
    let peak=pow(0.5+0.5*cos(11.0*a+0.41*t),2.6);
    let h=0.025+lift*(0.221+0.082*peak+0.047*cos(4.0*a+t)+0.026*sin(6.0*a-1.16*t));
    let gap=(r-rim)*0.956;
    let edge=length(vec2f(gap,p.y-h))-0.020-0.008*peak;
    let splash=max(max(abs(gap)-0.010,0.016-p.y),0.47*(p.y-h));
    let lip=melt(splash,edge,0.012);
    let rise=smoothstep(0.112,0.34,age)*(1.0-smoothstep(0.42,0.693,age));
    let upright=fxRod(p,vec3f(0,0.02,0),vec3f(0,0.048+rise*0.412,0))-0.027-0.041*exp(-p.y*9.0);
    let bead=length(p-vec3f(0,0.051+rise*0.427,0))-0.061;
    let drop=fract(age+0.31);
    let ball=length(p-vec3f(0,0.676-0.644*pow(min(1.0,drop/0.31),2.0),0))-0.105*(1.0-smoothstep(0.31,0.43,drop))*smoothstep(0.0,0.08,drop);
    return melt(melt(pool,lip,0.042),melt(ball,melt(upright,bead,0.033),0.025),0.047);
}

fn spill(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let age=fract(t*0.617+0.043);
    let green=vec3f(0.093,0.72,0.034);
    let yellow=vec3f(0.84,1.0,0.127);
    let lime=vec3f(0.43,0.94,0.093);
    var c=fxFloor(ro,rd,green*0.17,0.381);
    let range=boxRange(ro,rd,vec3f(-0.42,-0.021,-0.42),vec3f(0.42,0.774,0.42));
    var depth=range.x;
    var cut=7.0;
    for(var i=0;i<176 && depth<range.y;i++) {
        let p=ro+rd*depth;
        let sd=crown(p,t,age);
        if sd<0.00044 {
            cut=depth;
            let e=vec2f(0.00083,-0.00083);
            let n=normalize(e.xyy*crown(p+e.xyy,t,age)+e.yyx*crown(p+e.yyx,t,age)
                            +e.yxy*crown(p+e.yxy,t,age)+e.xxx*crown(p+e.xxx,t,age));
            let r=reflect(rd,n);
            let fill=noise3(p*21.0-vec3f(0,4.03*t,0));
            let edge=pow(1.0-clamp(-dot(rd,n),0.0,1.0),1.36);
            let highlight=pow(max(dot(r,normalize(vec3f(-0.54,0.73,0.55))),0.0),23.0);
            let tint=mix(green,yellow,smoothstep(0.14,0.59,p.y+fill*0.15));
            c=fxBrass(n,rd,tint)*0.51+tint*(0.17+fill*0.21+0.42*edge);
            c+=vec3f(0.89,1.0,0.83)*(highlight+0.35*edge);
            c+=yellow*(0.106+0.045*sin(length(p.xz)*42.0-t*15.7));
            break;
        }
        depth+=sd*0.388;
    }
    for(var i=0;i<95;i++){
        let f=f32(i);
        let seed=hash21(vec2f(7.891*f,2.34));
        let a=fract(age+seed*0.113);
        let u=min(a*1.32,1.0);
        if u>=0.999 || u<0.005 {continue;}
        let dir=fxPolar(f*2.3999+0.11*u);
        let rad=0.138+u*(0.144+0.197*seed);
        let p=vec3f(dir.x*rad,0.037+(0.152+0.456*seed)*4.0*u*(1.0-u),dir.y*rad);
        let delta=p-ro;
        let radius=(0.003+0.011*seed)*sin(3.14159*u);
        let h=fxBall(-delta,rd,radius);
        if h.y>h.x && h.x<cut {
            let n=normalize(h.x*rd-delta);
            let edge=1.0-clamp(-dot(rd,n),0.0,1.0);
            c=fxBrass(n,rd,lime)*0.62+lime*(0.312+edge);
            cut=h.x;
        }
        if dot(delta,rd)<cut+radius*1.2 {
            c+=lime*fxGlow(fxRay(delta,rd),0.0076)*sin(3.14159*u)*0.34;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(spill(ro,normalize(rd+delta),time)+spill(ro,normalize(rd-delta),time));
}
