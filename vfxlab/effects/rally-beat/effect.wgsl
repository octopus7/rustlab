// Two alternating mallets release a shock and a cloud of dancing beads.
// Local Y is the drum axis. One period contains two strikes.
fn contact(clock: f32, side: f32) -> f32 {
    return fract(clock + select(0.0,0.5,side>0.0));
}

fn drum(p: vec3f, clock: f32) -> vec2f {
    let h=abs(p.y);
    let r=length(p.xz);
    let y=vec2f(r,h);
    let bevel=length(y-vec2f(0.219,0.142))-0.016;
    let rail=length(y-vec2f(0.229,0.105))-0.007;
    let shell=max(h-0.144,r+1.1*h*h-0.235);
    var s=vec2f(shell,1);
    let hithead=max(h-0.149,r-0.218);
    if hithead<s.x {s=vec2f(hithead,2);}
    let local=fxFold(p.xz,18.0);
    let bolt=length(vec3f(local.x-0.238,h-0.136,local.y))-0.009;
    let ring=min(bevel,min(bolt,rail));
    if ring<s.x {s=vec2f(ring,3);}
    let cord=max(h-0.111,length(vec2f(r-0.241+h*h,abs(local.y)-0.0215-p.y*0.179))-0.0045);
    if cord<s.x {s=vec2f(cord,4);}
    let feet=fxFold(p.xz,3.0);
    let stand=fxRod(vec3f(feet.xy,p.y),vec3f(0.12,0,-0.102),vec3f(0.186,0,-0.206))-0.019;
    if stand<s.x {s=vec2f(stand,1);}
    if p.y>0.045 {
        for(var i=0;i<2;i++){
            let side=select(-1.0,1.0,i==0);
            let age=contact(clock,side);
            let swing=0.735*pow(max(0.0,sin(3.14159*age)),0.86);
            let pivot=vec3f(side*0.303,0.266,-0.147);
            let arm=fxRotate(swing)*vec2f(0.30355,-0.078);
            let tip=pivot+vec3f(-side*0.7314*arm.x,arm.y,0.6753*arm.x);
            let shaft=fxRod(p,pivot,tip)-0.009;
            let head=length(p-tip)-0.041;
            let cap=length(vec2f(length((p-tip).xz)-0.0405,p.y-tip.y))-0.0034;
            let band=length(p-mix(pivot,tip,0.245))-0.017;
            if shaft<s.x {s=vec2f(shaft,1);}
            if head<s.x {s=vec2f(head,5);}
            if min(cap,band)<s.x {s=vec2f(min(cap,band),3);}
        }
    }
    return s;
}

fn rhythm(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let clock=time*1.11-0.14;
    let strike=fract(2.0*clock);
    let pulse=exp(-5.0*strike);
    let tilt=fxRotate(-0.37);
    let eye=ro-vec3f(0,0.267-0.006*pulse,0);
    let o=vec3f(eye.x,tilt*eye.yz);
    let d=vec3f(rd.x,tilt*rd.yz);
    var color=fxFloor(ro,rd,vec3f(0.25,0.065,0.026)*(0.58+1.5*pulse),0.38);
    let hit=boxRange(o,d,vec3f(-0.335,-0.246,-0.27),vec3f(0.335,0.479,0.27));
    var t=hit.x;
    var stop=10.0;
    let bronze=vec3f(0.99,0.56,0.15);
    for(var i=0;i<100 && t<hit.y;i++){
        let p=o+d*t;
        let dist=drum(p,clock);
        if dist.x<0.00044 {
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*drum(p+e.xyy,clock).x+e.yyx*drum(p+e.yyx,clock).x+
                e.yxy*drum(p+e.yxy,clock).x+e.xxx*drum(p+e.xxx,clock).x);
            let f=0.31+0.69*max(0.0,dot(n,normalize(vec3f(-0.65,0.9,0.47))));
            let grain=0.67+0.55*noise3(p*vec3f(158.0,12.0,158.0));
            color=vec3f(0.70,0.064,0.057)*(f+0.13)*grain;
            if dist.y>1.5 {color=vec3f(0.94,0.77,0.48)*f*(0.87+0.19*noise3(p*201.0));}
            if dist.y>2.5 {color=fxBrass(n,d,bronze);}
            if dist.y>3.5 {color=vec3f(0.87,0.66,0.46)*(f+0.13);}
            if dist.y>4.5 {color=vec3f(0.91,0.093,0.036)*(f+0.13)+bronze*pulse*0.38;}
            if dist.y==2.0 && p.y>0.0 {
                let r=length(p.xz);
                let sun=fxFold(p.xz,12.0);
                let emblem=min(abs(r-0.18),min(abs(r-0.076),abs(abs(sun.x-0.121)*0.32+abs(sun.y)-0.013)));
                color=mix(color,vec3f(0.46,0.082,0.051),1.0-smoothstep(0.001,0.003,emblem));
                let impact=vec2f(select(-0.081,0.081,fract(clock)>0.5),0.058);
                color+=bronze*(0.38*pulse+0.44*fxGlow(length(p.xz-impact)-strike*0.36,0.013));
            }
            stop=t;
            break;
        }
        t+=dist.x*0.85;
    }
    let z=fxPlane(o,d,vec3f(0,1,0),0.154+0.068*strike);
    if z>0.0 && z<stop {
        let p=o+z*d;
        let outward=0.205+0.224*strike;
        let r=length(p.xz);
        color+=vec3f(1.0,0.27,0.048)*1.53*(1.0-strike)*fxGlow(r-outward,0.008);
        color+=bronze*(1.0-strike)*0.67*fxGlow(r-outward+0.03,0.0035);
    }
    for(var j=0;j<50;j++) {
        let k=f32(j);
        let side=select(-1.0,1.0,j%2==1);
        let age=contact(clock,side);
        let height=0.18+0.11*hash21(vec2f(1.0,k));
        let span=fxPolar(2.40*k)*(0.06+hash21(vec2f(k,8.7))*0.23);
        let p=vec3f(0.081*side+span.x*age,0.155+age*(1.0-age)*4.0*height,0.058+span.y*age);
        let v=p-o;
        if dot(v,d)<stop {color+=bronze*(1.0-age)*1.63*fxGlow(fxRay(v,d),0.0034);}
    }
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 && floorT<stop {
        let q=(ro+rd*floorT).xz;
        let radius=length(q);
        let phase=radius-0.21-0.19*strike;
        color*=0.36+0.64*smoothstep(0.155,0.257,radius);
        color+=vec3f(0.98,0.19,0.029)*(1.0-strike)*fxGlow(phase,0.0062);
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(rhythm(ro,normalize(rd+0.23*(du+dv)),time)
             + rhythm(ro,normalize(rd-0.23*(du+dv)),time));
}
