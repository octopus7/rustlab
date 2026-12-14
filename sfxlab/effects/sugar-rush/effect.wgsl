fn sweet(p: vec3f,t: f32,open: f32) -> vec2f {
    let candy=length(p*vec3f(0.86,1,1))-0.147;
    let u=abs(p.x)-0.159-0.041*open;
    let a=atan2(p.z,p.y);
    let r=length(p.yz);
    let gap=0.026+0.624*u;
    let pleat=0.009*cos(10.0*a+32.0*u+3.1*t)*smoothstep(0.029,0.081,u);
    let foil=max(abs(r-gap-pleat)-0.004,abs(u-0.082)-0.084);
    let ring=length(vec2f(u-0.012,max(r-0.036,0.0)))-0.012;
    var best=select(vec2f(candy,0),vec2f(foil,1),foil<candy);
    if ring<best.x {best=vec2f(ring,2);}
    return best;
}

fn dose(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let open=0.5+0.5*cos(3.14*t);
    let turn=fxRotate(0.61*sin(t*0.94+0.79));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let tilt=fxRotate(0.421*cos(t*1.91));
    let o=vec3f(tilt*vec2f(a.x,ro.y-0.342-0.044*sin(3.67*t)),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let rose=vec3f(1.0,0.126,0.37);
    let cream=vec3f(1.0,0.864,0.702);
    let aqua=vec3f(0.08,0.749,0.86);
    let gold=vec3f(1.0,0.63,0.117);
    var c=fxFloor(ro,rd,rose*0.13,0.319);
    let clip=boxRange(o,d,vec3f(-0.381,-0.167,-0.167),vec3f(0.381,0.167,0.167));
    var depth=clip.x;
    var cut=6.0;
    for(var i=0;i<178 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=sweet(p,t,open);
        if h.x<0.00043 {
            cut=depth;
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*sweet(p+e.xyy,t,open).x+e.yyx*sweet(p+e.yyx,t,open).x
                            +e.yxy*sweet(p+e.yxy,t,open).x+e.xxx*sweet(p+e.xxx,t,open).x);
            let z=atan2(p.z,p.y);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),1.93);
            if h.y<0.5 {
                let swirl=cos(5.0*z+31.0*p.x+3.1*t);
                let dye=mix(rose,cream,smoothstep(0.016,0.14,swirl));
                let h0=max(dot(n,normalize(vec3f(-0.61,0.72,0.42))),0.0);
                c=dye*(0.52+0.25*h0)+fxBrass(n,d,dye)*0.46;
                c+=gold*fxGlow(swirl+0.397,0.061)*0.57;
            } else if h.y<1.5 {
                let border=fxGlow(abs(p.x)-0.309-0.041*open,0.0035);
                c=fxBrass(n,d,aqua)*0.83+aqua*(0.146+0.42*rim)+gold*border;
            } else {c=fxBrass(n,d,gold);}
            break;
        }
        depth+=h.x*0.392;
    }
    let dyes=array<vec3f,4>(rose,aqua,gold,cream);
    for(var j=0;j<87;j++){
        let f=f32(j);
        let seed=hash21(vec2f(8.713*f,1.41));
        let age=fract(t*(0.53+0.19*seed)+0.618*f);
        let dir=fxPolar(f*3.57+age*0.81);
        let q=vec3f(sin(7.49*f)*(0.093+0.201*age),dir*(0.077+0.31*age));
        let delta=q-o;
        if dot(delta,d)>cut {continue;}
        let tint=dyes[j%4];
        let trail=fxTrail(o,d,q,q+vec3f(sin(4.51*f+t*4.31),cos(f+t*6.71),seed-0.5)*0.018);
        let fade=sin(3.14*age);
        c+=tint*fxGlow(trail.x,0.00291)*fade*0.78;
        if j%5==0 {c+=cream*fxStar(delta,d,0.0026)*fade;}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.228;
    return 0.5*(dose(ro,normalize(rd+delta),time)+dose(ro,normalize(rd-delta),time));
}
