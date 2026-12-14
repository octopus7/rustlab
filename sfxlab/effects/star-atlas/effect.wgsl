// The figure coordinates are front-hemisphere landmarks. Each successive
// pair is traced by the moving guide star and joined by an illuminated line.
fn figure(idx:i32,signIndex:i32)->vec2f {
    let hare=array<vec2f,21>(
        vec2f(-0.76,0.07),vec2f(-0.63,0.22),vec2f(-0.36,0.30),
        vec2f(-0.39,0.75),vec2f(-0.26,0.86),vec2f(-0.19,0.32),
        vec2f(0.16,0.76),vec2f(0.24,0.67),vec2f(-0.07,0.12),
        vec2f(0.29,0.17),vec2f(0.55,0.04),vec2f(0.76,0.04),
        vec2f(0.79,-0.09),vec2f(0.63,-0.16),vec2f(0.58,-0.39),
        vec2f(0.42,-0.53),vec2f(0.03,-0.50),vec2f(0.16,-0.37),
        vec2f(-0.46,-0.46),vec2f(-0.26,-0.10),vec2f(-0.76,0.07));
    let swan=array<vec2f,21>(
        vec2f(-0.83,0.38),vec2f(-0.59,0.55),vec2f(-0.39,0.54),
        vec2f(-0.26,0.31),vec2f(-0.38,0.03),vec2f(-0.23,-0.14),
        vec2f(0.01,0.02),vec2f(0.32,0.53),vec2f(0.66,0.59),
        vec2f(0.35,0.22),vec2f(0.79,0.34),vec2f(0.51,0.01),
        vec2f(0.84,0.03),vec2f(0.57,-0.23),vec2f(0.29,-0.39),
        vec2f(-0.23,-0.44),vec2f(-0.49,-0.28),vec2f(-0.55,-0.03),
        vec2f(-0.44,0.27),vec2f(-0.56,0.39),vec2f(-0.83,0.38));
    let dolphin=array<vec2f,21>(
        vec2f(-0.85,0.01),vec2f(-0.65,0.16),vec2f(-0.54,0.36),
        vec2f(-0.26,0.48),vec2f(0.03,0.49),vec2f(0.30,0.69),
        vec2f(0.24,0.41),vec2f(0.43,0.33),vec2f(0.62,0.01),
        vec2f(0.67,-0.27),vec2f(0.89,-0.34),vec2f(0.72,-0.44),
        vec2f(0.56,-0.40),vec2f(0.39,-0.62),vec2f(0.46,-0.29),
        vec2f(0.15,-0.04),vec2f(-0.09,0.04),vec2f(-0.01,-0.21),
        vec2f(-0.36,0.01),vec2f(-0.62,-0.06),vec2f(-0.85,0.01));
    if signIndex==0 {return hare[idx];}
    if signIndex==1 {return swan[idx];}
    return dolphin[idx];
}

fn starOnGlobe(p:vec2f)->vec3f {
    let xy=p*0.272;
    return vec3f(xy,sqrt(max(0.0,0.303*0.303-dot(xy,xy))));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let eye=ro-fxCenter;
    let yaw=fxRotate(0.21*sin(time*0.93));
    let a=yaw*eye.xz;
    let b=yaw*rd.xz;
    let tilt=fxRotate(0.21+0.09*cos(time*1.4));
    let o=vec3f(a.x,tilt*vec2f(eye.y,a.y));
    let d=vec3f(b.x,tilt*vec2f(rd.y,b.y));
    let red=vec3f(1.0,0.47,0.12);
    let gold=vec3f(1.0,0.73,0.31);
    let blue=vec3f(0.12,0.41,1.0);
    let cyan=vec3f(0.25,0.84,1);
    let period=time/3.9;
    let signIndex=i32(floor(period))%3;
    let phase=fract(period);
    let dist=fxRay(o,d);
    var c=studio(rd)+blue*fxGlow(dist-0.30,0.0042)*0.66;
    let sphere=fxBall(o,d,0.30);
    if sphere.x<sphere.y {
        let n=normalize(o+d*sphere.x);
        let spin=fxRotate(time*0.156)*n.xz;
        let shell=vec3f(spin.x,n.y,spin.y);
        let mist=fbm3(shell*4.2+vec3f(0,0,time*0.19));
        let angle=atan2(spin.y,spin.x);
        let lat=asin(clamp(n.y,-1.0,1.0));
        let grid=min(abs(sin(12*angle)),abs(sin(lat*12.0)));
        c+=vec3f(0.092,0.16,0.41)*pow(mist,1.55);
        c+=blue*(0.081*fxGlow(grid,0.051)+0.11*pow(1.0-abs(dot(n,d)),2.0));
    }
    for(var i=0;i<2;i++){
        let z=select(1.0,-1.0,i==0);
        let normal=normalize(vec3f(0.37*z,0.87,0.31+0.13*sin(time)));
        let x=normalize(cross(normal,vec3f(0,0,1)));
        let t=fxPlane(o,d,normal,0.0);
        if t>0 {
            let p=o+d*t;
            let q=vec2f(dot(p,x),dot(p,cross(normal,x)));
            let ring=length(q)-0.356;
            let tick=fxFold(fxRotate(z*0.41*time)*q,48.0);
            let power=select(0.74,0.16,dist<0.30);
            let line=length(vec2f(tick.y,max(abs(ring)-0.009,0.0)));
            c+=mix(gold,red,0.32)*power*(fxGlow(ring,0.0017)+fxGlow(line,0.0013));
        }
    }
    for(var j=0;j<110;j++){
        let f=f32(j);
        let n=hash21(vec2f(f,0.6));
        let theta=f*2.4+0.14*time;
        let v=fxPolar(theta)*sqrt(n)*0.295;
        let p=starOnGlobe(v/0.283);
        c+=cyan*fxStar(p-o,d,0.0018)*(0.193+0.16*cos(time*2.0+f));
    }
    let fade=1.0-smoothstep(0.881,1.0,phase);
    let progress=clamp(phase*2.18,0,1)*20;
    var prior=starOnGlobe(figure(0,signIndex));
    for(var j=1;j<=20;j++){
        let age=progress-f32(j-1);
        let point=starOnGlobe(figure(j,signIndex));
        if age>0.0 {
            let tip=mix(prior,point,min(age,1.0));
            let link=fxTrail(o,d,prior,tip);
            let glow=0.7+0.3*cos(f32(j)*2.1-time*3.0);
            c+=gold*fxGlow(link.x,0.0022)*fade*0.81;
            c+=mix(gold,vec3f(1),glow)*fxStar(tip-o,d,mix(0.00368,0.0086,1.0-smoothstep(0.6,1.0,age)))*fade*(0.33+glow);
        }
        prior=point;
    }
    return c;
}
