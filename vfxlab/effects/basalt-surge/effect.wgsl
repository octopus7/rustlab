fn prism(o:vec3f,d:vec3f,h:f32)->vec4f{
    let slab=boxRange(o,d,vec3f(-0.046,0,-0.046),vec3f(0.046,h,0.046));
    if slab.x>=slab.y {return vec4f(0,0,0,9);}
    var near=-1.0;
    var far=6.0;
    var n=vec3f(0,1,0);
    for(var i=0;i<6;i++){
        let q=fxPolar(f32(i)*fxTau/6.0);
        let axis=vec3f(q.x,0,q.y);
        let b=dot(d,axis);
        let z=(0.036-dot(o,axis))/select(b,0.00001,abs(b)<0.00001);
        if b<0.0 {
            if z>near {near=z;n=axis;}
        }else{far=min(far,z);}
    }
    let y=fxPlane(o,d,vec3f(0,1,0),h);
    if d.y<0.0 && y>near {near=y;n=vec3f(0,1,0);}
    if d.y>0.0 {far=min(far,y);}
    return vec4f(n,select(9.0,near,near<far && near>=slab.x-0.0001 && near<=slab.y+0.0001));
}
fn surge(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let ember=vec3f(1.0,0.41,0.096);
    let copper=vec3f(0.97,0.69,0.34);
    var col=fxFloor(ro,rd,ember*0.21,0.437);
    var depth=6.0;
    var bloom=vec3f(0);
    let dir=fxPolar(0.73*time);
    let sun=normalize(vec3f(-0.45,0.61,0.72));
    for(var i=-6;i<=6;i++){
        for(var j=-5;j<=5;j++){
            let cell=vec2f(f32(j)+0.5*f32(abs(i)%2),0.866025*f32(i));
            let point=cell*0.077;
            let r=length(point);
            if r>0.361 {continue;}
            let seed=hash21(cell);
            let wave=dot(point,dir)+0.058*sin(9.1*point.y+1.67*time);
            let front=wave-0.17*sin(2.34*time);
            let age=exp(-77.0*front*front);
            let top=0.067+0.032*seed+(0.31+0.161*seed)*age*(1.0-0.31*r);
            let o=ro-vec3f(point.x,0,point.y);
            let hit=prism(o,rd,top);
            if hit.w>=depth {continue;}
            depth=hit.w;
            let q=o+rd*depth;
            let grain=fbm3(q*vec3f(106,47,106)+vec3f(cell,1));
            let rock=mix(vec3f(0.073,0.068,0.097),vec3f(0.34,0.31,0.39),grain);
            let light=0.43+0.68*max(0.0,dot(hit.xyz,sun));
            let facet=fxFold(q.xz,6.0);
            let band=select(fxGlow(top-q.y-0.022,0.0023),fxGlow(facet.x-0.029,0.0017),hit.y>0.5);
            let cut=abs(grain-0.38);
            col=rock*light*(0.62+0.54*smoothstep(0.0,0.29,q.y));
            col+=ember*fxGlow(cut,0.018)*age*0.64;
            col+=mix(ember,copper,age)*band*(0.21+1.09*age);
            col+=ember*0.31*age*exp(-21.0*(top-q.y));
        }
    }
    for(var i=0;i<91;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,13));
        let f=fract(time*0.77+hash21(vec2f(k,8)));
        let across=vec2f(-dir.y,dir.x);
        let side=across*(seed-0.5)*0.67+dir*(0.17*sin(2.34*time)+0.163*f);
        let at=vec3f(side.x,0.18+0.471*f,side.y);
        let hit=fxTrail(ro,rd,at-vec3f(0,0.041*seed,0),at);
        if hit.z<depth {
            bloom+=mix(ember,copper,seed)*fxGlow(hit.x,0.0019)*hit.y*sin(3.14159*f);
        }
    }
    return col+bloom;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=0.21*(dpdx(rd)+dpdy(rd));
    return 0.5*(surge(ro,normalize(rd+aa),time)+surge(ro,normalize(rd-aa),time));
}
