fn drift(h:f32,t:f32)->vec2f{
    return vec2f(0.064*sin(8.8*h-2.4*t)+0.026*sin(13.7*h+2.83*t),
                 0.053*cos(9.7*h-2.73*t));
}

fn radius(h:f32,t:f32)->f32{
    return 0.057+0.376*h*h+0.012*cos(11.2*h-3.13*t)+0.061*exp(-h*22.0);
}

fn fire(p:vec3f,t:f32)->vec4f{
    let h=p.y;
    let q=p.xz-drift(h,t);
    let r=length(q);
    let w=radius(h,t);
    if r>w+0.132 {return vec4f(0);}
    let v=fxRotate(-t*3.67+h*10.23)*q;
    let twist=sqrt(h+0.013);
    let space=vec3f(v.x,h-0.38*t,v.y);
    let fan=space*vec3f(13.2,5.3,13.2);
    let wisp=noise3(fan)-0.5;
    let curl=fbm3(fan*1.85+vec3f(2.3*wisp,1.3*wisp,0.37))-0.5;
    let trail=fbm3(3.27*fan+vec3f(2.13*curl)+p*17.0)-0.5;
    let spin=atan2(v.y,v.x)+wisp*0.43;
    let ridge=sin(spin*3.0+twist*4.31);
    let f=r-w-0.037*ridge-0.111*curl-0.081*wisp-0.096*trail;
    let height=smoothstep(-0.067,0.056,0.66-h+0.117*wisp+0.052*ridge);
    let edge=1.0-smoothstep(0.65,0.762,h);
    let hot=(0.041-abs(f+0.013))*14.0+curl*0.56;
    let bright=smoothstep(-0.31,0.61,hot);
    let blue=smoothstep(0.31,0.66,h+curl*0.31+wisp*0.19);
    let haze=smoothstep(-0.081,0.033,wisp+trail)*exp(-44.0*abs(f-0.014));
    let sheath=mix(vec3f(1.35,0.072,0.009),vec3f(1.38,1.13,0.23),bright*bright);
    let gas=mix(vec3f(0.323,0.026,0.761),vec3f(0.979,0.341,1.26),bright*bright);
    let tint=mix(sheath,gas,blue);
    let soot=vec3f(0.35,0.19,0.247);
    let density=11.5*bright*bright*height*edge;
    let ash=7.0*haze*edge;
    return vec4f(tint*density+soot*ash,density+ash);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let red=vec3f(1.0,0.133,0.012);
    let honey=vec3f(1.0,0.683,0.072);
    var col=fxFloor(ro,rd,red*0.38,0.286);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0);
    if floorT>0.0 {
        let q=(ro+rd*floorT).xz-drift(0,time);
        let r=length(q);
        if r<0.47 {
            let v=fxRotate(-time*2.9-r*9.8)*q;
            let grit=fbm3(vec3f(v*24.0,0.3*time));
            let ray=sin(4.0*atan2(v.y,v.x)+2.14*grit);
            let gather=fxGlow(ray,0.076)*grit*1.4;
            let mask=1.0-smoothstep(0.179,0.419,r);
            col+=mask*(gather*honey+grit*red)*0.74;
        }
    }
    let span=boxRange(ro,rd,vec3f(-0.484,0,-0.484),vec3f(0.484,0.765,0.484));
    let length0=span.y-span.x;
    var depth=9.0;
    if length0>0.0 {
        let count=ceil(length0/0.0051);
        let stepSize=length0/count;
        let offset=0.36+0.28*hash21(floor(rd.xy*frame.size*3.0));
        var trans=1.0;
        var light=vec3f(0);
        for(var i=0;i<i32(count);i++){
            let t=span.x+(f32(i)+offset)*stepSize;
            let p=ro+t*rd;
            let flame=fire(p,time);
            let opacity=1.0-exp(-flame.w*stepSize);
            light+=trans*flame.xyz*opacity/max(flame.w,0.0001);
            trans*=1.0-opacity;
            if trans<0.6 {depth=min(depth,t);}
            if trans<0.008 {break;}
        }
        col=col*trans+light;
    }
    for(var k=0;k<149;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,8.47));
        let age=fract(time*(0.48+0.35*seed)+f*0.61803);
        let y=0.724*age;
        let a=f*2.399+time*5.3+age*1.17;
        let w=radius(y,time)+0.118*seed+0.13*exp(-age*18.0);
        let center=drift(y,time);
        let q=fxPolar(a)*w+center;
        let s=fxPolar(a-0.206)*w+center;
        let trail=fxTrail(ro,rd,vec3f(q.x,y,q.y),vec3f(s.x,y-0.011,s.y));
        if trail.x<0.036 {
            let glow=fxGlow(trail.x,0.0016+0.0017*seed);
            let tint=mix(honey,vec3f(1.0,0.259,0.51),age*age);
            col+=tint*glow*(1.0-trail.y*0.85)*sin(3.14*age)*0.94*mix(0.21,1.0,smoothstep(-0.058,0.06,depth-trail.z));
        }
    }
    return col;
}
