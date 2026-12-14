fn faceSpace(p: vec3f, t: f32) -> vec3f {
    let mirror = sign(p.x);
    let q = vec3f(0.253-abs(p.x),p.y-0.32-0.018*sin(1.82*t+mirror),p.z);
    let yaw=fxRotate(-1.06+0.16*sin(t+mirror));
    let a=yaw*vec2f(q.z,q.x);
    let nod=fxRotate(0.095*sin(t*2.2+mirror));
    return vec3f(a.y,nod*vec2f(q.y,a.x));
}

fn forehead(side: f32, t: f32) -> vec3f {
    let nod=fxRotate(-0.095*sin(t*2.2+side));
    let yaw=fxRotate(1.06-0.16*sin(t+side));
    let back=nod*vec2f(0.092,0.131);
    let pair=yaw*vec2f(back.y,0);
    return vec3f(side*(0.253-pair.y),0.32+0.018*sin(1.82*t+side)+back.x,pair.x);
}

fn bust(p: vec3f, radii: vec3f) -> f32 {
    let q=p/radii;
    return (length(q)-1.0)*min(radii.x,min(radii.y,radii.z));
}

fn carve(a: f32,b: f32,k: f32) -> f32 {
    let s=max(0.0,k-abs(a-b));
    return min(a,b)-0.25*s*s/k;
}

fn sculpture(pos: vec3f, t: f32) -> vec2f {
    let q = faceSpace(pos,t);
    let p = vec3f(abs(q.x),q.y,q.z);
    let skull=bust(p-vec3f(0,0.069,-0.016),vec3f(0.124,0.145,0.134));
    let jaw=bust(p-vec3f(0,-0.027,0.039),vec3f(0.093,0.105,0.088));
    let chin=bust(p-vec3f(0,-0.105,0.084),vec3f(0.047,0.034,0.042));
    var shape=carve(carve(skull,jaw,0.039),chin,0.02);
    let bridge=fxRod(p,vec3f(0,0.054,0.108),vec3f(0,-0.008,0.154))-0.016;
    shape=carve(shape,bridge,0.021);
    let cheek=bust(p-vec3f(0.062,-0.008,0.073),vec3f(0.040,0.044,0.046));
    shape=carve(shape,cheek,0.024);
    let mouth=bust(vec3f(p.x,p.y+0.059-0.0016*cos(121.0*p.x),p.z-0.116),vec3f(0.038,0.010,0.013));
    shape=carve(shape,mouth,0.013);
    let arch=bust(p-vec3f(0.047,0.029,0.123),vec3f(0.045,0.025,0.038));
    shape=-carve(-shape,arch,0.011);
    let neck=bust(p-vec3f(0,-0.15,-0.015),vec3f(0.067,0.175,0.075));
    let breast=bust(p-vec3f(0,-0.261,-0.022),vec3f(0.158,0.072,0.109));
    shape=carve(shape,carve(neck,breast,0.043),0.023);
    shape=max(shape,-q.y-0.267);
    let eye=bust(p-vec3f(0.046,0.032,0.103),vec3f(0.030,0.009,0.013));
    let ear=length(vec2f(length(p.yz-vec2f(0.008,-0.008))-0.039,p.x-0.114))-0.010;
    let collar=length(vec2f(length(p.xz-vec2f(0,-0.013))-0.082,p.y+0.199))-0.009;
    let seal=length(p-vec3f(0,0.092,0.121))-0.021;
    var h=vec2f(shape,1);
    if min(ear,collar)<h.x {h=vec2f(min(ear,collar),2);}
    if min(eye,seal)<h.x {h=vec2f(min(eye,seal),3);}
    return h;
}

fn linkRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let left=vec3f(0.14,0.87,1.0);
    let right=vec3f(0.97,0.41,0.24);
    let span=boxRange(ro,rd,vec3f(-0.48,0.001,-0.21),vec3f(0.48,0.612,0.21));
    var t=span.x;
    var depth=8.0;
    var result=fxFloor(ro,rd,vec3f(0.14,0.07,0.19),0.397);
    for(var i=0;i<123 && t<span.y;i++){
        let p=ro+t*rd;
        let hit=sculpture(p,time);
        if hit.x<0.00039 {
            depth=t;
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*sculpture(p+e.xyy,time).x+e.yyx*sculpture(p+e.yyx,time).x
                  +e.yxy*sculpture(p+e.yxy,time).x+e.xxx*sculpture(p+e.xxx,time).x);
            let q=faceSpace(p,time);
            let tint=select(left,right,p.x>0.0);
            let arc=abs(length(q.yz-vec2f(0.008,-0.008))-0.087);
            let skin=fxBrass(n,rd,tint*0.56);
            let sky=max(0.0,dot(n,normalize(vec3f(-sign(p.x),0.92,0.56))));
            let fresnel=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.0);
            result=skin+0.36*sky*tint+0.25*fresnel*vec3f(0.51,0.21,0.49);
            let line=abs(fract((q.y+q.z*0.24)*19.0+0.13*sin(q.x*31.0))-0.5);
            if q.z<0.033 || q.y< -0.14 {
                result+=0.41*tint*fxGlow(line,0.027);
                result+=0.35*tint*fxGlow(arc,0.0018);
            }
            if hit.y>1.5 {result=fxBrass(n,rd,vec3f(1.0,0.73,0.31));}
            if hit.y>2.5 {result=tint*1.48+0.21;}
            break;
        }
        t+=hit.x*0.72;
    }
    let start=forehead(-1.0,time);
    let end=forehead(1.0,time);
    for(var j=0;j<3;j++){
        var previous=vec3f(0.0);
        for(var i=0;i<=32;i++){
            let u=f32(i)/32.0;
            let phase=fxTau*(u*1.5+f32(j)/3.0)-time*3.76;
            let q=fxPolar(phase)*0.050*sin(u*3.14159);
            let p=mix(start,end,u)+vec3f(0.0,q.x+0.067*sin(3.14159*u),q.y);
            if i>0 {
                let s=fxTrail(ro,rd,previous,p);
                if s.z<depth {
                    let heat=0.42+0.58*pow(0.5+0.5*cos(14.0*u-time*6.6),4.0);
                    result+=mix(left,right,u)*heat*fxGlow(s.x,0.003)*0.78;
                }
            }
            previous=p;
        }
    }
    for(var i=0;i<17;i++){
        let f=f32(i);
        let age=fract(f*0.618034+time*0.53);
        let r=0.12*sin(age*3.14159);
        let p=mix(start,end,age)+vec3f(0,r*(0.74+0.74*sin(f+time*1.7)),r*cos(2.4*f+time));
        if dot(p-ro,rd)<depth { result+=mix(left,right,age)*fxStar(p-ro,rd,0.0021+0.0025*hash21(vec2f(f,1.2))); }
    }
    result+=left*0.29*fxGlow(fxRay(start-ro,rd),0.019)+right*0.29*fxGlow(fxRay(end-ro,rd),0.019);
    return result;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(linkRay(ro, normalize(rd+offset), time) + linkRay(ro, normalize(rd-offset), time));
}
