const brine=vec3f(0.15,0.85,0.89);
const venom=vec3f(0.58,0.074,0.57);

// Salt accumulates on the ground, the larger facets riding its outer lip.
fn salt(p:vec3f)->vec2f {
    let r=length(p.xz);
    let strand=length(vec2f(r-0.287,p.y*1.26))-0.046;
    let chips=fxFold(p.xz,34.0);
    let seed=hash21(vec2f(chips.z,81.0));
    let pose=fxRotate(1.03*(seed-0.5))*vec2f(chips.x-0.299,p.y-0.036);
    let crystal=max(abs(pose.x)+0.77*abs(chips.y)-0.018,abs(pose.y)-0.024-0.044*seed);
    let cut=pose.y+abs(pose.x)*0.84-0.026-0.044*seed;
    let prism=max(cut,crystal)*0.64;
    if prism<strand*0.74 {return vec2f(prism,1.0);}
    return vec2f(strand*0.74,2.0);
}

fn mist(p:vec3f,t:f32,wave:f32)->vec4f {
    let h=p.y/0.67;
    let pos=fxRotate(-0.53*t+h*1.7)*p.xz;
    let jet=fxFold(pos,4.0);
    let swirl=vec3f(pos.x,p.y-t*0.145,pos.y)*10.0;
    let e=vec2f(noise3(swirl+vec3f(8.2,0.3,1.2)),noise3(swirl.zxy))-0.5;
    let streak=fbm3(2.4*swirl+vec3f(e,0)*1.54);
    let dist=length(jet.xy-vec2f(0.156*(1.0-h),0)+e*0.118);
    let shape=exp(-dist*dist*(127.0+124.0*h))*(1.0-smoothstep(0.26,0.33,length(p.xz)));
    let body=shape*smoothstep(0.21,0.78,streak)*smoothstep(0.0,0.074,h)*(1.0-smoothstep(0.58,1.0,h));
    let m=p.y-wave+0.14*(streak-0.5);
    let remnant=body*(0.28+0.72*smoothstep(-0.016,0.051,m));
    let dye=mix(brine,venom,smoothstep(0.0,0.08,m));
    let burn=exp(-55.0*abs(m));
    return vec4f((dye+burn*vec3f(0.76,0.69,0.58))*remnant,remnant)*19.0;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=0.5+0.5*sin(time*1.68);
    let wave=0.028+0.552*phase;
    var color=fxFloor(ro,rd,brine*0.14,0.39);
    var depth=9.0;
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0);
    if ground>0.0 {
        depth=ground;
        let p=(ro+rd*ground).xz;
        let radius=length(p);
        let motif=fxFold(fxRotate(0.29*time)*p,5);
        let line=abs(abs(motif.x-0.143)*0.61+abs(motif.y)-0.042);
        let grains=noise3(vec3f(p*347.0,1.4));
        color+=brine*(fxGlow(radius-0.247,0.0032)+0.81*fxGlow(line,0.0018));
        color+=vec3f(0.91,0.81,0.74)*smoothstep(0.70,0.91,grains)*exp(-17.0*abs(radius-0.287));
    }
    let range=boxRange(ro,rd,vec3f(-0.37,0,-0.37),vec3f(0.37,0.124,0.37));
    var k=range.x;
    for(var i=0;i<79 && k<min(range.y,depth);i++){
        let p=ro+rd*k;
        let f=salt(p);
        if f.x<0.00053 {
            depth=k;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*salt(p+e.xyy).x+e.yyx*salt(p+e.yyx).x
                  +e.yxy*salt(p+e.yxy).x+e.xxx*salt(p+e.xxx).x);
            let base=0.32+0.64*max(dot(n,normalize(vec3f(-0.5,0.73,0.63))),0.0);
            let grain=0.59+0.59*noise3(p*204.0);
            let pearly=vec3f(0.82,0.94,0.95);
            color=pearly*base*select(0.88,grain,f.y>1.5);
            color+=brine*max(dot(n,normalize(vec3f(0,0.27,0)-p)),0.0)*0.38;
            color+=brine*0.19*exp(-34.0*abs(p.y-0.042));
            break;
        }
        k+=f.x*0.83;
    }
    let cloud=boxRange(ro,rd,vec3f(-0.34,0,-0.34),vec3f(0.34,0.68,0.34));
    let span=min(depth,cloud.y)-cloud.x;
    if span>0 {
        let ds=span/90.0;
        var trans=1.0;
        var fog=vec3f(0.0);
        for(var i=0;i<90;i++){
            let p=ro+rd*(cloud.x+ds*(f32(i)+0.5));
            let v=mist(p,time,wave);
            let absorb=exp(-v.w*ds);
            fog+=trans*v.xyz*ds;
            trans*=absorb;
        }
        color=trans*color+fog;
    }
    // A luminous, scalloped edge marks the receding vapor.
    for(var i=0;i<61;i++){
        let a=f32(i)*fxTau/61.0;
        let b=a+fxTau/61.0;
        let u=fxPolar(a)*(0.212+0.024*cos(4.0*a+time*2.0));
        let v=fxPolar(b)*(0.212+0.024*cos(4.0*b+time*2.0));
        let p=vec3f(u.x,wave+0.019*sin(6.0*a+time*3.0),u.y);
        let q=vec3f(v.x,wave+0.019*sin(6.0*b+time*3.0),v.y);
        let ring=fxTrail(ro,rd,p,q);
        if ring.z<depth {
            let intensity=0.35+0.27*sin(a*3.0+time*4.2);
            color+=vec3f(0.73,0.96,1.0)*intensity*fxGlow(ring.x,0.0034);
        }
    }
    for(var j=0;j<73;j++){
        let f=f32(j);
        let age=fract(time*0.58+hash21(vec2f(f,7.3)));
        let pos=fxPolar(f*2.389+age*1.06);
        let radius=0.283-0.09*age;
        let delta=vec3f(pos.x*radius,0.043+age*(0.24+0.34*hash21(vec2f(f,0.8))),pos.y*radius)-ro;
        if dot(delta,rd)<depth {
            let tint=mix(brine,vec3f(0.97,0.84,0.45),age);
            color+=tint*fxStar(delta,rd,0.0028)*sin(3.14159*age);
        }
    }
    return color;
}
