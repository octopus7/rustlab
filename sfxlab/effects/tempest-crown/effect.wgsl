const gold=vec3f(0.98,0.51,0.084);
const cobalt=vec3f(0.13,0.38,1.0);
const pearl=vec3f(0.82,0.93,1);

fn regalia(p:vec3f)->vec2f {
    let q=fxFold(p.xz,9.0);
    let r=length(p.xz);
    let profile=r-0.206-0.21*p.y;
    let ring=max(abs(profile)-0.012,abs(p.y+0.079)-0.041);
    let trim=length(vec2f(profile,abs(p.y+0.079)-0.041))-0.016;
    let edge=abs(q.y)+0.294*p.y-0.042;
    let spire=max(abs(profile)-0.008,max(edge,-p.y-0.058));
    let rim=max(abs(profile)-0.011,max(abs(edge)-0.004,-p.y-0.056));
    let knob=length(vec3f(q.x-0.236,p.y-0.146,q.y))-0.019;
    let gem=0.81*abs(q.y)+0.51*abs(p.y+0.059)+0.77*abs(profile-0.018)-0.033;
    let setting=0.81*abs(q.y)+0.51*abs(p.y+0.059)+1.1*abs(profile-0.011)-0.037;
    let foil=max(abs(profile)-0.013,abs(p.y+0.086)-0.004);
    var hit=vec2f(min(setting,min(trim,min(foil,min(knob,rim)))),1);
    if min(spire,ring)<hit.x {hit=vec2f(min(spire,ring),2);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return hit;
}

fn coronet(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(t*0.63);
    let tilt=fxRotate(0.227*sin(t*2.33));
    let a=tilt*vec2f(ro.x,ro.y-0.287-0.052*sin(t*1.98));
    let b=tilt*rd.xy;
    let x=turn*vec2f(a.x,ro.z);
    let y=turn*vec2f(b.x,rd.z);
    let o=vec3f(x.x,a.y,x.y);
    let d=vec3f(y.x,b.y,y.y);
    let span=boxRange(o,d,vec3f(-0.261,-0.144,-0.261),vec3f(0.261,0.169,0.261));
    var z=span.x;
    var col=fxFloor(ro,rd,vec3f(0.068,0.072,0.171),0.29);
    var depth=10.0;
    for(var j=0;j<93 && z<span.y;j++){
        let p=o+d*z;
        let hit=regalia(p);
        if hit.x<0.00039 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*regalia(p+e.xyy).x+e.yyx*regalia(p+e.yyx).x
                           +e.yxy*regalia(p+e.yxy).x+e.xxx*regalia(p+e.xxx).x);
            col=fxBrass(n,d,gold)+gold*0.17;
            if hit.y==2.0 {
                let q=fxFold(p.xz,9.0);
                col=fxBrass(n,d,vec3f(0.077,0.079,0.19));
                let glyph=abs(abs(q.y)+0.26*abs(p.y-0.034)-0.014);
                col+=cobalt*fxGlow(glyph,0.00178)*0.92;
                let braid=abs(p.y+0.069-0.007*cos(184.0*q.y));
                col+=gold*fxGlow(braid,0.00163)*0.66;
            }
            if hit.y==3.0 {col=fxBrass(n,d,cobalt)+cobalt*(0.55+0.28*n.y);}
            depth=z;
            break;
        }
        z+=hit.x*0.72;
    }
    for(var j=0;j<9;j++){
        let k=f32(j);
        let axis=fxPolar(k*fxTau/9.0);
        let next=fxPolar((k+1.0)*fxTau/9.0);
        let start=vec3f(axis.x*0.236,0.146,axis.y*0.236);
        let end=vec3f(next.x*0.236,0.146,next.y*0.236);
        let energy=0.31+0.68*pow(0.5+0.5*cos(k*fxTau/9.0-t*3.13),3.0);
        var last=start;
        var dist=1.0;
        for(var m=1;m<=21;m++){
            let h=f32(m)/21.0;
            let q=vec3f(k,f32(m),t*8.12);
            let shock=vec3f(noise3(q),noise3(q.yzx),noise3(q.zxy))-0.5;
            let p=mix(start,end,h)+sin(3.14159*h)*(shock*0.054+vec3f(0,0.041+0.057*energy,0));
            let wire=fxTrail(o,d,last,p);
            if wire.z<depth {dist=min(dist,wire.x);}
            last=p;
        }
        col+=energy*(cobalt*fxGlow(dist,0.0064)+pearl*fxGlow(dist,0.0021));
        if dot(start-o,d)<depth+0.021 {col+=gold*fxStar(start-o,d,0.007);}
    }
    for(var j=0;j<71;j++){
        let k=f32(j);
        let h=fract(t*0.78+hash21(vec2f(k,0.38)));
        let r=0.161+0.156*hash21(vec2f(1.3,k));
        let u=fxPolar(k*2.4+0.23*h)*r;
        let p=vec3f(u.x,0.579*h-0.232,u.y);
        let line=fxTrail(o,d,p,p-vec3f(-0.021*u.y,0.059,0.021*u.x));
        if line.z<depth {col+=mix(cobalt,gold,0.5+0.5*sin(k))*(1.0-line.y)*fxGlow(line.x,0.0021)*sin(h*3.14159);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(coronet(ro,normalize(rd+r),time)+coronet(ro,normalize(rd-r),time));
}
