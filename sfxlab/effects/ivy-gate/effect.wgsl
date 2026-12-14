// Coordinate around the arch, with the two ends buried below the sill.
fn arch(p:vec3f,t:f32)->vec3f {
    let q=vec2f(p.x,(p.y-0.338)*0.952);
    let a=atan2(q.y,q.x);
    let r=length(q);
    let twist=8.0*a+0.31*sin(t*2.32+3.0*a);
    let radial=vec2f(r-0.273,p.z);
    let strand=fxPolar(twist)*0.026;
    let braid=min(length(radial-strand),length(radial+strand))-0.023;
    var m=vec3f(braid,1,a);
    let core=length(radial)-0.027;
    if core<m.x {m=vec3f(core,2,a);}
    let wire=length(radial-fxPolar(-11.0*a+0.28*t)*0.046)-0.0051;
    if wire<m.x {m=vec3f(wire,3,a);}
    let shelf=fxBox(p-vec3f(0,0.029,0),vec3f(0.194,0.018,0.087))-0.016;
    if shelf<m.x {m=vec3f(shelf,4,p.y);}
    let fold=fxFold(fxRotate(-0.19)*q,21.0);
    let local=vec2f(fold.x-0.265,fold.y);
    let size=0.105-0.071*smoothstep(0.32,0.92,-sin(a));
    let u=clamp(local.x/size,0.0,1.0);
    let thick=0.32*size*sin(3.14*u)+0.006*(1.0-u);
    let h=0.031+size*(0.461*sin(2.64*u)+0.301*u*sin(t*2.7+fold.z*2.37))-0.31*abs(local.y);
    let leaf=max(max(-local.x,local.x-size),max(abs(local.y)-thick,abs(abs(p.z)-h)-0.0051));
    if leaf<m.x {m=vec3f(leaf,5,local.y);}
    return m;
}
fn doorway(q:vec2f,rd:vec3f,t:f32)->vec3f {
    let r=length(q);
    let a=atan2(q.y,q.x);
    let aqua=vec3f(0.12,0.82,0.78);
    let moon=vec3f(0.96,1.0,0.704);
    let wave=0.045*sin(t*3.2+16.4*q.y);
    let pos=q+rd.xy*0.211;
    var sky=mix(vec3f(0.033,0.047,0.119),aqua,clamp(0.45-0.33*pos.y,0.0,1.0));
    let orb=length(pos-vec2f(0.143,0.369));
    sky+=moon*(0.66*fxGlow(orb,0.163)+0.73*(1.0-smoothstep(0.138,0.143,orb)));
    for(var i=0;i<3;i++){
        let f=f32(i);
        let col=mix(vec3f(0.038,0.234,0.267),vec3f(0.031,0.059,0.124),0.5*f);
        let x=pos.x+0.28*f+0.068*rd.x*f;
        let id=round(x*3.36);
        let jitter=hash21(vec2f(id+1.1,f+31.0));
        let dx=abs(x-id/3.36+0.027*wave);
        let peak=0.061+0.337*jitter-0.214*f;
        let y=peak-pos.y+0.09*rd.y*f;
        let silk=y*0.18+0.057*fract(y*(4.9+1.21*jitter));
        if y>0.0 && dx<silk {sky=col*(0.83+0.37*noise3(vec3f(pos*34.0,f)));}
    }
    let flow=fbm3(vec3f(q*3.61,0.31*t));
    sky+=aqua*flow*0.18;
    sky+=moon*0.69*fxGlow(r-0.831-0.11*wave,0.007);
    sky+=aqua*0.47*fxGlow(r-0.762+0.041*sin(8.0*a+t*2.19),0.0036);
    return sky;
}
fn portal(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let mint=vec3f(0.19,0.932,0.733);
    let gold=vec3f(1.0,0.647,0.127);
    let green=vec3f(0.128,0.61,0.239);
    var col=fxFloor(ro,rd,mint*0.12,0.367);
    let span=boxRange(ro,rd,vec3f(-0.396,0,-0.159),vec3f(0.396,0.797,0.159));
    let gate=fxPlane(ro,rd,vec3f(0,0,1),0.0);
    var stop=4.0;
    if gate>0.0 {
        let q=(ro+rd*gate).xy-vec2f(0,0.338);
        let uv=q/vec2f(0.269,0.2826);
        if length(uv)<1.0 {
            stop=gate;
            col=doorway(uv,rd,t);
        }
    }
    var z=span.x;
    for(var i=0;i<142 && z<min(stop,span.y);i++){
        let p=ro+rd*z;
        let m=arch(p,t);
        if m.x<0.00055 {
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*arch(p+e.xyy,t).x+e.yyx*arch(p+e.yyx,t).x+
                            e.yxy*arch(p+e.yxy,t).x+e.xxx*arch(p+e.xxx,t).x);
            let light=0.36+0.77*abs(dot(n,normalize(vec3f(-0.52,0.91,0.63))));
            let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.41);
            let grain=fbm3(p*vec3f(114,48,151));
            col=mix(vec3f(0.117,0.063,0.026),vec3f(0.534,0.276,0.106),grain)*light;
            if m.y==2.0 {col=mint*(0.76+0.26*cos(6.0*m.z+2.7*t));}
            if m.y==3.0 {col=fxBrass(n,rd,gold)+gold*0.34;}
            if m.y==4.0 {col+=mint*fxGlow(m.z-0.037,0.002)*0.63;}
            if m.y==5.0 {
                col=green*light*(0.47+0.89*grain);
                col+=gold*0.35*fxGlow(m.z,0.0019)+mint*0.19*rim;
            }
            col+=mint*0.23*rim;
            stop=z;
            break;
        }
        z+=0.481*m.x;
    }
    for(var j=0;j<77;j++){
        let f=f32(j);
        let age=fract(f*0.618034+0.38*t);
        let angle=f*2.39996+3.46*age+t*0.461;
        let r=0.251-0.124*age;
        let d=vec3f(r*cos(angle),0.338+r*1.048*sin(angle),sin(f*2.317)*0.31*age)-ro;
        if dot(d,rd)<stop {
            let glow=sin(age*3.14159);
            col+=mix(mint,gold,abs(sin(f*1.66)))*glow*fxGlow(fxRay(d,rd),0.0036);
            if j%11==0 {col+=gold*glow*fxStar(d,rd,0.0036);}
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(portal(ro,normalize(rd+dx),t)+portal(ro,normalize(rd-dx),t));
}
