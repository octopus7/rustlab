fn stormDensity(p:vec3f,t:f32)->f32 {
    let r=length(p.xy);
    let arc=fxRotate(-0.63*t + 7.9*r)*p.xy;
    let storm=vec3f(arc,p.z);
    let cell=fbm3(storm*16.0 + vec3f(0.0,0.0,t*0.71));
    let gale=fbm3(p*37.0 + vec3f(4,t*0.41,1));
    let cloud=fbm3(p*86.0+vec3f(-t*1.8,2.1*t,0));
    let angle=atan2(arc.y,arc.x);
    let vortex=0.48+0.47*sin(4.0*angle+1.7*cell+t*0.35);
    let vertical=abs(p.z+vortex*0.021);
    let front=smoothstep(0.061,0.152,r+0.021*cell);
    let outer=1.0-smoothstep(0.256,0.421,r-0.094*(vortex-0.5)-0.076*(cell-0.5));
    let h=0.084 - 0.143*abs(r-0.21)+0.024*vortex;
    let form=1.0-smoothstep(h-0.081,h+0.035,vertical);
    let air=front*outer*form*(cell+0.96*gale+0.41*vortex+0.76*cloud-0.61);
    return smoothstep(0.14,0.87,air);
}

fn iris(ro:vec3f,rd:vec3f,hit:vec2f,time:f32)->vec3f {
    let n=normalize(ro+rd*hit.x);
    let pupil=n.xy-vec2f(0.15*sin(time*1.08),0.13*cos(time*1.37))*sign(n.z);
    let r=length(pupil);
    let a=atan2(pupil.y,pupil.x);
    let q=fxPolar(a);
    let striae=fbm3(vec3f(q*17.0,r*2.4-time));
    let rays=mix(vec3f(1.0,0.19,0.018),vec3f(1.0,0.88,0.28),smoothstep(0.03,0.89,striae));
    let boundary=(0.43-0.13*sin(time*1.31));
    let aperture=length(pupil*vec2f(2.2,0.82))-boundary;
    var color=rays*(0.51+0.97*striae)*(1.0-smoothstep(0.62,0.97,r));
    color*=smoothstep(-0.019,0.022,aperture);
    color+=vec3f(1.0,0.58,0.21)*fxGlow(aperture,0.024)*0.86;
    let glint=pow(max(0,dot(reflect(rd,n),normalize(vec3f(-0.65,0.52,0.65)))),48.0);
    return color+vec3f(0.87,1,1)*glint;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let q=ro-fxCenter;
    let pitch=fxRotate(0.55+0.17*cos(0.8*time));
    let o=vec3f(q.x,pitch*q.yz);
    let d=vec3f(rd.x,pitch*rd.yz);
    let amb=vec3f(0.17,0.23,0.4);
    let copper=vec3f(1,0.31,0.018);
    var scene=fxFloor(ro,rd,amb*0.47,0.35);
    let reach=fxBall(o,d,0.515);
    if reach.y<=reach.x {return scene;}
    let eyeScale=vec3f(1,1,1.71);
    let eyeDirection=normalize(d*eyeScale);
    let lens=fxBall(o*eyeScale,eyeDirection,0.112);
    var last=reach.y;
    if lens.y>lens.x {
        scene=iris(o*eyeScale,eyeDirection,lens,time);
        last=lens.x/length(d*eyeScale);
    }
    let count=112.0;
    let stepSize=(last-reach.x)/count;
    var glow=vec3f(0);
    var trans=1.0;
    let sun=normalize(vec3f(-0.83,0.82,0.61));
    for(var i=0;i<112;i++){
        let p=o+d*(reach.x+(f32(i)+0.5)*stepSize);
        let r=length(p.xy);
        if abs(p.z)>0.171 || r>0.484 || r<0.066 {continue;}
        let air=stormDensity(p,time);
        if air<0.004 {continue;}
        let shadow=stormDensity(p+sun*0.036,time)+0.42*stormDensity(p+sun*0.081,time);
        let lum=exp(-2.62*shadow);
        let gold=exp(-19.2*abs(r-0.144));
        let rad=normalize(p.xy);
        let flash=noise3(vec3f(rad*3.17,time*4.49));
        let bolt=pow(max(0,flash),12.0);
        let light=vec3f(0.16,0.19,0.24)+vec3f(0.51,0.73,1.0)*lum
              +copper*gold*(0.53+0.17*sin(time*4.0))+vec3f(0.44,0.25,1)*bolt*0.61;
        let absorb=exp(-air*stepSize*34.0);
        glow+=trans*(1.0-absorb)*light;
        trans*=absorb;
        if trans<0.006 {break;}
    }
    var color=scene*trans+glow;
    let rim=fxRay(o*eyeScale,eyeDirection)-0.11;
    color+=copper*fxGlow(rim,0.009)*0.49*trans;
    for(var i=0;i<7;i++){
        let k=f32(i);
        let angle=time*0.66+k*fxTau/7;
        let pulse=0.22+0.96*pow(max(0.0,sin(time*5.46+k*11.2)),6.0);
        let plane=0.091*sin(2.7*k+time);
        var a=vec3f(fxPolar(angle)*0.116,plane);
        var line=1.0;
        for(var j=1;j<=19;j++){
            let f=f32(j);
            let r=f/19.0;
            let shape=noise3(vec3f(k,f*2.16,time*5.7))-0.5;
            let b=vec3f(fxPolar(angle-1.6*r+shape*0.221)*(0.116+0.213*r+shape*0.039),plane*(1-r*0.44));
            let ray=fxTrail(o,d,a,b);
            if ray.z<last {line=min(line,ray.x+0.0016*r);}
            a=b;
        }
        color+=vec3f(0.56,0.79,1.0)*fxGlow(line,0.0027)*pulse;
    }
    return color;
}
