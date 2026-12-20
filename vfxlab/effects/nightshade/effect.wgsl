fn berries(p: vec3f,t: f32) -> vec2f {
    let bend=0.027*cos(2.14*t);
    let stalk=fxRod(p,vec3f(0,0.191,0),vec3f(bend,0.531,0))-0.012;
    let stem=min(stalk,fxRod(p,vec3f(bend,0.531,0),vec3f(bend,0.534,0.076))-0.012);
    let cluster=fxFold(fxRotate(0.67*t)*p.xz,4.0);
    let h=0.289+0.025*sin(cluster.z*1.57+t*2.46);
    let berry=length(vec3f(cluster.x-0.121,p.y-h,cluster.y))-0.091;
    let twig=fxRod(vec3f(cluster.x,p.y,cluster.y),vec3f(0,0.462,0),vec3f(0.124,h+0.064,0))-0.006;
    let low=length(p-vec3f(0,0.157,0))-0.078;
    let fruit=min(berry,low);
    let q=vec3f(abs(p.x),p.y,p.z);
    let leaf=fxRotate(-0.55)*(q.xy-vec2f(0.131,0.473));
    let shape=length(vec3f(leaf.x*0.43,leaf.y,1.46*q.z))-0.063;
    let foliage=min(shape,min(stem,twig));
    let blossom=p-vec3f(bend,0.534,0.074);
    let v=fxFold(fxRotate(0.86*t)*blossom.xy,5.0);
    let open=0.5+0.5*cos(2.77*t);
    let petal=length(vec3f((v.x-0.067)*0.47,v.y,blossom.z*2.21))-0.037-0.009*open;
    let pollen=length(blossom-vec3f(0,0,0.014))-0.033;
    var best=select(vec2f(fruit,0),vec2f(foliage,1),foliage<fruit);
    if petal<best.x {best=vec2f(petal,2);}
    if pollen<best.x {best=vec2f(pollen,3);}
    return best;
}

fn ripen(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.49*cos(1.72*t-1.63));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.021*sin(t*1.93),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let violet=vec3f(0.496,0.134,0.872);
    let green=vec3f(0.189,0.711,0.183);
    let poison=vec3f(0.598,1.0,0.081);
    let gold=vec3f(1.0,0.68,0.11);
    var c=fxFloor(ro,rd,violet*0.17,0.326);
    let clip=boxRange(o,d,vec3f(-0.321,0.051,-0.243),vec3f(0.321,0.729,0.243));
    var depth=clip.x;
    var cut=7.0;
    for(var i=0;i<132 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=berries(p,t);
        if h.x<0.00038 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*berries(p+e.xyy,t).x+e.yyx*berries(p+e.yyx,t).x
                            +e.yxy*berries(p+e.yxy,t).x+e.xxx*berries(p+e.xxx,t).x);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),1.67);
            let diffuse=0.28+0.69*max(0.0,dot(n,normalize(vec3f(-0.6,0.71,0.59))));
            if h.y<0.5 {
                let age=0.5+0.5*sin(2.46*t+17.1*p.y);
                let tint=mix(vec3f(0.27,0.021,0.317),violet,age);
                c=fxBrass(n,d,tint)*0.81+tint*0.26+violet*rim*0.33;
                c+=poison*fxGlow(fbm3(p*31.64)-0.524,0.012)*age*0.47;
            } else if h.y<1.5 {
                let q=fxRotate(-0.55)*(vec2f(abs(p.x),p.y)-vec2f(0.131,0.473));
                c=green*diffuse+poison*(0.123*rim+0.46*fxGlow(q.y,0.0022)+0.092*fxGlow(sin(119.0*q.x-56.0*abs(q.y)),0.156));
            } else if h.y<2.5 {
                let v=fxFold(fxRotate(0.86*t)*(p.xy-vec2f(0.027*cos(2.14*t),0.534)),5.0);
                c=violet*(diffuse+0.27)+vec3f(0.93,0.39,0.89)*(0.31*rim+fxGlow(v.y,0.0021)*0.37+0.127*cos(v.y*229.0));
            } else {c=gold*(diffuse+0.64);}
            break;
        }
        depth+=h.x*0.434;
    }
    for(var j=0;j<58;j++){
        let f=f32(j);
        let age=fract(0.512*t+0.633*f);
        let seed=hash21(vec2f(f*12.16,3.31));
        let side=fxPolar(4.82*f+age*1.74)*(0.129+(seed*0.211)*sqrt(age));
        let p=vec3f(side.x,0.081+age*0.521,side.y);
        let delta=p-o;
        if dot(delta,d)>cut {continue;}
        c+=poison*fxGlow(fxRay(delta,d)-0.008*seed,0.00146)*sin(3.14159*age);
        if j%5==0 {c+=gold*fxStar(delta,d,0.0025)*sin(3.14159*age);}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.226;
    return 0.5*(ripen(ro,normalize(rd+delta),time)+ripen(ro,normalize(rd-delta),time));
}
