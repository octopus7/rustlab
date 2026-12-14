fn rays(p: vec3f,t: f32,rise: f32) -> vec2f {
    let seed=length(p*vec3f(0.96,1.0,1.12))-0.129-0.011*rise;
    let r=length(p.xy);
    let v=fxFold(fxRotate(0.34*t)*p.xy,16.0);
    let spin=sin(t*1.73+v.z*2.37);
    let h=0.092+0.046*rise+0.033*spin;
    let x=v.x-0.159;
    let y=v.y-0.014*sin(33.0*x+t*1.93);
    let u=clamp(x/h,0.0,1.0);
    let z=p.z-0.029*sin(u*3.14159+v.z*3.14159+0.68*t);
    let petal=abs(2.0*u-1.0)*0.021+abs(y)+abs(z)*1.39-0.023;
    let beam=max(petal,abs(x-0.5*h)-0.5*h);
    let rim=length(vec2f(r-0.156,p.z))-0.007;
    let bead=length(vec3f(v.x-0.181,v.y,p.z))-0.011;
    let crown=min(min(beam,rim),bead);
    return select(vec2f(seed,0),vec2f(crown,1),crown<seed);
}

fn goldenSun(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let rise=0.5+0.5*sin(1.76*t-1.86);
    let turn=fxRotate(0.42*cos(t*1.34));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let tilt=fxRotate(0.22);
    let o=vec3f(a.x,tilt*vec2f(ro.y-0.319,a.y));
    let d=vec3f(b.x,tilt*vec2f(rd.y,b.y));
    let amber=vec3f(1.0,0.38,0.038);
    let brass=vec3f(0.98,0.58,0.063);
    let pearl=vec3f(0.51,0.61,0.816);
    let white=vec3f(1.0,0.97,0.574);
    let gold=mix(pearl,brass,rise);
    var c=fxFloor(ro,rd,gold*0.187,0.395);
    let clip=boxRange(o,d,vec3f(-0.37,-0.37,-0.152),vec3f(0.37,0.37,0.152));
    var depth=clip.x;
    var cut=7.0;
    for(var i=0;i<146 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=rays(p,t,rise);
        if h.x<0.00041 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*rays(p+e.xyy,t,rise).x+e.yyx*rays(p+e.yyx,t,rise).x
                            +e.yxy*rays(p+e.yxy,t,rise).x+e.xxx*rays(p+e.xxx,t,rise).x);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.17);
            if h.y<0.5 {
                let k=fbm3(p*28.0+vec3f(1.1*t,0.75*t,0));
                let plasma=fxGlow(k-0.56,0.018);
                let shade=mix(pearl,amber,rise);
                c=fxBrass(n,d,shade)*0.5+shade*(0.31+0.37*k);
                c+=white*(0.22*plasma+0.51*edge)*rise;
            } else {
                c=fxBrass(n,d,gold)+gold*0.19+white*edge*0.171;
            }
            break;
        }
        depth+=h.x*0.326;
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==1);
        let n=normalize(vec3f(side*0.64,0.31,0.84));
        let h=fxPlane(o,d,n,0.0);
        if h<0.0 || h>cut {continue;}
        let q=o+d*h;
        let r=length(q);
        let k=atan2(q.y,q.x);
        let ring=fxGlow(r-0.297,0.00167)+fxGlow(r-0.316,0.00122);
        c+=gold*ring*(0.37+0.26*sin(12.0*k+t*side*3.71));
    }
    let dist=fxRay(-o,d);
    c+=gold*fxGlow(dist,0.144)*0.27;
    c+=white*fxStar(-o,d,0.012)*rise;
    for(var j=0;j<62;j++){
        let f=f32(j);
        let a0=fract(0.61*t+f*0.613);
        let seed=hash21(vec2f(f*13.61,0.57));
        let q=vec3f(fxPolar(f*4.691+0.35*a0)*(0.161+a0*0.271),0.24*(seed-0.5));
        if dot(q-o,d)>cut {continue;}
        c+=gold*fxStar(q-o,d,0.00145+0.00146*seed)*sin(3.14159*a0);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.228;
    return 0.5*(goldenSun(ro,normalize(rd+delta),time)+goldenSun(ro,normalize(rd-delta),time));
}
