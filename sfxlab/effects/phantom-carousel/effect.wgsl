fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}


// Intersect a rounded ornament directly. Compare the finite cylinder and
// both spherical ends to retain stable silhouettes even looking down a limb.
struct Surface {
    t: f32,
    n: vec3f,
    mat: f32,
}

fn orb(o: vec3f, d: vec3f, a: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let range=fxBall(o-a,d,r);
    if range.x<0 || range.x>=hit.t || range.y<0 { return hit; }
    return Surface(range.x,(o+d*range.x-a)/r,mat);
}

fn capsule(o: vec3f, d: vec3f, a: vec3f, b: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let span=fxTrail(o,d,a,b);
    if span.x>r { return hit; }
    let v=normalize(b-a);
    let delta=o-a;
    let p=delta-dot(delta,v)*v;
    let q=d-dot(d,v)*v;
    let A=dot(q,q);
    let B=dot(q,p);
    let C=dot(p,p)-r*r;
    let det=B*B-A*C;
    if det>=0.0 && A>1e-7 {
        let t=(-B-sqrt(det))/A;
        let h=dot(delta+t*d,v);
        if h>0.0 && h<length(b-a) && t>0.0 && t<hit.t {
            return Surface(t,normalize(p+t*q),mat);
        }
    }
    return orb(o,d,a,r,mat,orb(o,d,b,r,mat,hit));
}

fn pavilion(p: vec3f, time: f32) -> vec2f {
    let r=length(p.xz);
    let y=p.y;
    let turn=fxRotate(0.83*time)*p.xz;
    let q=fxFold(turn,18.0);
    let floor0=max(r-0.316,abs(y-0.068)-0.039);
    let post=length(vec2f(r,max(abs(y-0.298)-0.196,0.0)))-0.038;
    var h=vec2f(min(floor0,post),1);
    let lip=length(vec2f(r-0.316,abs(y-0.068)-0.032))-0.011;
    let cap=length(vec2f(r-0.052,abs(y-0.29)-0.161))-0.024;
    h=unite(h,vec2f(min(lip,cap),2));
    let roof=max(y-0.629+0.43*r,max(r-0.351,0.493-y));
    let scallop=max(r-0.35,max(y-0.495,0.476-0.022*cos(25.0*q.y)-y));
    let brim=length(vec2f(r-0.349,y-0.496))-0.011;
    let finial=length(vec2f(r,y-0.633))-0.028;
    h=unite(h,vec2f(min(roof,scallop)*0.81,3));
    h=unite(h,vec2f(min(brim,finial),2));
    let pearl=length(vec3f(q.x-0.35,y-0.464,q.y))-0.012;
    let bulb=length(vec3f(q.x-0.317,y-0.068,q.y))-0.013;
    return unite(h,vec2f(min(pearl,bulb),4));
}

fn steed(o: vec3f, d: vec3f, gait: f32, h0: Surface) -> Surface {
    if fxRay(o,d)>0.214 {return h0;}
    var h=capsule(o,d,vec3f(-0.058,0,0),vec3f(0.051,0.008,0),0.042,5,h0);
    h=capsule(o,d,vec3f(0.047,0.016,0),vec3f(0.084,0.087,0),0.029,5,h);
    h=orb(o,d,vec3f(0.097,0.083,0),0.033,5,h);
    h=capsule(o,d,vec3f(0.107,0.085,0),vec3f(0.142,0.067,0),0.018,5,h);
    h=orb(o,d,vec3f(-0.045,0,0),0.047,5,h);
    h=capsule(o,d,vec3f(-0.024,0.033,0),vec3f(0.024,0.035,0),0.031,3,h);
    h=capsule(o,d,vec3f(-0.092,0.012,0),vec3f(-0.147,0.031+0.023*gait,0),0.019,6,h);
    h=capsule(o,d,vec3f(-0.147,0.031+0.023*gait,0),vec3f(-0.188,0.034*gait,0),0.012,6,h);
    h=capsule(o,d,vec3f(0.014,0.038,0),vec3f(0.057,0.092,0),0.019,6,h);
    for(var j=0;j<2;j++){
        let s=select(1.0,-1.0,j==0);
        let z=0.026*s;
        h=capsule(o,d,vec3f(0.091,0.098,0.48*z),vec3f(0.076,0.127,z),0.009,5,h);
        h=orb(o,d,vec3f(0.108,0.089,1.11*z),0.007,7,h);
        for(var k=0;k<2;k++){
            let signX=select(-1.0,1.0,k==0);
            let step=signX*gait*s;
            let start=vec3f(0.056*signX,-0.012,z);
            let joint=start+vec3f(0.026*signX+0.038*step,-0.051+0.011*gait,z*0.14);
            let hoof=joint+vec3f(-0.034+0.043*step,-0.043+0.018*step,0.002);
            h=capsule(o,d,start,joint,0.013,5,h);
            h=capsule(o,d,joint,hoof,0.009,5,h);
            h=orb(o,d,hoof,0.014,2,h);
        }
    }
    return h;
}

fn fairground(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let mint=vec3f(0.19,0.971,0.93);
    let purple=vec3f(0.499,0.106,1.04);
    let gold=vec3f(0.99,0.57,0.151);
    var color=fxFloor(ro,rd,purple*0.19,0.343);
    var h=Surface(9.0,vec3f(0,1,0),0);
    let span=boxRange(ro,rd,vec3f(-0.375,0,-0.375),vec3f(0.375,0.679,0.375));
    var t=span.x;
    for(var k=0;k<104 && t<span.y;k++){
        let p=ro+t*rd;
        let hit=pavilion(p,time);
        if hit.x<0.0004 {
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*pavilion(p+e.xyy,time).x+e.yyx*pavilion(p+e.yyx,time).x
                +e.yxy*pavilion(p+e.yxy,time).x+e.xxx*pavilion(p+e.xxx,time).x);
            h=Surface(t,n,hit.y);
            break;
        }
        t+=hit.x*0.8;
    }
    for(var j=0;j<4;j++){
        let id=f32(j);
        let a=id*fxTau/4.0-0.83*time;
        let side=vec3f(cos(a),0,sin(a));
        let center=side*0.237;
        let low=center+vec3f(0,0.098,0);
        let high=center+vec3f(0,0.501,0);
        h=capsule(ro,rd,low,high,0.008,2,h);
        let gait=sin(time*4.14+id*2.41);
        let horse=center+vec3f(0,0.279+0.028*gait,0);
        let up=vec3f(0,1,0);
        let basis=mat3x3f(cross(up,side),up,side);
        let hit=steed((ro-horse)*basis,rd*basis,gait,h);
        if hit.t<h.t {h=Surface(hit.t,basis*hit.n,hit.mat);}
    }
    if h.mat!=0 {
        let p=ro+h.t*rd;
        let n=h.n;
        let lit=max(0.0,dot(n,normalize(vec3f(-0.49,0.81,0.58))));
        let edge=pow(clamp(1.0+dot(n,rd),0,1),1.38);
        let q=fxRotate(0.83*time)*p.xz;
        let segment=fxFold(q,18.0);
        color=vec3f(0.112,0.052,0.212)*(0.42+0.69*lit);
        if h.mat==1 && p.y>0.084 && p.y<0.123 {
            let radius=length(p.xz);
            let diamond=abs(segment.x-0.237)+1.16*abs(segment.y);
            color+=gold*fxGlow(diamond-0.054,0.0021)+purple*fxGlow(radius-0.176,0.0031);
        }
        if h.mat==2 {color=fxBrass(n,rd,gold);}
        if h.mat==3 {
            let panel=select(purple*0.47,vec3f(0.093,0.067,0.206),cos(segment.z*3.1415926)>0);
            color=panel*(0.43+0.71*lit)+gold*0.69*fxGlow(segment.y,0.0018);
        }
        if h.mat==4 {color=mint*(0.83+0.54*edge);}
        if h.mat==5 {
            let glint=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.53,0.31,0.73)))),17.0);
            color=mint*(0.29+0.54*lit)+purple*edge*0.67+vec3f(0.89,0.92,1.0)*glint;
        }
        if h.mat==6 {color=purple*(0.47+0.49*lit)+mint*0.33;}
        if h.mat==7 {color=vec3f(0.019,0.016,0.084);}
        color+=purple*edge*0.16;
    }
    // Individual bulbs pulse in time with the turning canopy.
    for(var j=0;j<18;j++) {
        let id=f32(j);
        let orbit=fxPolar(id*fxTau/18.0-0.83*time);
        let v=vec3f(orbit.x*0.35,0.464,orbit.y*0.35)-ro;
        if dot(v,rd)<h.t+0.017 {
            color+=mint*fxStar(v,rd,0.0046)*(0.48+0.39*cos(id*1.73-time*4.81));
        }
    }
    for(var j=0;j<61;j++) {
        let id=f32(j);
        let age=fract(time*0.32+id*0.618);
        let q=fxPolar(1.84*id-2.93*age)*(0.313+0.099*hash21(vec2f(id,1.5)));
        let v=vec3f(q.x,age*0.503+0.079,q.y)-ro;
        if dot(v,rd)<h.t {
            color+=mix(gold,purple,age)*fxGlow(fxRay(v,rd),0.0027)*sin(3.14159*age);
        }
    }
    let tip=vec3f(0,0.633,0)-ro;
    if dot(tip,rd)<h.t+0.039 {color+=gold*fxStar(tip,rd,0.0084);}
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=vec3f(0,0.329,0)+(ro-fxCenter)/0.942;
    return 0.5*(fairground(origin,normalize(rd+e),time)+fairground(origin,normalize(rd-e),time));
}
