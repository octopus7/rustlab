fn dew(p: vec3f,stage: f32) -> f32 {
    let r=length(p.xz);
    let bulb=length(vec2f(r,p.y+0.051))-0.141;
    let tip=0.8563*r+0.51648*(p.y-0.222);
    return mix(bulb,tip,smoothstep(0.008,0.037,p.y))+0.026*(1.0-stage);
}

fn condense(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let stage=0.5+0.5*sin(2.81*t+2.14);
    let o=ro-vec3f(0,0.341+0.026*sin(1.49*t),0);
    let ice=vec3f(0.049,0.574,1.0);
    let white=vec3f(0.69,0.957,1.0);
    let grape=vec3f(0.543,0.174,0.94);
    var c=fxFloor(ro,rd,ice*0.159,0.354);
    let range=fxBall(o,rd,0.238);
    var cut=7.0;
    var depth=range.x;
    for(var i=0;i<71 && depth<range.y;i++){
        let p=o+rd*depth;
        let sd=dew(p,stage);
        if sd<0.00034 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*dew(p+e.xyy,stage)+e.yyx*dew(p+e.yyx,stage)
                            +e.yxy*dew(p+e.yxy,stage)+e.xxx*dew(p+e.xxx,stage));
            let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),1.72);
            let noise=fbm3(p*19.47-vec3f(0,1.89*t,0));
            let tint=mix(grape,ice,smoothstep(-0.101,0.053,p.y+0.116*(noise-0.5)));
            c=fxBrass(n,rd,tint)*0.56+tint*(0.26+noise*0.31)+white*(edge*0.61+0.132*fxGlow(noise-0.54,0.013));
            break;
        }
        depth+=sd*0.77;
    }
    for(var i=0;i<137;i++){
        let f=f32(i);
        let seed=hash21(vec2f(11.97*f,3.17));
        let age=fract(f*0.478+t*0.57);
        let h=2.0*(f+0.5)/137.0-1.0;
        let side=fxPolar(f*2.39996+age*0.83+t*0.61)*sqrt(1.0-h*h);
        let q=vec3f(side.x,h,side.y)*(0.097+0.337*(1.0-age));
        let delta=q-o;
        let tint=mix(ice,grape,seed);
        let ray=fxTrail(o,rd,q,q*(1.073+age*0.119));
        if ray.z>cut {continue;}
        let width=0.0016+0.0033*seed;
        let fade=sin(age*3.14159);
        c+=tint*fxGlow(ray.x,width*0.58)*(1.0-ray.y)*fade*0.71;
        c+=white*fxGlow(fxRay(delta,rd)-width,0.00146)*fade*0.64;
        if i%11==0 {c+=ice*fxStar(delta,rd,0.00314)*fade;}
    }
    let core=vec3f(0,-0.064,0)-o;
    c+=ice*fxGlow(fxRay(core,rd),0.069)*0.39;
    c+=white*fxStar(core,rd,0.0098)*stage;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(condense(ro,normalize(rd+delta),time)+condense(ro,normalize(rd-delta),time));
}
