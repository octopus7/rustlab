// Intersect a ray with the six sides and two faces of a regular hex prism.
fn slabPair(o:vec3f,d:vec3f,axis:vec3f,extent:f32)->vec2f {
    let value=dot(o,axis);
    let rate=dot(d,axis);
    if abs(rate)<0.000001 {
        return select(vec2f(1,-1),vec2f(-9,9),abs(value)<extent);
    }
    let a=(-value-extent)/rate;
    let b=(extent-value)/rate;
    return vec2f(min(a,b),max(a,b));
}

fn fieldSpace(p:vec3f,angle:f32,flip:f32)->vec3f {
    let xz=fxRotate(angle)*p.xz;
    let xy=fxRotate(flip)*vec2f(xz.x,p.y);
    return vec3f(xy,xz.y);
}

fn gravityPulse(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let te=fract((time+0.1)/3.85)*3.85;
    let blue=vec3f(0.17,0.83,1);
    let rose=vec3f(0.86,0.17,1);
    let gold=vec3f(1.0,0.58,0.13);
    let pitch=0.073;
    let root=0.8660254;
    let w=pitch*0.471;
    let floorDepth=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var c=fxFloor(ro,rd,vec3f(0.047,0.055,0.19),0.4);
    if floorDepth>0 {
        let p=(ro+rd*floorDepth).xz;
        let rad=length(p);
        let wave=fxGlow(rad-0.231*te,0.017)*(1-smoothstep(0.29,0.38,rad));
        c+=blue*(wave+0.37*fxGlow(rad-0.352,0.003));
        let cell=fxFold(p,24);
        c+=rose*fxGlow(abs(length(cell.xy-vec2f(0.348,0))-0.014),0.002)*0.36;
    }
    var depth=8.0;
    for(var j=-4;j<=4;j++){
        for(var i=max(-4,-4-j);i<=min(4,4-j);i++){
            let g=vec2f(f32(i),f32(j));
            let xy=vec2f(g.x+0.5*g.y,g.y*root)*pitch;
            let distance=length(xy);
            let n=hash21(g+vec2f(11.74));
            let delay=distance*4.72;
            let age=te-delay;
            let travel=clamp(age*0.49,0.0,1.0);
            let arc=4.0*travel*(1.0-travel);
            let h=0.027+arc*(0.525-1.18*distance+0.072*n);
            let axis=atan2(xy.y,xy.x+0.000001);
            let spin=smoothstep(0.20,0.76,travel);
            let angle=0.19*sin(time)+arc*0.29;
            let spot=fxRotate(angle)*xy*(1.0+0.23*arc);
            let p=vec3f(spot.x,h,spot.y);
            let v=ro-p;
            if fxRay(v,rd)>0.048 {continue;}
            let o=fieldSpace(v,-angle,fxTau*spin);
            let d=fieldSpace(rd,-angle,fxTau*spin);
            let planes=vec3f(0.5,0,root);
            let inset=0.014;
            let u=slabPair(o,d,vec3f(1,0,0),w);
            let a=slabPair(o,d,planes,w);
            let b=slabPair(o,d,vec3f(-0.5,0,root),w);
            let cap=slabPair(o,d,vec3f(0,1,0),inset);
            let near=max(max(u.x,a.x),max(b.x,cap.x));
            let far=min(min(u.y,a.y),min(b.y,cap.y));
            if near>far || near>=depth {continue;}
            depth=near;
            let q=o+near*d;
            let hex=max(abs(q.x),abs(q.z)*root+abs(q.x)*0.5);
            let idx=fxFold(q.xz,6.0);
            let base=mix(vec3f(0.056,0.064,0.17),vec3f(0.26,0.25,0.39),n);
            let shine=0.76+0.4*noise3(q*205.0+vec3f(g,0));
            let energy=mix(rose,blue,0.5+0.5*cos(axis*3.0+travel*fxTau));
            let flash=exp(-6*abs(age-2.03))+exp(-7*abs(age));
            let edge=0.37+arc*0.67+flash;
            c=base*shine;
            if near==cap.x {
                let rim=fxGlow(hex-w+0.0034,0.0011);
                let rune=abs(length(q.xz)-0.013);
                c+=energy*(rim+fxGlow(rune,0.0018)*arc)*edge;
                if idx.x<0.009 && abs(idx.y)<0.0016 {c+=gold*edge;}
                c+=gold*fxGlow(w-hex,0.0012)*0.5;
            } else {
                c*=select(0.36,0.7,near==u.x);
                c+=energy*edge*fxGlow(q.y,0.0024);
                c+=gold*fxGlow(inset-abs(q.y),0.001)*0.48;
            }
        }
    }
    for(var ii=0;ii<6;ii++){
        let age=te-0.073*4.72;
        let travel=clamp(age*0.49,0.0,1.0);
        let arc=4.0*travel*(1.0-travel);
        let spot=fxPolar(0.19*sin(time)+arc*0.29+f32(ii)*fxTau/6.0)*0.073*(1.0+0.23*arc);
        let start=vec3f(spot.x,0.0,spot.y);
        let line=fxTrail(ro,rd,start,start+vec3f(0,arc*0.445,0));
        if line.z<depth {
            let core=fxGlow(line.x,0.003)+0.35*fxGlow(line.x,0.018);
            c+=mix(blue,rose,f32(ii%2))*core*arc*(0.45+0.29*cos(time*12.0-11*line.y));
        }
    }
    for(var k=0;k<49;k++){
        let g=f32(k);
        let seed=hash21(vec2f(g,3.19));
        let loc=fxPolar(g*2.399+time*0.18)*(0.14+0.164*seed);
        let f=fract(time*0.72+seed*5.0);
        let p=vec3f(loc.x,0.012+f*0.481,loc.y);
        let r=fxTrail(ro,rd,p,p+vec3f(0,0.036*seed,0));
        if r.z<depth {c+=mix(blue,rose,seed)*fxGlow(r.x,0.0019)*(1-r.y)*sin(f*3.1416);}
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let du=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(gravityPulse(ro,normalize(rd+du),time)+gravityPulse(ro,normalize(rd-du),time));
}
