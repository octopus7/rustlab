fn globule(i: i32,t: f32) -> vec4f {
    if i==0 {return vec4f(0,0.334+0.018*sin(t*1.46),0,0.151);}
    let f=f32(i);
    let seed=hash21(vec2f(12.137*f,1.318));
    let h=fract(hash21(vec2f(9.37*f,6.81))+(0.09+0.094*seed)*t);
    let a=fxPolar(2.399*f+t*0.67+h*0.52);
    let v=sin(h*3.14159);
    let r=(0.247+0.129*seed)*(0.88+0.07*cos(f+3.36*t));
    return vec4f(a.x*r,0.092+h*0.517,a.y*r,(0.016+0.054*seed)*v);
}

fn oil(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let honey=vec3f(1.0,0.54,0.044);
    let garnet=vec3f(0.76,0.113,0.028);
    let sun=vec3f(1.0,0.882,0.399);
    let glow=vec3f(1.0,0.82,0.67);
    let light=globule(0,t).xyz;
    var c=fxFloor(ro,rd,garnet*0.32,0.346);
    let depth=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let floorPoint=ro.xz+rd.xz*depth;
    var hit=vec4f(0.0);
    var cut=7.0;
    for(var i=0;i<19;i++){
        let shape=globule(i,t);
        if shape.w<0.0012 {continue;}
        let f=fxBall(ro-shape.xyz,rd,shape.w);
        if f.x<f.y && f.x<cut {cut=f.x;hit=shape;}
        if depth>0.0 {
            let r=length(floorPoint-0.86*shape.xz);
            let caustic=fxGlow(r-shape.w*0.82,0.0034)*0.22+fxGlow(r,shape.w*0.65)*0.23;
            c+=honey*caustic*smoothstep(0.004,0.048,shape.w);
        }
    }
    if cut<7.0 {
        let p=ro+rd*cut;
        let n=normalize(p-hit.xyz);
        let facing=clamp(-dot(n,rd),0.0,1.0);
        let bend=refract(rd,n,0.698);
        let lengthIn=-dot(bend,n)*2.0*hit.w;
        let back=p+bend*lengthIn;
        let n2=normalize(back-hit.xyz);
        let exitRay=refract(bend,-n2,1.432);
        let rim=pow(1.0-facing,2.0);
        let r=reflect(rd,n);
        let strip=exp(-29.0*abs(r.y-0.296));
        let spec=pow(max(dot(r,normalize(vec3f(-0.77,0.66,0.438))),0.0),54.0);
        let k=0.5+0.5*sin(19.4*facing+2.88*t+6.47*n.x);
        let absorption=exp(-vec3f(1.5,4.1,9.8)*lengthIn);
        let caustic=pow(max(0.0,dot(exitRay,normalize(vec3f(0.14,0.72,-0.51)))),8.0);
        let interference=mix(vec3f(0.44,0.18,0.72),vec3f(0.99,0.68,0.18),k);
        c=garnet*(0.29+0.33*(1.0-facing))+honey*(0.18+0.43*caustic)*absorption;
        c+=glow*(0.37*strip+0.93*spec)+interference*(0.76*rim+0.13*(1.0-facing));
        let curve=dot(n,normalize(vec3f(0.31,0.44,0.33)));
        c+=sun*fxGlow(curve+0.37,0.049)*0.47;
        if hit.w>0.145 {
            let q=(back-light)/hit.w;
            let a=atan2(q.z,q.x)+0.41*t;
            let wave=0.045*sin(a*9.0+1.71*t)+0.019*sin(a*17.0);
            let tide=q.y-wave;
            c+=honey*(0.211+0.053*sin(46.0*tide+1.71*t));
            c+=sun*fxGlow(tide-0.042,0.047)*0.57;
            c+=garnet*fxGlow(tide+0.081,0.145)*0.36;
            c+=sun*fxStar(light-ro,rd,0.019);
        } else {
            let path=light-back;
            let flare=fxRay(path,exitRay);
            c+=honey*fxGlow(flare,0.073)*smoothstep(-0.01,0.021,dot(path,exitRay));
        }
    }
    c+=honey*fxGlow(fxRay(light-ro,rd),0.161)*0.178;
    for(var j=0;j<49;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(8.71*f,6.91));
        let age=fract(f*0.619+t*0.328);
        let q=fxPolar(f*2.38+t*0.81)*(0.12+0.271*seed);
        let delta=vec3f(q.x,0.036+0.599*age,q.y)-ro;
        if dot(delta,rd)>cut {continue;}
        c+=sun*fxStar(delta,rd,0.00124+seed*0.00148)*sin(age*3.14159);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.22;
    return 0.5*(oil(ro,normalize(rd+delta),time)+oil(ro,normalize(rd-delta),time));
}
