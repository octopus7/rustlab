fn opus(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let o=ro-vec3f(0,0.322,0);
    let gold=vec3f(1.0,0.569,0.112);
    let light=vec3f(1.0,0.892,0.556);
    let aqua=vec3f(0.11,0.727,1.0);
    let ruby=vec3f(0.98,0.062,0.248);
    let phase=0.5+0.5*sin(t*1.89-2.27);
    let tilt=1.0-phase;
    var c=fxFloor(ro,rd,gold*0.137,0.413);
    let range=fxBall(o,rd,0.071);
    var cut=7.0;
    if range.y>range.x {
        cut=range.x;
        let n=normalize(o+rd*cut);
        let tint=mix(ruby,aqua,phase);
        c=fxBrass(n,rd,tint)*0.61+tint*0.44;
        c+=light*fxGlow(fbm3(n*1.91+t*0.61)-0.49,0.021)*0.53;
    }
    for(var j=0;j<4;j++) {
        let f=f32(j);
        let normal=normalize(vec3f(tilt*1.11*cos(t+2.19*f),0.21+tilt*sin(t+1.6*f),0.81));
        let plane=fxPlane(o,rd,normal,0.0);
        if plane<0.0 || plane>cut {continue;}
        let p=o+rd*plane;
        let u=normalize(cross(normal,vec3f(0,1,0)));
        let v=cross(u,normal);
        let q=vec2f(dot(p,u),dot(p,v));
        let r=length(q);
        let a=atan2(q.y,q.x);
        if j==0 {
            let halo=fxGlow(r-0.321,0.0027)+fxGlow(r-0.341,0.0015);
            let marks=fxFold(fxRotate(-t*0.41)*q,48.0);
            let tick=abs(marks.x-0.331)+1.31*abs(marks.y)-0.0064;
            c+=gold*halo*0.81+light*fxGlow(tick,0.0013)*0.69;
        } else if j==1 {
            let rot=fxRotate(1.570796+0.71*tilt)*q;
            let tri=fxFold(rot,3.0);
            c+=gold*(fxGlow(tri.x-0.156,0.00271)+fxGlow(tri.x-0.145,0.00132)*0.58);
        } else if j==2 {
            let box=fxFold(fxRotate(0.785398+1.31*tilt)*q,4.0);
            c+=aqua*fxGlow(box.x-0.104,0.0026);
            c+=aqua*fxGlow(r-0.146,0.00141)*0.63;
        } else {
            c+=ruby*fxGlow(r-0.101,0.0031);
            c+=light*fxGlow(r-0.093,0.00173)*(0.69+0.29*cos(19.0*a+t*2.71));
        }
    }
    for(var j=0;j<3;j++){
        let normal=normalize(vec3f(tilt*1.11*cos(t+2.19),0.21+tilt*sin(t+1.6),0.81));
        let u=normalize(cross(normal,vec3f(0,1,0)));
        let v=cross(u,normal);
        let a0=f32(j)*fxTau/3.0-0.523599-0.71*tilt;
        let p0=(u*cos(a0)+v*sin(a0))*0.312;
        let a1=a0+fxTau/3.0;
        let p1=(u*cos(a1)+v*sin(a1))*0.312;
        let ray=fxTrail(o,rd,p0,p1);
        if ray.z<cut {c+=light*fxGlow(ray.x,0.0017)*0.45;}
        c+=gold*fxStar(p0-o,rd,0.0041);
    }
    for(var i=0;i<84;i++) {
        let f=f32(i);
        let seed=hash21(vec2f(11.41*f,5.28));
        let angle=fxTau*f/84.0+t*0.49;
        let q=vec3f(fxPolar(angle)*(0.373+0.019*sin(4.0*angle+t)),0.131*cos(3.0*angle+2.46*t));
        let delta=q-o;
        let pulse=0.5+0.5*cos(5.0*angle+3.4*t);
        c+=mix(gold,ruby,seed)*fxStar(delta,rd,0.00142+0.00137*pulse)*pulse;
    }
    let dist=fxRay(-o,rd);
    c+=aqua*fxGlow(dist,0.086)*0.26+light*fxStar(-o,rd,0.0097)*phase;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.231;
    return 0.5*(opus(ro,normalize(rd+delta),time)+opus(ro,normalize(rd-delta),time));
}
