fn splitDist(p: vec3f, gap: f32, r: f32) -> f32 {
    let red=length(p-vec3f(gap,0,0));
    let blue=length(p+vec3f(gap,0,0));
    let width=0.137;
    let edge=max(0.0,1.0-abs(red-blue)/width);
    return min(red,blue)-r-0.25*width*edge*edge;
}

fn reaction(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let phase=0.5+0.5*sin(1.93*t+2.61);
    let gap=0.042+0.183*phase;
    let radius=0.176-0.031*smoothstep(0.0,0.72,phase);
    let lift=0.321+0.031*cos(t*1.69);
    let tilt=fxRotate(0.41*cos(0.88*t)-0.20);
    let turn=fxRotate(0.38*sin(t*0.92));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-lift),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let cold=vec3f(0.048,0.67,1.0);
    let warm=vec3f(1.0,0.106,0.31);
    let c0=vec3f(0.56,0.27,0.84);
    var c=fxFloor(ro,rd,c0*0.18,0.41);
    let envelope=boxRange(o,d,vec3f(-0.421,-0.23,-0.23),vec3f(0.421,0.23,0.23));
    var depth=envelope.x;
    var front=6.0;
    for(var i=0;i<64 && depth<envelope.y;i++) {
        let p=o+d*depth;
        let h=splitDist(p,gap,radius);
        if h<0.00032 {
            front=depth;
            let e=vec2f(0.0007,-0.0007);
            let n=normalize(e.xyy*splitDist(p+e.xyy,gap,radius)+e.yyx*splitDist(p+e.yyx,gap,radius)
                            +e.yxy*splitDist(p+e.yxy,gap,radius)+e.xxx*splitDist(p+e.xxx,gap,radius));
            let reflection=reflect(d,n);
            let shell=pow(1.0-clamp(-dot(n,d),0.0,1.0),1.97);
            let light=pow(max(dot(reflection,normalize(vec3f(-0.71,0.62,0.49))),0.0),27.0);
            let line=exp(-210.0*pow(abs(reflection.y-0.47),2.0))*smoothstep(-0.12,0.26,reflection.z);
            let tint=mix(cold,warm,smoothstep(-0.03,0.03,p.x));
            let veins=fbm3(p*25.0+vec3f(1.56*t,0,0));
            let growth=fxGlow(veins-0.54,0.013);
            c=c*0.22+tint*(0.13+0.17*growth+0.76*shell);
            c+=vec3f(0.88,0.95,1.0)*(0.83*light+0.21*line+0.33*shell);
            let ds=(envelope.y-depth)/43.0;
            for(var j=0;j<43;j++) {
                let q=p+d*ds*(f32(j)+0.5);
                let sd=splitDist(q,gap,radius);
                if sd>0.0 {continue;}
                let angle=1.4*t+q.x*23.0;
                let swirl=fxRotate(angle)*q.yz;
                let dust=noise3(vec3f(q.x,swirl)*21.0);
                let fuel=mix(cold,warm,smoothstep(-0.07,0.07,q.x));
                let plane=exp(-123.0*abs(q.x+0.027*(dust-0.5)));
                c+=ds*(fuel*dust*1.73+vec3f(0.91,0.37,0.93)*plane*4.2);
            }
            break;
        }
        depth+=h*0.87;
    }
    for(var k=0;k<2;k++) {
        let signK=select(-1.0,1.0,k==1);
        let dye=select(cold,warm,k==1);
        let nucleus=vec3f(signK*(gap+0.008*sin(3.1*t)),0.02*cos(3.15*t+signK),0.012*sin(2.77*t));
        let delta=nucleus-o;
        let dist=fxRay(delta,d);
        let blend=smoothstep(0.048,0.11,fxRay(vec3f(2.0*gap,0.0,0.0),d));
        let strength=mix(0.56,0.94,blend);
        c+=dye*fxGlow(dist,0.054)*0.57*strength;
        c+=vec3f(0.78,0.79,0.85)*fxGlow(dist-0.041,0.0031)*strength;
        c+=vec3f(1.0,0.88,0.74)*fxStar(delta,d,0.0074)*strength;
        for(var j=0;j<38;j++){
            let f=f32(j);
            let salt=hash21(vec2f(13.1*f,signK));
            let u=f*2.39+t*signK*2.13;
            let h=2.0*(f+0.5)/38.0-1.0;
            let side=fxPolar(u)*sqrt(1.0-h*h);
            let r=vec3f(h,side)*(0.082+0.044*salt);
            let den=fxRay(delta+r,d);
            c+=dye*fxGlow(den-0.006*salt,0.0018)*0.66;
        }
    }
    let age=smoothstep(0.68,1.0,phase);
    for(var j=0;j<41;j++){
        let f=f32(j);
        let speed=hash21(vec2f(f*13.47,4.64));
        let dir=fxPolar(f*2.399+age*0.71)*(0.13+0.26*age)*speed;
        let q=vec3f(0.07*(speed-0.5),dir);
        let delta=q-o;
        if dot(delta,d)>front {continue;}
        c+=c0*fxStar(delta,d,0.0031)*sin(3.14159*age);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.232;
    return 0.5*(reaction(ro,normalize(rd+delta),time)+reaction(ro,normalize(rd-delta),time));
}
