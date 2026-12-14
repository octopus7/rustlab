const green=vec3f(0.021,0.69,0.49);
const gold=vec3f(1.0,0.612,0.105);
const pale=vec3f(0.71,0.97,0.86);

fn path(a:f32,t:f32)->vec3f {
    let x=0.102*(sin(a)+2.0*sin(2.0*a));
    let y=0.102*(cos(a)-2.0*cos(2.0*a));
    let z=(0.061+0.026*sin(t*2.46))*sin(3.0*a);
    return vec3f(x,y,z);
}

fn weave(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let tilt=fxRotate(0.58*sin(t*1.37));
    let spin=fxRotate(0.19*sin(t*1.61));
    let a=tilt*ro.xz;
    let b=tilt*rd.xz;
    let o=vec3f(spin*vec2f(a.x,ro.y-0.363),a.y);
    let d=vec3f(spin*vec2f(b.x,rd.y),b.y);
    var col=fxFloor(ro,rd,green*0.14,0.29);
    var depth=6.0;
    var closest=vec3f(0);
    var angle=0.0;
    var last=path(0.0,t);
    var tangent=vec3f(1,0,0);
    let radius=0.028;
    for(var j=1;j<=112;j++){
        let theta=f32(j)*fxTau/112.0;
        let p=path(theta,t);
        let line=fxTrail(o,d,last,p);
        if line.x<radius {
            let vector=p-last;
            let slope=normalize(vector);
            let dotD=dot(d,slope);
            let factor=sqrt(max(0.0001,1.0-dotD*dotD));
            let near=line.z-sqrt(max(0.0,radius*radius-line.x*line.x))/factor;
            let u=clamp(dot(o+d*near-last,vector)/dot(vector,vector),0.0,1.0);
            let pos=last+vector*u;
            let sphere=fxBall(o-pos,d,radius);
            if sphere.y>sphere.x && sphere.x<depth {
                depth=sphere.x;
                closest=pos;
                tangent=slope;
                angle=(f32(j)-1.0+u)*fxTau/112.0;
            }
        }
        last=p;
    }
    let phase=0.94*t-0.963;
    if depth<5.0 {
        let normal=o+d*depth-closest;
        tangent=normalize(path(angle+0.002,t)-path(angle-0.002,t));
        let n=normalize(normal-tangent*dot(tangent,normal));
        let side=normalize(cross(tangent,vec3f(0,0,1)));
        let up=cross(tangent,side);
        let q=atan2(dot(n,up),dot(n,side));
        let stripe=abs(cos(3.0*q+angle*17.0));
        let band=abs(sin(12.0*angle));
        let tint=select(green,gold,stripe<0.26 || band<0.101);
        let shine=pow(0.5+0.5*cos(angle-phase),21.0);
        col=fxBrass(n,d,tint)+tint*0.21;
        col+=pale*shine*0.44;
        col+=gold*fxGlow(band-0.16,0.034)*0.36;
    }
    let orb=path(phase,t);
    let hit=fxBall(o-orb,d,0.043);
    if hit.y>hit.x && hit.x<depth {
        depth=hit.x;
        let n=normalize(o+d*depth-orb);
        col=pale*0.57+fxBrass(n,d,pale);
    }
    if dot(orb-o,d)<depth+0.045 {col+=gold*fxStar(orb-o,d,0.0089);}
    for(var j=0;j<54;j++){
        let f=f32(j);
        let u=fract(f*0.6174+t*0.76);
        let theta=phase-1.71*u;
        let v=fxPolar(1.93*f+1.86*u);
        let p=path(theta,t)+vec3f(v*0.091*u,0.066*sin(f*2.41));
        if dot(p-o,d)<depth {col+=mix(gold,green,u)*fxGlow(fxRay(p-o,d),0.0032)*(1.0-u);}
    }
    let k=fxPlane(o,d,vec3f(0,0,1),0.0);
    if k>0.0 && k<depth {
        let q=(o+d*k).xy;
        let f=fxFold(fxRotate(-t*0.42)*q,12.0);
        let r=length(q);
        let ring=abs(abs(r-0.193)-0.011);
        let mark=abs(abs(f.x-0.194)*0.42+abs(f.y)-0.012);
        col+=gold*fxGlow(min(ring,mark),0.0019)*0.63;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(weave(ro,normalize(rd+v),time)+weave(ro,normalize(rd-v),time));
}
