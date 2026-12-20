// Integrate pressure at three successive stages of a single supersonic dash.
fn wake(p:vec3f,t:f32)->vec4f {
    let h=0.273-p.x;
    let r=length(p.yz);
    let arc=atan2(p.z,p.y);
    let drift=4.8*p+vec3f(3.62*t,0.0,0.0);
    let flow=fbm3(drift*1.79+vec3f(0.06,5.2,2.3));
    let ridges=0.5+0.5*cos(9.0*arc-20.0*h+6.1*t+5.6*flow);
    let broad=1.0-smoothstep(0.17,0.31,r);
    let tail=smoothstep(-0.07,0.033,h)*(1.0-smoothstep(0.47,0.71,h));
    let loc=fract(h*3.81-1.48*t);
    let roll=0.11+0.071*loc;
    let sheet=r-(0.28*h+0.072)+(flow-0.5)*0.122;
    let compressed=fxGlow(sheet,0.018)*mix(0.11,1.8,ridges);
    let pressure=exp(-1829.0*(r-roll)*(r-roll))*sin(loc*3.14159);
    let density=(compressed+0.63*pressure)*broad*tail;
    let shaft=exp(-454.0*r*r)*tail;
    let energy=clamp(0.61*ridges + flow*0.61,0.0,1.0);
    let color=mix(vec3f(0.03,0.22,0.44),vec3f(0.25,0.76,0.92),energy);
    return vec4f(color*density+vec3f(0.32,0.71,0.88)*shaft,0.76*density+shaft*0.37);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let lean=fxRotate(-0.27-0.19*sin(2.4*time));
    let horizontal=fxRotate(0.53*cos(1.33*time));
    let relative=ro-fxCenter;
    let u=horizontal*relative.xz;
    let v=horizontal*rd.xz;
    let o=vec3f(lean*vec2f(u.x,relative.y),u.y);
    let d=vec3f(lean*vec2f(v.x,rd.y),v.y);
    var col=fxFloor(ro,rd,vec3f(0.027,0.16,0.13),0.34);
    let reach=boxRange(o,d,vec3f(-0.45,-0.33,-0.33),vec3f(0.37,0.33,0.33));
    let delta=(reach.y-reach.x)/84.0;
    var transparency=1.0;
    var radiance=vec3f(0);
    if reach.x<reach.y {
        for(var i=0;i<84;i++) {
            let p=o+d*(reach.x+delta*(f32(i)+0.5));
            let mist=wake(p,time);
            let optical=mist.w*delta*6.0;
            radiance+=transparency*mist.xyz*delta*6.0;
            transparency*=exp(-optical);
        }
        col=col*transparency+radiance;
    }
    let head=vec3f(0.287,0,0);
    col+=vec3f(0.64,1,0.95)*fxStar(head-o,d,0.014);
    for(var j=0;j<3;j++){
        let f=f32(j);
        let age=fract(time*1.23+0.3333*f);
        let center=vec3f(0.25-0.51*age,0,0);
        let normal=normalize(vec3f(1,0.07*cos(f+1.3*time),0.05*sin(f+0.75*time)));
        let t=fxPlane(o-center,d,normal,0.0);
        if t>0.0 {
            let p=o+d*t-center;
            let r=length(p);
            let edge=0.063+0.142*age-r;
            let tip=0.65+0.32*sin(atan2(p.y,p.z)*7.0+2.52*time);
            let tone=mix(vec3f(1.0,0.78,0.22),vec3f(0.06,0.94,0.79),age);
            col+=tone*tip*sin(3.14159*age)*(fxGlow(edge,0.0034)+0.42*fxGlow(edge-0.01,0.002));
        }
    }
    for(var j=0;j<74;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f,11));
        let age=fract(1.84*time+hash21(vec2f(7.7,f)));
        let phi=f*2.4+age*1.6+0.8*time;
        let r=0.238*seed*age+0.063;
        let a=vec3f(0.274-0.624*age,fxPolar(phi)*r);
        let axis=vec3f(-0.75,fxPolar(phi+1.571)*r*1.8+fxPolar(phi)*0.27*seed);
        let b=a+axis*(0.071+0.084*seed)*(1.0-age*0.47);
        let ray=fxTrail(o,d,a,b);
        let envelope=(1.0-ray.y)*sin(3.14159*age);
        col+=mix(vec3f(0.43,0.95,0.82),vec3f(0.96,0.87,0.41),seed*seed)*envelope*fxGlow(ray.x,0.0016)*0.84;
    }
    return col;
}
