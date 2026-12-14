fn meridian(p:vec3f)->vec2f {
    let r=length(p.xz);
    let plinth=max(abs(p.y-0.031)-0.023,r-0.327+0.26*(p.y-0.026));
    let stair=max(abs(p.y-0.07)-0.018,r-0.296);
    var shape=vec2f(min(plinth,stair),1);
    let disk=max(abs(p.y-0.089)-0.008,r-0.282);
    if disk<shape.x {shape=vec2f(disk,2);}
    let needle=max(abs(p.y-0.194)-0.11,(abs(p.x)+abs(p.z)-0.039+0.164*(p.y-0.09))*0.69);
    if needle<shape.x {shape=vec2f(needle,3);}
    let crown=length(p-vec3f(0,0.311,0))-0.021;
    if crown<shape.x {shape=vec2f(crown,4);}
    let sky=vec2f(p.x,(p.y-0.077)*0.59);
    let track=length(vec2f((length(sky)-0.311)*1.1,p.z+0.093))-0.0056;
    let inner=length(vec2f((length(sky)-0.29)*1.1,p.z+0.093))-0.0025;
    let arch=max(0.78*min(track,inner),0.035-p.y);
    if arch<shape.x {shape=vec2f(arch,5);}
    return shape;
}

fn gnomonShadow(p:vec3f,light:vec3f)->f32 {
    // Penumbra grows with the height of the casting part of the gnomon.
    let toward=normalize(light-p);
    let axis=fxTrail(p,toward,vec3f(0,0.096,0),vec3f(0,0.299,0));
    let foot=0.031-0.023*axis.y;
    let within=step(0.0,axis.z)*smoothstep(0.0,0.067,light.y-p.y);
    let knob=fxRay(vec3f(0,0.311,0)-p,toward);
    let tip=1.0-smoothstep(0.016,0.029,knob);
    return within*max(tip,1.0-smoothstep(foot-0.003,foot+0.011,axis.x));
}

fn clockScene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let swing=fxRotate(0.28*sin(time*0.42));
    let o2=swing*ro.xz;
    let d2=swing*rd.xz;
    let o=vec3f(o2.x,ro.y,o2.y);
    let d=vec3f(d2.x,rd.y,d2.y);
    let phase=time*0.82;
    let day=smoothstep(-0.19,0.19,sin(phase));
    let gold=vec3f(1.0,0.62,0.19);
    let cold=vec3f(0.21,0.65,1);
    let hue=mix(cold,gold,day);
    let orb=vec3f(0.305*cos(phase),0.097+0.461*sin(phase),-0.088);
    let moon=vec3f(-orb.x,0.194-orb.y,-0.088);
    
    var c=fxFloor(ro,rd,hue*0.11,0.396);
    let range=boxRange(o,d,vec3f(-0.34,0,-0.34),vec3f(0.34,0.632,0.34));
    var t=range.x;
    var depth=8.0;
    for(var i=0;i<156 && t<range.y;i++){
        let p=o+d*t;
        let h=meridian(p);
        if h.x<0.00053 {
            depth=t;
            let e=vec2f(0.00088,-0.00088);
            let n=normalize(e.xyy*meridian(p+e.xyy).x+e.yxy*meridian(p+e.yxy).x+e.yyx*meridian(p+e.yyx).x+e.xxx*meridian(p+e.xxx).x);
            let brass=fxBrass(n,d,vec3f(0.77,0.405,0.116));
            let r=length(p.xz);
            let a=atan2(p.z,p.x);
            let light=mix(normalize(moon-p),normalize(orb-p),day);
            let diffuse=0.37+0.67*saturate(dot(light,n));
            if h.y<1.5 {
                let grain=noise3(p*140.0);
                let dark=vec3f(0.085,0.12,0.18)*diffuse*(grain+0.64);
                c=mix(dark,brass,smoothstep(0.011,0.017,abs(p.y-0.031)));
                let band=fxFold(p.xz,48.0);
                let mark=abs(band.y)+abs(p.y-0.03);
                c+=hue*fxGlow(mark-0.009,0.0015);
            } else if h.y<2.5 {
                // Trace the obelisk shadow directly from this dial point to the orbiting light.
                let occult=mix(gnomonShadow(p,moon),gnomonShadow(p,orb),day);
                let tick=fxFold(p.xz,48.0);
                let level=select(0.254,0.221,tick.z%4.0==0);
                let cut=length(vec2f(max(0.0,level-tick.x),tick.y));
                let lines=min(abs(r-0.245),abs(r-0.212));
                let rays=fxFold(p.xz,12);
                let tip=abs(rays.y)+0.18*abs(rays.x-0.119);
                let engraving=min(cut,min(lines,abs(tip-0.014)));
                let grain=0.85+noise3(p*97.0)*0.18;
                let face=mix(vec3f(0.076,0.16,0.38),vec3f(0.96,0.74,0.42),day);
                c=(face*diffuse*grain*(1-0.91*occult))*(0.75+0.14*cos(a*12.0));
                c=mix(c,brass*0.34,smoothstep(0.0,0.003,0.003-engraving));
                c+=hue*fxGlow(engraving,0.0012)*0.41;
            } else if h.y<3.5 {
                c=mix(vec3f(0.085,0.21,0.31)*diffuse,brass,smoothstep(0.008,0.023,abs(p.x)));
            } else if h.y<4.5 {c=brass+hue*0.58;}
            else {c=brass+0.16*hue;}
            break;
        }
        t+=h.x*0.91;
    }
    for(var j=0;j<=24;j++){
        let theta=f32(j)*fxTau/48.0;
        let spot=vec3f(0.30*cos(theta),0.077+0.509*sin(theta),-0.093);
        if dot(spot-o,d)<depth+0.004 {
            let sizeFactor=select(0.55,1.35,j%4==0);
            let node=fxBall(o-spot,d,0.0081*sizeFactor);
            if node.y>node.x {
                let n=normalize(o+d*node.x-spot);
                c=fxBrass(n,d,gold)+hue*0.39;
            }
            c+=hue*fxStar(spot-o,d,0.0027*sizeFactor)*0.53;
        }
    }
    for(var k=0;k<2;k++){
        let q=select(moon,orb,k==1);
        let weight=select(1.0-day,day,k==1);
        let tint=select(cold,gold,k==1);
        let sun=fxBall(o-q,d,0.056);
        let axis=fxRay(o-q,d);
        if sun.x<sun.y && sun.x<depth {
            let n=normalize(o+d*sun.x-q);
            let marks=fbm3(n*5.0+vec3f(time*0.47));
            let surface=select(mix(vec3f(0.046,0.117,0.31),vec3f(0.78,0.91,1),smoothstep(-0.17,-0.05,n.x+0.36*n.y)),vec3f(1,0.93,0.51),k==1);
            c=mix(c,surface*(0.72+marks*0.59),weight);
        }
        if dot(q-o,d)<depth+0.057 {
            c+=tint*weight*fxGlow(axis-0.055,0.0043);
            c+=weight*select(cold*0.23,gold*1.05,k==1)*fxStar(q-o,d,0.021);
        }
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let du=0.239*(dpdx(rd)+dpdy(rd));
    return 0.5*(clockScene(ro,normalize(rd-du),time)+clockScene(ro,normalize(rd+du),time));
}
