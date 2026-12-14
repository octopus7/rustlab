// Intersect a rounded bone directly. Compare the finite cylinder and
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

fn neck(u: f32)->vec3f {
    return vec3f(-0.236+0.474*u,0.512+0.071*cos(4.836*u+0.37)+0.059*u,0.073*sin(3.14*u));
}

fn soundboard(u: f32)->vec3f {
    return vec3f(-0.233+u*0.388,0.061+0.328*u,-0.058*u);
}

fn echo(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let twist=fxRotate(0.59*sin(time*1.04-1.74));
    let a=twist*ro.xz;
    let b=twist*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(0.916,0.639,0.281);
    let frost=vec3f(0.168,0.831,1.165);
    let dusk=vec3f(0.494,0.146,0.951);
    let dark=vec3f(0.139,0.113,0.219);
    var hit=Surface(9.0,vec3f(0,1,0),0);
    hit=capsule(o,d,neck(0),soundboard(0),0.023,1,hit);
    hit=capsule(o,d,soundboard(0),soundboard(1),0.044,1,hit);
    hit=capsule(o,d,soundboard(1),neck(1),0.027,2,hit);
    hit=capsule(o,d,vec3f(-0.237,0.027,-0.13),vec3f(-0.237,0.027,0.13),0.027,2,hit);
    var prev=neck(0);
    for(var j=1;j<=24;j++){
        let u=f32(j)/24.0;
        let p=neck(u);
        hit=capsule(o,d,prev,p,0.025,2,hit);
        prev=p;
    }
    for(var j=0;j<2;j++){
        let u=f32(j);
        let p=neck(u);
        hit=orb(o,d,p,0.042,1,hit);
        hit=orb(o,d,p+vec3f(0,0.016,0.035),0.019,3,hit);
    }
    for(var j=0;j<4;j++){
        let p=mix(neck(0),soundboard(0),0.12+0.25*f32(j));
        hit=capsule(o,d,p,p+vec3f(0,0.017,0),0.031,2,hit);
    }
    var pluck=vec3f(0);
    let phase=fract(time*0.37);
    for(var k=0;k<13;k++){
        let id=f32(k);
        let u=(id+1.0)/14.0;
        let top=neck(u*0.814)+vec3f(0,0,0.021);
        let foot=soundboard(u)+vec3f(0,0,0.018);
        let age=fract(phase-u);
        let decay=exp(-8.0*age);
        let force=sin(age*117.0)*decay;
        let v=mix(foot,top,0.61)+vec3f(0.012*force,0,0.036*force);
        hit=orb(o,d,top,0.009,3,hit);
        hit=orb(o,d,foot+vec3f(0,0.015,0.019),0.012,2,hit);
        let h=fxTrail(o,d,foot,v);
        let g=fxTrail(o,d,v,top);
        let w=select(h,g,h.x>g.x);
        if w.z<hit.t {
            let tint=mix(frost,dusk,u);
            pluck+=tint*(0.52+decay*0.79)*fxGlow(w.x,0.00171+decay*0.003);
            pluck+=tint*decay*fxStar(v-o,d,0.009);
        }
    }
    var color=fxFloor(ro,rd,dusk*0.121,0.279);
    if hit.mat==1 {color=fxBrass(hit.n,d,dark);}
    if hit.mat==2 {color=fxBrass(hit.n,d,gold);}
    if hit.mat==3 {color=frost*(0.82+0.25*sin(time*5.3)+0.51*max(0.0,dot(hit.n,normalize(vec3f(-0.53,0.74,0.58)))));}
    color+=pluck;
    for(var j=0;j<26;j++){
        let id=f32(j);
        let u=fract(id*0.387);
        let age=fract(phase-u);
        let p=mix(soundboard(u),neck(u*0.814),0.61);
        let orbit=fxPolar(id*2.39+age*5.7)*age*0.21;
        let v=p+vec3f(orbit.x,0.183*age,orbit.y);
        if dot(v-o,d)<hit.t {
            color+=mix(frost,dusk,u)*fxStar(v-o,d,0.0044)*(1.0-age);
        }
    }
    // A spectral stave weaves around the neck, carrying the fading chord.
    for(var k=0;k<3;k++){
        let f=f32(k);
        var aura=0.0;
        var last=vec3f(0);
        for(var j=0;j<=54;j++){
            let u=f32(j)/54.0;
            let phi=u*5.76+time*2.09;
            let r=0.285+f*0.012;
            let v=vec3f(r*cos(phi),0.164+u*0.381+f*0.027+0.024*cos(8.1*u+time),r*sin(phi));
            if j>0 {
                let ray=fxTrail(o,d,last,v);
                if ray.z<hit.t {
                    aura=max(aura,fxGlow(ray.x,0.0024)*sin(3.14159*u));
                }
            }
            last=v;
        }
        color+=mix(frost,dusk,0.5*f)*aura*0.37;
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(echo(ro,normalize(rd+e),time)+echo(ro,normalize(rd-e),time));
}
