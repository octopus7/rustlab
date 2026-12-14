fn rosette(p: vec3f,t: f32,open: f32) -> vec2f {
    let q=p-vec3f(0,0.35,0);
    let gem=fxFold(fxRotate(t*0.81)*q.xz,6.0);
    let ruby=max(gem.x-0.094,gem.x+abs(q.y)*0.711-0.131);
    let lip=length(vec2f(length(p.xz)-0.103,p.y-0.225))-0.011;
    var best=select(vec2f(ruby,0),vec2f(lip,1),lip<ruby);
    for(var i=0;i<3;i++){
        let f=f32(i);
        let v=fxFold(fxRotate(t*(0.29-0.08*f)+f*1.19)*p.xz,8.0);
        let tilt=0.34+0.35*f+0.89*(1.0-open);
        let centre=vec2f(0.047+0.014*f,0.157+0.026*f);
        let b=fxRotate(-tilt)*(vec2f(v.x,p.y)-centre);
        let span=0.297-0.048*f;
        let u=clamp(b.x/span,0.0,1.0);
        let width=0.008+0.055*sin(3.14159*u);
        let curl=0.043*sin(u*3.71)+0.51*abs(v.y)+0.01*cos(3.0*t+v.z)*u;
        let shell=abs(b.y-curl)-0.006;
        let shape=length(vec2f(b.x-0.5*span,v.y*1.11))-0.5*span;
        let petal=max(shell,max(abs(v.y)-width,shape));
        if petal<best.x {best=vec2f(petal,2.0+f);}
    }
    return best;
}

fn blossom(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let open=0.5+0.5*sin(t*1.6-1.66);
    let tilt=fxRotate(-0.46);
    let o=vec3f(ro.x,tilt*(ro.yz-fxCenter.yz)+fxCenter.yz);
    let d=vec3f(rd.x,tilt*rd.yz);
    let gold=vec3f(1.0,0.603,0.163);
    let red=vec3f(0.83,0.016,0.164);
    let pink=vec3f(1.0,0.317,0.41);
    var c=fxFloor(ro,rd,red*0.159,0.366);
    let clip=boxRange(o,d,vec3f(-0.404,0.097,-0.404),vec3f(0.404,0.573,0.404));
    var cut=6.0;
    var depth=clip.x;
    for(var i=0;i<158 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=rosette(p,t,open);
        if h.x<0.00033 {
            cut=depth;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*rosette(p+e.xyy,t,open).x+e.yyx*rosette(p+e.yyx,t,open).x
                            +e.yxy*rosette(p+e.yxy,t,open).x+e.xxx*rosette(p+e.xxx,t,open).x);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.07);
            if h.y<0.5 {
                let facet=fxFold(fxRotate(t*0.81)*p.xz,6.0);
                let seam=min(abs(abs(p.y-0.35)-0.052),abs(facet.x*0.57735-abs(facet.y)));
                c=fxBrass(n,d,red)*0.49+red*0.47+gold*fxGlow(seam,0.0017)*0.63;
            } else if h.y<1.5 {c=fxBrass(n,d,gold);}
            else {
                let f=h.y-2.0;
                let v=fxFold(fxRotate(t*(0.29-0.08*f)+f*1.19)*p.xz,8.0);
                let wire=fxGlow(v.y,0.00168);
                let tint=mix(vec3f(0.68,0.027,0.093),pink,0.29*f);
                let veins=fxGlow(sin(161.0*v.x-79.0*abs(v.y)+23.0*p.y),0.18);
                let side=smoothstep(0.011,0.015,abs(v.y))*fxGlow(abs(v.y)-0.064,0.004);
                c=gold*side*0.29+fxBrass(n,d,tint)*0.61+tint*(0.23+0.31*rim+veins*0.109)+gold*(0.64*wire+0.317*rim);
            }
            break;
        }
        depth+=h.x*0.447;
    }
    let core=vec3f(0,0.353,0)-o;
    let ray=fxRay(core,d);
    let strength=0.11+0.23*open;
    c+=pink*fxGlow(ray,0.086)*strength;
    c+=gold*fxStar(core,d,0.0091)*strength;
    for(var j=0;j<74;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(12.86*f,5.61));
        let age=fract(f*0.617+0.516*t);
        let side=fxPolar(f*2.399+t*0.81+age*1.47)*(0.121+0.259*seed*age);
        let delta=vec3f(side.x,0.193+age*0.431,side.y)-o;
        if dot(delta,d)>cut {continue;}
        c+=mix(pink,gold,seed)*fxStar(delta,d,0.00183+0.00146*seed)*sin(age*3.14159);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.231;
    return 0.5*(blossom(ro,normalize(rd+delta),time)+blossom(ro,normalize(rd-delta),time));
}
