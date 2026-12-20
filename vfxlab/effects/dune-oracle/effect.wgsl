// The broken calligraphic strokes are arcs in the eye's actual local space.
// Their grain phase follows the curve so dust travels toward the iris.
fn lid(u:f32,side:f32,blink:f32)->vec3f{
    let k=sin(3.14159*u);
    return vec3f(0.714*(u-0.5),side*blink*(0.138*k+0.026*sin(9.42478*u))-0.008+0.026*k,
        0.106*k-0.06+0.021*side*sin(6.28318*u));
}

fn eye(o:vec3f,d:vec3f,t:f32)->vec3f{
    let pulse=0.5+0.5*cos(2.31*t);
    let blink=1.0-0.93*pow(0.5+0.5*cos(1.84*t-0.90),20.0);
    let origin=o-vec3f(0,0.37+0.026*sin(2.31*t),0);
    let turn=fxRotate(-0.41+0.32*sin(1.15*t));
    let a=turn*origin.xz;
    let b=turn*d.xz;
    let ro=vec3f(a.x,origin.y,a.y);
    let rd=vec3f(b.x,d.y,b.y);
    let amber=vec3f(1.0,0.44,0.069);
    let straw=vec3f(1,0.81,0.31);
    let aqua=vec3f(0.038,0.81,0.83);
    let width=0.119;
    var color=fxFloor(o,d,amber*0.19,0.36);
    var depth=5.0;
    let plane=fxPlane(o,d,vec3f(0,1,0),0.0);
    if plane>0.0 {
        let q=(o+plane*d).xz;
        let r=length(q);
        let a0=atan2(q.y,q.x);
        let grain=noise3(vec3f(q*443.0,2.11));
        let pattern=pow(0.5+0.5*cos(139.0*r+3.0*a0+4.8*noise3(vec3f(q*11.0,0.42*t))),4.0);
        color+=amber*(0.17+0.26*pattern+0.17*grain)*(1.0-smoothstep(0.21,0.44,r));
    }

    // Vertical aperture contracts around the gemstone when the oracle blinks.
    let scale=vec3f(1.0,1.0/blink,1.0);
    let len=length(rd*scale);
    let so=ro*scale;
    let sd=rd*scale/len;
    let range=fxBall(so,sd,width);
    if range.x<range.y {
        let n=normalize(so+sd*range.x);
        let pos=n.xy;
        let g=fxPolar(0.77*t)*0.093;
        let r=length(pos-g);
        let ir=atan2(pos.y-g.y,pos.x-g.x);
        let strands=noise3(vec3f(fxPolar(ir)*32.0,r*0.93));
        let iris=pow(abs(sin(ir*40.0+r*2.84+8.0*strands)),2.4);
        let edge=1.0-smoothstep(0.68,0.85,r);
        let pupil=length((pos-g)*vec2f(2.54-0.71*pulse,0.91));
        let col=mix(amber,aqua,edge);
        let bands=0.55+0.33*iris+0.33*strands;
        color=col*bands*(0.16+0.85*abs(n.z));
        color*=smoothstep(0.39,0.45,pupil);
        color+=straw*fxGlow(pupil-0.432,0.021)*0.73;
        color+=aqua*fxGlow(r-0.714,0.025);
        let spec=max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.57,0.63,0.41))));
        color+=vec3f(1.26,0.94,0.73)*pow(spec,35.0);
        depth=range.x/len;
    }

    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        var p=lid(0.0,side,blink);
        for(var k=1;k<=42;k++){
            let u=f32(k)/42.0;
            let q=lid(u,side,blink);
            let hit=fxTrail(ro,rd,p,q);
            p=q;
            if hit.z>depth || hit.x>0.081 {continue;}
            let s=(f32(k)-1.0+hit.y)/42.0;
            let weight=0.005+0.006*sin(3.14159*s);
            let sparkle=0.41+0.45*noise3(vec3f(s*71.0-t*8.6,hit.x*259.0,2.0*side));
            let tip=0.54+0.29*cos(fxTau*(5.0*s+t));
            color+=mix(amber,straw,tip)*sparkle*fxGlow(hit.x,weight)*(1.0-smoothstep(0.036,0.080,hit.x));
        }
        for(var i=0;i<13;i++){
            let f=f32(i);
            let u=(f+1.0)/14.0;
            let source=lid(u,side,blink);
            let h=0.057+0.042*cos(3.14159*f)+0.022*sin(5.0*t+f);
            let ray=vec3f(1.5*(u-0.5),side,-0.24);
            let s=fxTrail(ro,rd,source+ray*0.013,source+ray*(h+0.025));
            if s.z>depth {continue;}
            let end=source+ray*(h+0.025);
            color+=straw*fxGlow(s.x,0.0021)*(1.0-0.75*s.y);
            color+=straw*fxStar(end-ro,rd,0.0023)*0.75;
        }
    }

    // A small wire bezel carries the iris. It remains circular as the
    // lids close, forming a thin eclipsed halo seen from the rear.
    let orbit=fxRotate(0.39*sin(1.83*t));
    let p0=vec3f((orbit*ro.xz).x,ro.y,(orbit*ro.xz).y);
    let d0=vec3f((orbit*rd.xz).x,rd.y,(orbit*rd.xz).y);
    let plate=fxPlane(p0,d0,vec3f(0,0,1),0.0);
    if plate>0 && plate<depth {
        let point=(p0+plate*d0).xy;
        let grain=fxFold(fxRotate(t*0.23)*point,36.0);
        let line=abs(length(point)-0.149);
        let mark=abs(grain.y)+max(0.0,abs(grain.x-0.161)-0.006);
        color+=straw*0.61*fxGlow(line,0.00143)+amber*fxGlow(mark,0.0017);
    }
    for(var j=0;j<185;j++){
        let k=f32(j);
        let age=fract(0.54*t+0.618034*k);
        let u=hash21(vec2f(k,23.7));
        let side=select(-1.0,1.0,hash21(vec2f(5.11,k))<0.5);
        let p=lid(u,side,blink);
        let seed=hash21(vec2f(k,9.79));
        let theta=fxTau*seed+age*3.0;
        let tail=fxPolar(theta)*(0.07+0.22*hash21(vec2f(k,3)));
        let start=vec3f(tail.x,-0.376,tail.y);
        let h=mix(start,p,age)-ro;
        if dot(h,rd)<depth {
            let r=fxRay(h,rd);
            color+=mix(amber,straw,seed)*sin(3.14159*age)*fxGlow(r,0.0011+0.0026*seed);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let step=0.225*(dpdx(rd)+dpdy(rd));
    return 0.5*(eye(ro,normalize(rd+step),time)+eye(ro,normalize(rd-step),time));
}
