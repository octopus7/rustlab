fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}


// Intersect a note stem directly. Compare the finite cylinder and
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

fn strike(key: f32, time: f32) -> f32 {
    let phase=5.36*time-key*1.17;
    return smoothstep(0.19,0.94,cos(phase))*smoothstep(-0.33,0.81,sin(1.9*time+key*2.87));
}

fn organ(p: vec3f, time: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let case0=fxBox(p-vec3f(0,0.151,-0.016),vec3f(0.293,0.138,0.112))-0.007;
    let foot=fxBox(p-vec3f(0,0.034,-0.016),vec3f(0.32,0.02,0.14))-0.007;
    let rail=fxBox(p-vec3f(0,0.147,0.128),vec3f(0.313,0.017,0.078))-0.005;
    var h=vec2f(min(case0,rail),1);
    h=unite(h,vec2f(foot,2));
    let bar=fxBox(p-vec3f(0,0.287,-0.024),vec3f(0.315,0.011,0.127))-0.005;
    let posts=fxBox(q-vec3f(0.288,0.192,0.094),vec3f(0.027,0.152,0.044))-0.006;
    let top=length(q-vec3f(0.289,0.345,0.094))-0.032;
    let cuff=fxBox(q-vec3f(0.289,0.183,0.094),vec3f(0.036,0.009,0.055))-0.004;
    let caps=fxBox(q-vec3f(0.289,0.331,0.094),vec3f(0.034,0.009,0.054))-0.003;
    h=unite(h,vec2f(min(min(caps,cuff),min(bar,top)),2));
    h=unite(h,vec2f(posts,1));
    for(var row=0;row<2;row++){
        let index=clamp(round(p.x*20.0),-5,5);
        let height=0.649-0.071*abs(index)+0.012*index*index*0.535-0.117*f32(row);
        let v=vec3f(p.x-0.05*index,p.y-height,p.z+0.077-0.113*f32(row));
        let radius=length(v.xz);
        let pipe=max(max(radius-0.0216,v.y+0.44*v.z),0.29-p.y);
        let bore=max(radius-0.016,-0.101-v.y);
        let ring=length(vec2f(radius-0.021,abs(v.y+0.071)-0.019))-0.003;
        let window=max(abs(v.x)-0.009,max(abs(v.y+0.07)-0.012,0.017-v.z));
        h=unite(h,vec2f(max(pipe,-bore)*0.86,select(2.0,3.0,row==1)));
        h=unite(h,vec2f(ring,2));
        h=unite(h,vec2f(max(window,v.z-0.024),4));
    }
    // White keys pivot about the back of the manual.
    let index=clamp(round(p.x/0.028),-8,8);
    let press=strike(index,time);
    let key=vec3f(p.x-0.028*index,p.y-0.185+press*0.14*(p.z-0.094),p.z-0.154);
    h=unite(h,vec2f(fxBox(key,vec3f(0.0125,0.014,0.059))-0.0008,5));
    let black=clamp(round(p.x/0.028-0.5),-8,7);
    let degree=black+14.0-floor((black+14.0)/7.0)*7.0;
    if degree!=2 && degree!=6 {
        let shape=vec3f(p.x-(black+0.5)*0.028,p.y-0.207+0.011*strike(black+0.5,time),p.z-0.134);
        h=unite(h,vec2f(fxBox(shape,vec3f(0.008,0.015,0.034))-0.0019,6));
    }
    return h;
}

fn requiem(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.306+0.17*cos(time*1.49);
    let a=fxRotate(yaw)*ro.xz;
    let b=fxRotate(yaw)*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(0.93,0.56,0.192);
    let azure=vec3f(0.068,0.68,1.13);
    let purple=vec3f(0.549,0.171,1.13);
    var color=fxFloor(ro,rd,purple*0.18,0.327);
    var depth=9.0;
    let span=boxRange(o,d,vec3f(-0.341,0,-0.174),vec3f(0.341,0.682,0.23));
    var t=span.x;
    for(var i=0;i<139 && t<span.y;i++){
        let p=o+t*d;
        let h=organ(p,time);
        if h.x<0.00043 {
            depth=t;
            let e=vec2f(0.00057,-0.00057);
            let n=normalize(e.xyy*organ(p+e.xyy,time).x+e.yyx*organ(p+e.yyx,time).x
                +e.yxy*organ(p+e.yxy,time).x+e.xxx*organ(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.52,0.75,0.47))));
            let edge=pow(clamp(1.0+dot(n,d),0,1),2.36);
            let worn=0.69+0.32*fbm3(p*63.0);
            let ivory=vec3f(0.93,0.84,0.71);
            let metal=select(gold,vec3f(0.45,0.49,0.599),h.y==3);
            color=fxBrass(n,d,metal)*worn;
            if h.y==1 {
                let timber=fbm3(p*vec3f(77,15,44));
                color=vec3f(0.257,0.061,0.078)*(0.43+key+0.53*timber);
                let pole=abs(abs(p.x)-0.288);
                if p.y>0.057 && pole<0.029 && p.z>0.124 {
                    color+=gold*fxGlow(abs(pole-0.014),0.0017);
                    color+=purple*fxGlow(pole+0.21*abs(p.y-0.256)-0.011,0.0014);
                }
                if abs(p.x)<0.252 && p.y>0.211 {
                    let k=round(p.x/0.044);
                    let inlay=abs(p.x-k*0.044)+abs(p.y-0.244);
                    color+=gold*fxGlow(inlay-0.017,0.0017);
                }
            }
            if h.y==4 {color=azure*(0.43+0.91*strike(round(p.x*20.0),time));}
            if h.y==5 {color=ivory*(0.38+0.59*key)+purple*strike(round(p.x/0.028),time);}
            if h.y==6 {color=fxBrass(n,d,vec3f(0.054,0.045,0.081));}
            color+=purple*edge*0.28;
            break;
        }
        t+=h.x*0.83;
    }
    // Notes spin and ascend in pairs before fading into cold sparks.
    for(var j=0;j<12;j++){
        let id=f32(j);
        let age=fract(time*0.33+id*0.618);
        let phase=id*1.818+age*1.82;
        let ring=fxPolar(phase)*(0.267+0.072*age);
        let point=vec3f(ring.x,0.192+0.419*age,ring.y);
        let delta=point-o;
        if fxRay(delta,d)>0.119 {continue;}
        let axis=normalize(vec3f(sin(phase),0.12,-cos(phase)));
        let up=normalize(vec3f(0.17*sin(4.1*age+id),1,0));
        let top=point+axis*0.011+up*0.064;
        var note=Surface(depth,vec3f(0,1,0),0);
        note=orb(o,d,point,0.015,1,note);
        note=capsule(o,d,point+axis*0.011,top,0.0038,1,note);
        note=capsule(o,d,top,top+axis*0.019-up*0.013,0.006,1,note);
        let tint=mix(azure,purple,0.5+0.5*sin(id));
        let fade=sin(3.14159*age);
        if note.mat>0 {
            color=mix(color,tint*(0.96+0.27*note.n.y),fade);
        }
        if dot(delta,d)<depth {color+=tint*fade*0.48*fxGlow(fxRay(delta,d),0.016)*(1.0-smoothstep(0.068,0.117,fxRay(delta,d)));}
    }
    // Upper harmonics are drawn as thin violet filaments over the pipes.
    for(var k=0;k<3;k++){
        let id=f32(k);
        var prev=vec3f(0);
        var light=0.0;
        for(var j=0;j<=41;j++){
            let u=f32(j)/41.0;
            let arc=fxPolar(5.87*u+0.96*time)*0.311;
            let point=vec3f(arc.x,0.224+0.021*id+0.367*u+0.044*sin(6.31*u+time*2.83),arc.y);
            if j>0 {
                let ray=fxTrail(o,d,prev,point);
                if ray.z<depth {
                    light=max(light,fxGlow(ray.x,0.0012)*sin(3.14159*u));
                }
            }
            prev=point;
        }
        color+=purple*light*0.49;
    }
    for(var j=0;j<63;j++){
        let id=f32(j);
        let u=fract(time*0.34+id*0.618);
        let orbit=fxPolar(1.76*id+2.68*u)*(0.24+0.14*hash21(vec2f(id,3.71)));
        let point=vec3f(orbit.x,0.109+u*0.553,orbit.y);
        let delta=point-o;
        if dot(delta,d)<depth {color+=mix(azure,gold,u)*fxStar(delta,d,0.0017)*sin(3.14159*u);}
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=vec3f(0,0.33,0)+(ro-fxCenter)/0.94;
    return 0.5*(requiem(origin,normalize(rd+e),time)+requiem(origin,normalize(rd-e),time));
}
