// A travelling helix of twenty cantilevered treads. Each step has its
// own solid support and two gilded end caps. Birth and decay are continuous.
fn stairPoint(h: f32, time: f32, r: f32) -> vec3f {
    let a=h*7.7-0.46*time-1.17;
    let orbit=fxPolar(a)*r;
    return vec3f(orbit.x,0.015+h*0.666,orbit.y);
}

fn starlit(ro: vec3f, rd: vec3f,time: f32) -> vec3f {
    let gold=vec3f(1.0,0.58,0.19);
    let azure=vec3f(0.23,0.61,1);
    let ledge=vec3f(0.14,0.22,0.48);
    let cloud=vec3f(0.75,0.87,1.0);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var color=fxFloor(ro,rd,vec3f(0.11,0.12,0.40),0.29);
    if floorT>0.0 {
        let floorPos=(ro+rd*floorT).xz;
        let r=length(floorPos);
        let a=atan2(floorPos.y,floorPos.x);
        let pattern=0.5+0.5*sin(16.0*a+2.0*time);
        color+=gold*fxGlow(r-0.304,0.0016)*pattern+azure*0.64*fxGlow(r-0.313,0.0023);
    }
    var last=100.0;
    var haze=vec3f(0);
    let clock=time*1.63;
    for(var j=0;j<20;j++){
        let h=fract((f32(j)+clock)/20.0);
        let s=smoothstep(0,0.14,h)*(1.0-smoothstep(0.85,1.0,h));
        if s<0.004 {continue;}
        let a=h*7.7-0.46*time-1.17;
        let center=stairPoint(h,time,0.242+0.076*(1.0-s));
        let rot=fxRotate(-a);
        let delta=ro-center;
        let rn=rot*delta.xz;
        let dn=rot*rd.xz;
        let q=vec3f(rn.x,delta.y,rn.y);
        let d=vec3f(dn.x,rd.y,dn.y);
        let radius=vec3f(0.104,0.012,0.041)*s;
        let hit=boxRange(q,d,-radius,radius);
        if hit.x<hit.y && hit.x<last {
            let p=(q+hit.x*d)/s;
            let side=abs(p.y)<0.01196;
            let rim=abs(p.x)>0.097;
            let limestone=0.64+0.36*noise3(p*68.0+vec3f(f32(j)));
            let grain=0.5+0.5*cos(p.x*122.0+noise3(p*26.0)*7.2);
            let tint=mix(ledge,cloud,0.72*h+0.21*grain);
            let edge=min(0.104-abs(p.x),0.041-abs(p.z));
            color=tint*limestone*select(0.96,0.53,side);
            let trim=select(abs(edge-0.005),abs(p.y-0.004),side);
            color+=gold*fxGlow(trim,0.0011)*0.57;
            if rim {
                let band=abs(p.y)-0.006;
                color=gold*(0.48+0.31*grain)+0.39*gold*fxGlow(band,0.0012);
            }
            if !side {
                let arrow=abs(abs(p.x)*0.34-p.z-0.014);
                color+=azure*fxGlow(arrow,0.0017)*0.65;
            }
            color+=azure*(1.0-s)*0.47;
            last=hit.x;
        }
        let lamp=stairPoint(h,time,0.242+0.076*(1.0-s)+0.098*s)+vec3f(0,0.036*s,0);
        let ld=fxRay(lamp-ro,rd);
        if dot(lamp-ro,rd)<last+0.01 {
            haze+=gold*s*fxGlow(ld,0.005)*0.84;
            if j%4==0 {
                let finial=lamp+vec3f(0,0.073*s,0);
                let rail=fxTrail(ro,rd,lamp-vec3f(0,0.027*s,0),finial);
                haze+=gold*fxGlow(rail.x,0.002)*s*0.67;
                haze+=cloud*fxStar(finial-ro,rd,0.0038)*s;
            }
        }
    }
    // Luminous railing draped between the long corner posts.
    var prior=vec3f(0.0);
    for(var l=0;l<=80;l++) {
        let h = f32(l)/80.0;
        let s=smoothstep(0,0.14,h)*(1.0-smoothstep(0.85,1.0,h));
        let sag=0.5-0.5*cos(fxTau*(h*5.0-clock/4.0));
        let point=stairPoint(h,time,0.242+0.076*(1.0-s)+0.098*s)+vec3f(0,(0.109-0.042*sag)*s,0);
        if l>0 {
            let seg=fxTrail(ro,rd,prior,point);
            if seg.z<last {
                haze+=gold*fxGlow(seg.x,0.00185)*s*s*(0.38+0.19*sin(23.0*h-time*4.0));
            }
        }
        prior=point;
    }
    // A winged sapphire rides the thermal at the core of the stairwell.
    // Its primaries fan out on the downstroke and fold on the way back up.
    let jewel=vec3f(0,0.329+0.186*sin(0.97*time-1.32),0);
    let ice=vec3f(0.11,0.87,1);
    let az=0.43*sin(time*1.37);
    let wingbeat=sin(5.5*time);
    let line=fxBall(ro-jewel,rd,0.045);
    if line.x<line.y {
        var t=line.x;
        for(var k=0;k<23 && t<line.y && t<last;k++){
            let p=ro+t*rd-jewel;
            let cut=fxFold(fxRotate(2.36*time)*p.xz,6.0);
            let f=(cut.x+abs(p.y)*0.56-0.024)*0.86;
            if f<0.00037 {
                let n2=fxPolar(cut.z*fxTau/6.0-2.36*time);
                let n=normalize(vec3f(n2.x,0.56*sign(p.y),n2.y));
                color=fxBrass(n,rd,ice)+ice*(0.32+smoothstep(0.011,0.015,abs(cut.y)));
                last=t;
                break;
            }
            t+=f;
        }
    }
    if dot(jewel-ro,rd)<last+0.044 {
        haze+=ice*0.43*fxGlow(fxRay(jewel-ro,rd),0.029);
        haze+=cloud*fxStar(jewel-ro,rd,0.0064)*0.54;
    }
    for(var j=0;j<2;j++){
        let flip=select(1.0,-1.0,j==1);
        let facing=fxPolar(az)*flip;
        for(var k=0;k<7;k++){
            let u=f32(k)/6.0;
            let swing=0.23+0.49*wingbeat-0.47*u;
            let feather=0.138-u*0.044;
            let reach=feather*cos(swing)*(1.0-0.13*u);
            let root=jewel+vec3f(facing.x,0.0,facing.y)*0.019+vec3f(0,0.011-u*0.022,0);
            let tip=jewel+vec3f(facing.x*reach,feather*sin(swing)+0.027-0.04*u,facing.y*reach-0.072*u);
            let joint=mix(root,tip,0.54)+vec3f(0,0.027,0);
            var priorFeather=root;
            for(var part=1;part<=4;part++){
                let s=f32(part)*0.25;
                let ink=mix(mix(root,joint,s),mix(joint,tip,s),s);
                let seg=fxTrail(ro,rd,priorFeather,ink);
                let v=s+0.25*(seg.y-1.0);
                let w=0.001+0.0049*sin(3.14159*v);
                if seg.z<last {
                    let shade=mix(ice,cloud,v);
                    if seg.x<w {
                        color=shade*(0.55+0.44*v);
                        last=seg.z;
                    }
                    haze+=mix(ice,gold,v)*fxGlow(seg.x,0.003)*(0.13-0.08*u);
                }
                priorFeather=ink;
            }
        }
    }
    // A column of ascending motes is hidden by the steps in the foreground.
    for(var i=0;i<70;i++) {
        let f=f32(i);
        let seed=hash21(vec2f(f,3.0));
        let h=fract(0.43*time+f*0.618);
        let end=stairPoint(h,time,0.044+0.11*seed);
        let start=end-vec3f(0,0.016*seed,0);
        let z=fxTrail(ro,rd,start,end);
        if z.z<last {haze+=mix(azure,gold,seed)*sin(fxTau*0.5*h)*fxGlow(z.x,0.0017);}
    }
    let axis=fxTrail(ro,rd,vec3f(0,0.055,0),vec3f(0,0.645,0));
    let radius=axis.x;
    if axis.z<last {
        let beam=0.09+0.047*sin(time*3.0+13.0*axis.y);
        haze+=azure*beam*exp(-radius*radius*45.0);
    }
    let base = fxPlane(ro,rd,vec3f(0,1,0),0.036);
    if base>0.0 && base<last {
        let q=fxRotate(0.38*time)*(ro+base*rd).xz;
        let mist=fbm3(vec3f(q*15.0,time*0.26));
        let veil=1.0-smoothstep(0.21,0.37,length(q)+0.082*(mist-0.5));
        color+=vec3f(0.28,0.38,0.82)*pow(mist,2.8)*veil;
    }
    return color+haze;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=(dpdx(rd)+dpdy(rd))*0.235;
    return 0.5*(starlit(ro,normalize(rd-shift),time)+starlit(ro,normalize(rd+shift),time));
}
