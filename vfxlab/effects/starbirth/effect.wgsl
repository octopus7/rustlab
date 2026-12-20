fn cloudFrame(p:vec3f,time:f32)->vec3f {
    let tilt=fxRotate(0.36+0.23*sin(time*0.46))*p.xy;
    let yaw=fxRotate(time*0.25)*vec2f(tilt.x,p.z);
    return vec3f(yaw.x,tilt.y,yaw.y);
}

// A bipolar cloud carved by pressure fronts. The optical depth is
// accumulated front-to-back so a cold knot can occult hot gas behind it.
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=cloudFrame(ro-fxCenter,time);
    let d=cloudFrame(rd,time);
    let bounds=fxBall(o,d,0.439);
    let aqua=vec3f(0.124,0.805,1.0);
    let amber=vec3f(1.0,0.42,0.12);
    let orchid=vec3f(0.56,0.12,0.92);
    let pink=vec3f(0.95,0.091,0.34);
    let star=fxRay(o,d);
    let birth=0.5+0.5*sin(time*1.9);
    var c=studio(rd);
    if bounds.x>bounds.y {return c;}
    let range=bounds.y-bounds.x;
    let step=range/100.0;
    var absorb=1.0;
    var coreAttenuation=1.0;
    let center=-dot(o,d);
    var gas=vec3f(0);
    for(var i=0;i<100;i++){
        let t=bounds.x+(f32(i)+0.5)*step;
        let p=o+d*t;
        let r=length(p);
        let h=abs(p.y);
        let a=fxRotate(4.0*p.y-0.31*time)*p.xz;
        let rho=length(a*vec2f(1.0,1.42));
        let shape=0.042+0.158*sin(min(2.95,9.6*h))+0.009*birth;
        let q=vec3f(a.x,h-0.039*time,a.y);
        let lump=fbm3(q*12.0+vec3f(0,0.0,11.4*sign(p.y)));
        let dust=fbm3((p*33.0+vec3f(2.1*lump,0.33*time,lump))*vec3f(1.13,0.72,1.27));
        let mass=(lump-0.5)*0.18+(dust-0.5)*0.064;
        let wall=rho-shape+mass;
        let cloud=1.0-smoothstep(0.277,0.396,r);
        let shell=exp(-46.0*abs(wall))*cloud;
        let veil=exp(-17.0*abs(wall))*cloud;
        let emission=mix(aqua,mix(orchid,pink,lump),smoothstep(0.07,0.258,h+mass));
        let front=0.5+0.5*cos(42.0*h-2.6*time-mass*62.0);
        let highlight=pow(dust,2.3)+front*0.31;
        let density=(1.0-smoothstep(0.255,0.397,r))*smoothstep(0.12,0.85,lump);
        let dark=0.29*veil+smoothstep(0.51,0.79,dust)*density;
        let belt=exp(-92.0*abs(p.y+mass*0.22)-19.0*abs(rho-0.135));
        let hot=mix(emission,amber,smoothstep(0.61,0.83,dust));
        gas+=absorb*step*(hot*(shell*highlight*23.0+veil*2.5)*density*2.4+amber*belt*32.0);
        absorb*=exp(-step*(dark*14.0+0.79*shell+belt*12.0));
        if t<center {coreAttenuation=absorb;}
    }
    c+=gas;
    c+=coreAttenuation*(vec3f(1,0.81,0.52)*fxStar(o,d,0.017)+aqua*fxGlow(star,0.059)*(0.84+0.72*birth));
    for(var j=0;j<180;j++) {
        let id=f32(j);
        let x=hash21(vec2f(id,1.2));
        let y=hash21(vec2f(id,3.7));
        let theta=2.3999*id;
        let ring=fxPolar(theta)*(0.12+0.24*x);
        let p=vec3f(ring.x,0.58*(y-0.5),ring.y);
        let z=length(p);
        let flicker=0.73+0.26*sin(time*3.0+id);
        let w=0.0011+0.0021*pow(y,5.0);
        let visibility=mix(absorb,1.0,smoothstep(-0.09,0.09,center-dot(p-o,d)));
        c+=mix(amber,aqua,x)*fxStar(p-o,d,w)*flicker*visibility*(1-smoothstep(0.36,0.434,z));
    }
    return mix(c,studio(rd),smoothstep(0.376,0.438,star));
}
