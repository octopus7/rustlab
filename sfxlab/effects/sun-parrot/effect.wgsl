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

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(-0.39+0.14*cos(time*2.56));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x,ro.y-0.328-0.036*cos(time*5.93),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var h=Contact(10,d,0,0);
    let head=vec3f(0.,0.116,0.087);
    h=egg(o,d,h,vec3f(0,-0.011,0),vec3f(0.109,0.154,0.113),1);
    h=egg(o,d,h,head,vec3f(0.116,0.111,0.108),1);
    h=egg(o,d,h,head+vec3f(0,-0.011,0.111),vec3f(0.058,0.056,0.069),2);
    h=link(o,d,h,head+vec3f(0,-0.023,0.157),head+vec3f(0,-0.101,0.143),0.031,0.004,2);
    h=egg(o,d,h,head+vec3f(0,-0.061,0.099),vec3f(0.049,0.035,0.041),4);
    for(var side=-1.;side<=1.;side+=2.){
        let eye=head+vec3f(side*0.071,0.016,0.074);
        h=egg(o,d,h,eye,vec3f(0.041,0.042,0.029),3);
        h=egg(o,d,h,eye+vec3f(0.013*side,0.003,0.022),vec3f(0.022),4);
        let foot=vec3f(side*0.047,-0.156,0.047);
        h=link(o,d,h,vec3f(side*0.044,-0.092,0.023),foot,0.014,0.009,5);
        for(var j=-1.;j<=1.;j+=1.){
            let toe=foot+vec3f(j*0.017,-0.008,0.032-abs(j)*0.005);
            h=link(o,d,h,foot,toe,0.007,0.003,5);
        }
        let root=vec3f(0.077*side,0.036,-0.018);
        for(var i=0;i<15;i++){
            let u=f32(i)/14.;
            let phase=5.93*time-u*0.87;
            let sweep=0.533+0.621*sin(phase);
            let xy=fxPolar(sweep)*(0.329-0.154*u*u);
            let tip=root+vec3f(xy.x*side,xy.y-u*0.24,0.041-u*0.163);
            let elbow=mix(root,tip,0.53)+vec3f(0,0.041,0.016);
            let mid=mix(elbow,tip,0.39);
            h=link(o,d,h,root,elbow,0.045,0.023,1);
            h=link(o,d,h,elbow,mid,0.023,0.018,5);
            h=link(o,d,h,mid,tip,0.018,0.002,6);
        }
    }
    for(var i=-4;i<=4;i++){
        let f=f32(i);
        let tip=vec3f(0.028*f, -0.265+0.005*f*f+0.019*sin(time*3.71+f),-0.191+0.034*cos(time*3.3+f*0.46));
        h=link(o,d,h,vec3f(0,-0.083,-0.033),tip,0.032,0.001,select(1,6,i%2==0));
    }
    let n=h.normal;
    let p=o+d*h.depth;
    let lamp=normalize(vec3f(-0.37,0.81,0.67));
    let light=0.69+0.31*dot(n,lamp);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let red=vec3f(1.14,0.121,0.087);
    let gold=vec3f(1.13,0.697,0.133);
    let blue=vec3f(0.049,0.43,0.96);
    var col=fxFloor(ro,rd,vec3f(0.137,0.047,0.038),0.387);
    if h.kind>0 {
        let feather=0.83+0.29*noise3(p*vec3f(161,61,116));
        col=red*light*feather+gold*rim*0.51;
        if h.kind==2 || h.kind==5 {col=gold*light+gold*0.29*rim;}
        if h.kind==3 {col=vec3f(1.08,0.959,0.87)*light;}
        if h.kind==4 {col=fxBrass(n,d,vec3f(0.054,0.041,0.081))+vec3f(pow(max(dot(reflect(d,n),lamp),0.),21.));}
        if h.kind==6 {col=blue*light*feather+blue*rim;}
    }
    let origin=vec3f(0.,0.057,-0.246);
    let z=fxPlane(o-origin,d,vec3f(0,0,1),0.);
    if z>0. && z<h.depth {
        let q=(o+d*z-origin).xy;
        let arc=fxFold(fxRotate(time*0.33)*q,27.);
        let star=length(arc.xy-vec2f(0.31,0));
        col+=gold*(0.67*fxGlow(length(q)-0.284,0.0032)+fxGlow(star,0.0064));
        col+=red*fxGlow(length(q)-0.308,0.0015);
    }
    for(var i=0;i<47;i++){
        let f=f32(i);
        let age=fract(time*0.61+f*0.618);
        let side=select(-1.,1.,i%2==1);
        let c=vec3f((0.236+0.116*cos(4.1*f))*side,0.071-0.331*age+0.061*cos(f),-0.11+0.14*sin(f*3.1+age));
        let v=fxTrail(o,d,c,c+vec3f(0.019*side,0.046,0.016));
        if v.z<h.depth {col+=mix(red,gold,fract(f*0.16))*fxGlow(v.x,0.0033)*v.y*sin(3.14159*age);}
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
