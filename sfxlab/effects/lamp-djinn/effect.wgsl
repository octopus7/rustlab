struct Contact {
    depth:f32,
    normal:vec3f,
    kind:i32,
    u:f32,
}

fn egg(o:vec3f,d:vec3f,prev:Contact,c:vec3f,r:vec3f,kind:i32)->Contact {
    let ray=d/r;
    let h=fxBall((o-c)/r,normalize(ray),1)/length(ray);
    if h.x>prev.depth || h.x>=h.y || h.x<0.0 {return prev;}
    let point=o+d*h.x-c;
    return Contact(h.x,normalize(point/(r*r)),kind,point.y/r.y);
}

// Cone swept between two spheres, with a true rounded cap at each end.
fn link(o:vec3f,d:vec3f,prev:Contact,a:vec3f,b:vec3f,r:f32,s:f32,kind:i32)->Contact {
    let v=b-a;
    let x=o-a;
    let slope=s-r;
    let vv=dot(v,v)-slope*slope;
    let dv=dot(d,v);
    let xv=dot(x,v)+r*slope;
    let A=vv-dv*dv;
    let B=vv*dot(d,x)-xv*dv;
    let C=vv*(dot(x,x)-r*r)-xv*xv;
    let disc=B*B-A*C;
    var depth=30.0;
    var u=0.0;
    if disc>0 && abs(A)>1e-11 {
        let dist=(-B-sqrt(disc))/A;
        let h=xv+dist*dv;
        if dist>0 && h>0 && h<vv {
            depth=dist;
            u=h/vv;
        }
    }
    if depth==30.0 {
        let root=fxBall(x,d,r);
        if root.x<root.y {depth=root.x;}
        let tip=fxBall(x-v,d,s);
        if tip.x<tip.y && tip.x<depth {depth=tip.x;u=1;}
    }
    if depth<0.0 || depth>=prev.depth {return prev;}
    return Contact(depth,normalize(x+depth*d-u*v),kind,u);
}

fn helix(u:f32,t:f32)->vec3f {
    let q=fxPolar(u*8.13-t*3.41)*sin(u*3.14159);
    return vec3f(-0.129*(1.-u)+q.x*0.089,-0.167+u*0.251,q.y*0.081);
}

fn palm(s:f32,t:f32)->vec3f {
    return vec3f(s*0.322,0.13+0.043*sin(2.6*t+s),0.066);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(0.28*sin(time*1.93));
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y-0.304,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var h=Contact(10,d,0,0);
    let lamp=vec3f(0.031,-0.223,0);
    h=egg(o,d,h,lamp,vec3f(0.137,0.057,0.096),1);
    h=egg(o,d,h,lamp+vec3f(0,-0.048,0),vec3f(0.094,0.021,0.077),1);
    h=egg(o,d,h,lamp+vec3f(0,0.044,0),vec3f(0.098,0.029,0.071),1);
    h=egg(o,d,h,lamp+vec3f(0,0.076,0),vec3f(0.019),4);
    h=link(o,d,h,lamp-vec3f(0.09,0.,0.),helix(0,time),0.039,0.017,1);
    var last=helix(0,time);
    for(var i=1;i<=31;i++){
        let u=f32(i)/31.;
        let p=helix(u,time);
        h=link(o,d,h,last,p,0.014+0.068*u,0.016+0.068*u,2);
        last=p;
        let q1=lamp+vec3f(0.141,0.011,0)+vec3f(fxPolar(fxTau*u)*0.067,0.);
        let q0=lamp+vec3f(0.141,0.011,0)+vec3f(fxPolar(fxTau*(u-1./31.))*0.067,0.);
        h=link(o,d,h,q0,q1,0.009,0.009,1);
    }
    let head=vec3f(0,0.218+0.021*sin(time*2.6),0);
    h=egg(o,d,h,vec3f(0,0.106,0),vec3f(0.166,0.099,0.103),2);
    h=egg(o,d,h,head,vec3f(0.102,0.116,0.093),2);
    h=egg(o,d,h,head+vec3f(0,0.043,0),vec3f(0.117,0.079,0.106),3);
    h=egg(o,d,h,head+vec3f(0,0.037,0),vec3f(0.118,0.023,0.107),1);
    h=egg(o,d,h,head+vec3f(0,0.061,0.103),vec3f(0.024,0.034,0.017),4);
    h=egg(o,d,h,head+vec3f(0,-0.024,0.067),vec3f(0.092,0.039,0.039),5);
    for(var s=-1.;s<=1.;s+=2.){
        for(var j=0;j<5;j++){
            let u=f32(j)/4.;
            let pos=vec3f((0.014+u*0.114)*s,0.081+0.071*u*u,0.103-0.041*u*u);
            h=egg(o,d,h,pos,vec3f(0.016),1);
        }
        let elbow=vec3f(0.24*s,0.041,0.017);
        let wrist=palm(s,time);
        h=link(o,d,h,vec3f(s*0.129,0.141,0),elbow,0.069,0.034,2);
        h=link(o,d,h,elbow,wrist,0.034,0.044,2);
        h=egg(o,d,h,mix(elbow,wrist,0.61),vec3f(0.047),1);
        h=egg(o,d,h,wrist,vec3f(0.061,0.026,0.063),2);
        h=link(o,d,h,head+vec3f(0.018*s,-0.019,0.106),head+vec3f(0.068*s,-0.007,0.087),0.011,0.006,4);
    }
    let n=h.normal;
    let p=o+d*h.depth;
    let gold=vec3f(1.09,0.639,0.194);
    let mint=vec3f(0.063,1.17,0.913);
    let violet=vec3f(0.437,0.139,0.871);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    var col=fxFloor(ro,rd,vec3f(0.087,0.13,0.091),0.317);
    if h.kind==1 {col=fxBrass(n,d,gold)+gold*0.19;}
    if h.kind==2 {
        let clouds=fbm3(p*31.0-vec3f(time,time*3.78,0));
        col=mix(vec3f(0.086,0.22,0.46),mint,0.31+0.51*clouds)*(0.67+0.33*n.y)+mint*rim*0.54;
    }
    if h.kind==3 {col=fxBrass(n,d,violet)+violet*0.29;}
    if h.kind==4 {col=mint*(0.81+0.41*n.y)+fxBrass(n,d,mint)*0.19;}
    if h.kind==5 {col=fxBrass(n,d,vec3f(0.081,0.039,0.103));}
    for(var s=-1.;s<=1.;s+=2.){
        let star=palm(s,time)+vec3f(0,0.106,0);
        if dot(star-o,d)<h.depth {
            col+=gold*fxStar(star-o,d,0.019);
            for(var i=0;i<9;i++){
                let turn=f32(i)*fxTau/9.+time*3.73;
                let point=star+vec3f(fxPolar(turn)*0.058,0.021*sin(turn*3.));
                col+=mint*fxGlow(fxRay(point-o,d),0.0046);
            }
        }
    }
    for(var i=0;i<67;i++){
        let f=f32(i);
        let u=fract(f*0.618+time*0.539);
        let angle=fxPolar(f*1.83+time*2.3)*(0.043+0.253*u);
        let delta=helix(u,time)+vec3f(angle.x,u*0.175,angle.y)-o;
        if dot(delta,d)<h.depth {col+=violet*fxGlow(fxRay(delta,d),0.0049)*sin(3.14*u);}
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
