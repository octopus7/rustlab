fn shelf(x:f32) -> f32 {
    return 0.105-1.13*x*x;
}

fn intensity(x:f32,time:f32) -> f32 {
    let phase=fract(0.43*time-0.68*x+0.42);
    let ignite=smoothstep(0.0,0.19,phase);
    return (0.18+0.82*ignite*(1.0-smoothstep(0.54,1.0,phase)))
        *(1.0-smoothstep(0.301,0.409,abs(x)));
}

fn fireField(p:vec3f,time:f32) -> vec4f {
    let x=p.x-0.084*p.y*p.y+0.063*p.y*sin(13.0*p.y-time*4.0-7.0*p.x);
    let fill=intensity(x,time);
    let ridge=abs(sin(32.0*x+1.13*sin(p.y*12.0-time*6.0)));
    let y=p.y;
    let w=p.z-shelf(x)-0.068*y*sin(11.0*y+time*3.0+x*22.0);
    let flow=vec3f(x-0.056*y*y,y-time*0.71,w)*vec3f(14.0,7.1,19.0);
    let noise=vec2f(noise3(flow),noise3(flow.zxy+vec3f(0.7,9.3,8.4)))-0.5;
    let curl=fbm3(2.1*flow+vec3f(noise.x,noise.y,0.7))-0.5;
    let radial=abs(w+0.072*noise.y+0.04*curl);
    let wisps=noise3(flow*4.6+vec3f(2.3*curl,1.42*noise.y,1.7))-0.5;
    let height=0.68*fill-0.88*y+0.62*noise.x+0.57*curl-0.25*ridge+0.13*wisps;
    let front=height-5.07*radial;
    let hot=smoothstep(-0.005,0.30,front);
    let layer=(1.0-smoothstep(0.483,0.711,y))*smoothstep(0.0,0.26,fill)*(1.0-smoothstep(0.36,0.445,abs(p.x)));
    let gas=smoothstep(-0.066,0.073,front)*layer;
    let soot=smoothstep(0.034,0.135,noise.x+curl)*(1.0-gas)*smoothstep(0.11,0.42,y)
        *(1.0-smoothstep(0.063,0.162,radial))*layer;
    let tint=mix(vec3f(1.50,0.126,0.007),vec3f(1.31,1.42,0.56),hot);
    let density=18.0*gas;
    return vec4f(density*tint+vec3f(0.34,0.23,0.22)*soot*5.0,density+5.0*soot);
}

fn effect(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let warm=vec3f(1.0,0.18,0.009);
    let ember=vec3f(1.0,0.72,0.111);
    var col=fxFloor(ro,rd,vec3f(0.2,0.041,0.017),0.41);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0);
    if plane>0.0 {
        let q=(ro+rd*plane).xz;
        let r=abs(q.y-shelf(q.x));
        let noise=fbm3(vec3f(q*28.0,14.7));
        let cracks=abs(noise-0.476);
        let intensity0=intensity(q.x,time);
        col+=warm*intensity0*exp(-r*12.0)*(0.18+noise);
        col+=ember*intensity0*fxGlow(cracks,0.032)*exp(-r*13.0)*0.64;
    }
    let power=boxRange(ro,rd,vec3f(-0.461,0,-0.321),vec3f(0.477,0.72,0.367));
    let length0=power.y-power.x;
    if length0>0.0 {
        let count=min(143.0,ceil(length0/0.0057));
        let ds=length0/count;
        let offset=0.346+0.31*hash21(floor(rd.xy*frame.size*2.18));
        var light=vec3f(0);
        var trans=1.0;
        for(var j=0;j<i32(count);j++){
            let p=ro+rd*(power.x+(f32(j)+offset)*ds);
            if abs(p.z-shelf(p.x))>0.28 {continue;}
            let v=fireField(p,time);
            let alpha=1.0-exp(-v.w*ds);
            light+=trans*v.xyz*alpha/max(v.w,0.00001);
            trans*=1.0-alpha;
            if trans<0.004 {break;}
        }
        col=col*trans+light;
    }
    for(var i=0;i<100;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,3.95));
        let x=0.70*(seed-0.5);
        let age=fract((0.88+0.52*seed)*time+f*0.61803);
        let center=vec3f(x+0.063*age*sin(f+age*9.0),
            0.061+age*(0.37+0.32*hash21(vec2f(f,1.3))),shelf(x)+0.12*sin(f*2.23)-0.091*age);
        let tangent=vec3f(0.066*age*cos(f+age*9.0),0.17,-0.037)*0.12;
        let arc=fxTrail(ro,rd,center,center-tangent);
        if arc.x<0.032 {
            let spark=fxGlow(arc.x,0.0029)*(1.0-arc.y*0.86);
            col+=ember*0.96*intensity(x,time)*spark*sin(3.14159*age);
        }
    }
    return col;
}
