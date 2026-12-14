fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn marker(p: vec3f) -> vec2f {
    let q=vec3f(p.x,max(0.0,p.y-0.17),p.z);
    let side=length(q.xy)-0.116;
    let slab=max(max(side,abs(p.z)-0.032),0.029-p.y)-0.004;
    let edge=max(abs(side+0.013)-0.007,abs(p.z)-0.038);
    let face=max(abs(p.x)-0.018,abs(p.y-0.186)-0.068);
    let crossbar=max(abs(p.x)-0.056,abs(p.y-0.207)-0.016);
    let cross0=max(min(face,crossbar),abs(p.z)-0.042);
    let base=fxBox(p-vec3f(0,0.024,0),vec3f(0.134,0.02,0.073))-0.005;
    var h=vec2f(min(base,slab),1);
    h=unite(h,vec2f(max(edge,0.041-p.y),2));
    return unite(h,vec2f(cross0,3));
}

fn cemetery(p: vec3f, time: f32) -> vec2f {
    var hit=vec2f(1,0);
    for(var i=0;i<3;i++){
        let id=f32(i);
        let signX=id-1.0;
        let side=abs(signX);
        let scale=1.0-0.28*side;
        let rise=0.064*(0.5+0.5*cos(time*2.69+id*1.49))*side;
        let center=vec3f(0.246*signX,-rise,-0.126*side+0.064);
        let a=fxRotate(signX*-0.33)*(p-center).xz;
        let b=fxRotate(signX*0.14)*vec2f(a.x,p.y+rise);
        let h=marker(vec3f(b,a.y)/scale);
        hit=unite(hit,vec2f(h.x*scale,h.y));
    }
    let grave=length(vec3f(p.x*0.91,(p.y+0.023)*2.61,p.z-0.148))-0.122;
    hit=unite(hit,vec2f(grave*0.37,4));
    // Wrought iron follows the cemetery's rear arc.
    let phi=atan2(p.x,-p.z);
    let r=length(p.xz);
    let side=fxFold(vec2f(-p.z,p.x),29.0);
    let height=0.208+0.042*cos(2.69*side.z);
    let shaft=length(vec2f(side.x-0.364,side.y))-0.007;
    let finial=length(vec2f(side.x-0.364,side.y))+0.39*abs(p.y-height)-0.017;
    let staves=min(max(shaft,p.y-height),finial);
    let rail=length(vec2f(r-0.364,abs(p.y-0.102)-0.045))-0.008;
    let fence=max(min(rail,staves),(abs(phi)-1.431)*0.23);
    return unite(hit,vec2f(fence,5));
}

fn vigil(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let cold=vec3f(0.158,0.872,1.14);
    let blue=vec3f(0.091,0.119,0.529);
    let span=boxRange(ro,rd,vec3f(-0.42,0,-0.401),vec3f(0.42,0.734,0.411));
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var depth=select(10.0,floorT,floorT>0.0);
    var color=fxFloor(ro,rd,blue*0.31,0.298);
    var t=span.x;
    for(var k=0;k<108 && t<min(depth,span.y);k++){
        let p=ro+rd*t;
        let h=cemetery(p,time);
        if h.x<0.00048 {
            depth=t;
            let e=vec2f(0.00073,-0.00073);
            let n=normalize(e.xyy*cemetery(p+e.xyy,time).x+e.yyx*cemetery(p+e.yyx,time).x
                +e.yxy*cemetery(p+e.yxy,time).x+e.xxx*cemetery(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.64,0.81,0.44))));
            let chip=noise3(p*158.0);
            let grain=fbm3(p*49.0+vec3f(chip*0.47));
            let fissure=fxGlow(grain-0.53,0.02);
            let stain=mix(vec3f(0.218,0.241,0.353),vec3f(0.39,0.47,0.51),grain);
            color=stain*(0.26+0.68*key)*(0.53+0.54*chip)*(1.0-0.23*fissure);
            if h.y==2 {color+=vec3f(0.174,0.173,0.226)*grain;}
            if h.y==3 {
                color=fxBrass(n,rd,vec3f(0.52,0.41,0.27))+cold*(0.25+0.39*grain);
                color+=cold*fxGlow(length(p.xy-vec2f(0,0.207))-0.011,0.0014);
            }
            if h.y==4 {color=vec3f(0.12,0.081,0.116)*(0.172+0.87*grain);}
            if h.y==5 {color=fxBrass(n,rd,vec3f(0.061,0.077,0.123))*0.71;}
            let light=exp(-6.0*length(p-vec3f(0.024,0.279,0)));
            color+=cold*light*(0.117+0.57*max(0.0,n.y));
            if h.y==1 && abs(p.x)<0.094 && p.y>0.064 && p.y<0.109 {
                let part=abs(fract(p.x*43.0+0.5)-0.5)/43.0;
                let mark=part+0.57*abs(p.y-0.087);
                color+=cold*fxGlow(mark-0.008,0.0016);
            }
            break;
        }
        t+=h.x*0.78;
    }
    // A folded spectre rises from the central stone and tears into smoke.
    let extent=min(span.y,depth)-span.x;
    if extent>0.0 {
        let ds=extent/81.0;
        let lift=0.051*cos(time*2.67);
        var visibility=1.0;
        var fog=vec3f(0);
        let head=vec3f(0.092*sin(time*1.73),0.486+lift,0.044);
        for(var j=0;j<81;j++){
            let p=ro+rd*(span.x+(f32(j)+0.5)*ds);
            let q=p-head;
            let drift=fbm3(12.0*p-vec3f(0.41*time,time*2.63,0.31*time));
            let floorFog=exp(-25.0*p.y)*(1.0-smoothstep(0.19,0.391,length(p.xz)));
            fog+=ds*visibility*cold*floorFog*smoothstep(0.31,0.81,drift)*5.08;
            if q.y>0.194 || q.y< -0.39 {continue;}
            let u=clamp(-q.y/0.359,0,1);
            let v=q.xz+vec2f(0.073*sin(-13.6*q.y+time*2.9),0.042*cos(12.3*q.y+time))*u;
            let r=length(v);
            let angle=atan2(v.y,v.x);
            let folds=sin(7.0*angle+q.y*13.0-time*1.67);
            let w=length(vec2f(r,max(0.0,q.y)*0.93))-0.106-u*(0.043+0.029*folds);
            let profile=w+0.074*(drift-0.5)*(u+0.27);
            let attenuation=(1.0-smoothstep(0.108,0.19,q.y))*(1.0-smoothstep(0.196,0.302,r))*(1.0-smoothstep(0.292,0.397,length(p.xz)));
            let opacity=(1.0-smoothstep(0.39,0.949,u+0.39*folds*u))*attenuation;
            let eyes=length(vec3f(abs(q.x)-0.042,q.y*0.69-0.007,q.z-0.083))-0.023;
            let mouth=length(vec3f(q.x*1.03,(q.y+0.059)*0.64,q.z-0.093))-0.022;
            let mask=smoothstep(-0.002,0.009,min(eyes,mouth));
            let robe=fxGlow(profile,0.0093)*opacity*mask;
            let fill=(1.0-smoothstep(-0.09,0.014,w))*opacity*mask;
            let glow=mix(blue,cold,clamp(0.68+0.68*q.y+0.3*drift,0,1));
            fog+=ds*visibility*glow*(robe*10.8+fill*2.82);
            visibility*=exp(-ds*(10.1*fill+71.0*(1.0-mask)*(1.0-smoothstep(0.002,0.014,w))));
        }
        color=color*visibility+fog;
    }
    // Fireflies rise from the fresh earth with faint comet tails.
    for(var k=0;k<53;k++){
        let id=f32(k);
        let age=fract(time*0.24+id*0.618);
        let r=0.201+0.182*hash21(vec2f(7.1,id));
        let orbit=fxPolar(id*1.661+age*1.94)*r;
        let delta=vec3f(orbit.x,0.017+0.564*age,orbit.y)-ro;
        if dot(delta,rd)<depth {
            let line=fxTrail(ro,rd,delta+ro,delta+ro-vec3f(0,0.017,0));
            let glow=0.71*fxStar(delta,rd,0.0018)+0.32*fxGlow(line.x,0.0013)*(1.0-line.y);
            let hue=0.47+0.41*sin(id*6.14);
            color+=mix(cold,vec3f(0.637,1.1,0.29),hue)*glow*sin(3.141593*age);
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(vigil(ro,normalize(rd+e),time)+vigil(ro,normalize(rd-e),time));
}
