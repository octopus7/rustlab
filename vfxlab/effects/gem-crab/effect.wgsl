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

fn crystal(o:vec3f,d:vec3f,prev:Contact,base:vec3f,axis:vec3f,r:f32,note:f32)->Contact {
    let y=normalize(axis);
    let x=normalize(cross(y,vec3f(0,0,1)));
    let z=cross(x,y);
    let q=o-base;
    var enter=0.0;
    var leave=prev.depth;
    var faceNormal=y;
    for(var i=0;i<13;i++){
        let a=(f32(i%6)+0.45*note)*fxTau/6.;
        let plane=x*cos(a)+z*sin(a);
        var n=plane;
        var h=r;
        if i>5 {
            n=plane+0.81*y;
            h=0.81*length(axis);
        }
        if i==12 {
            n=-y;
            h=0.;
        }
        let rate=dot(d,n);
        let offset=h-dot(q,n);
        if abs(rate)<1e-6 {
            if offset<0 {return prev;}
            continue;
        }
        let depth=offset/rate;
        if rate>0 {
            leave=min(leave,depth);
        } else if depth>enter {
            enter=depth;
            faceNormal=normalize(n);
        }
        if enter>=leave {return prev;}
    }
    let u=dot(q+enter*d,y)/length(axis);
    return Contact(enter,faceNormal,6,u);
}

fn crab(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(9,d,0,0);
    h=egg(o,d,h,vec3f(0,0,-0.011),vec3f(0.196,0.102,0.143),1);
    h=egg(o,d,h,vec3f(0,0.026,-0.022),vec3f(0.209,0.093,0.157),2);
    for(var side=-1.;side<=1.;side+=2.){
        let eye=vec3f(0.087*side,0.111+0.009*sin(t*3.1+side),0.147);
        h=link(o,d,h,eye-vec3f(0,0.104,0.076),eye,0.017,0.012,1);
        h=egg(o,d,h,eye,vec3f(0.036,0.041,0.034),3);
        h=egg(o,d,h,eye+vec3f(0.003*side,0.003,0.026),vec3f(0.022,0.024,0.013),4);
        for(var i=0;i<4;i++){
            let f=f32(i);
            let z=0.044-f*0.061;
            let phase=6.21*t+f*2.61+side;
            let root=vec3f(0.126*side,-0.019,z);
            let elbow=vec3f((0.261-0.011*f)*side,0.018+0.021*cos(phase),z*1.67);
            let toe=vec3f((0.353-0.013*f+0.034*sin(phase))*side,-0.153+0.039*max(0.,cos(phase)),z*2.1);
            h=link(o,d,h,root,elbow,0.026,0.021,1);
            h=egg(o,d,h,elbow,vec3f(0.026),5);
            h=link(o,d,h,elbow,toe,0.021,0.002,2);
        }
        let phase=t*3.27+side*0.73;
        let palm=vec3f((0.251+0.024*cos(phase))*side,0.093+0.04*sin(phase),0.196);
        h=link(o,d,h,vec3f(0.143*side,0.006,0.071),palm,0.032,0.038,1);
        h=egg(o,d,h,palm,vec3f(0.062,0.066,0.061),2);
        let spread=0.032+0.014*sin(phase*1.61);
        for(var half=-1.;half<=1.;half+=2.){
            let hinge=palm+vec3f(half*0.057,0.049,0.008);
            let tip=palm+vec3f(half*spread,0.141,0.034);
            h=link(o,d,h,palm,hinge,0.038,0.035,2);
            h=link(o,d,h,hinge,tip,0.036,0.004,1);
        }
    }
    for(var k=0;k<9;k++){
        let f=f32(k);
        let a=fxPolar(f*2.399);
        let base=vec3f(a.x*0.125,0.031,a.y*0.072-0.058);
        let v=vec3f(a.x*0.109,0.176+0.054*sin(f*1.79),a.y*0.131);
        h=crystal(o,d,h,base,v,0.043,f);
    }
    h=crystal(o,d,h,vec3f(0,0.065,-0.035),vec3f(0.014,0.266,0.009),0.067,0);
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(0.41*sin(time*1.29));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let center=vec3f(0.025*sin(time*1.86),0.202+0.012*cos(time*6.21),0);
    let o=vec3f(a.x,ro.y,a.y)-center;
    let d=vec3f(b.x,rd.y,b.y);
    var h=crab(o,d,time);
    for(var i=0;i<7;i++){
        let f=f32(i);
        let age=fract(time*0.48+f*0.1417);
        let base=vec3f((age-0.5)*0.557,0.209+sin(3.14159*age)*0.11,0.235);
        let size=0.11+0.89*sin(3.141593*age);
        let stem=vec3f(fxPolar(f*2.21+time*4.6)*0.061,0.018*sin(time));
        h=crystal(o,d,h,base,stem*size,0.016*size,f+time);
    }
    let n=h.normal;
    let cobalt=vec3f(0.153,0.091,0.346);
    let plum=vec3f(0.486,0.097,0.61);
    let gold=vec3f(1.2,0.633,0.109);
    let glow=vec3f(0.72,0.27,1.2);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    var col=fxFloor(ro,rd,vec3f(0.117,0.041,0.212),0.382);
    if h.kind==1 {col=fxBrass(n,d,cobalt)+0.117*glow+rim*0.47*glow;}
    if h.kind==2 {col=fxBrass(n,d,plum)+0.28*plum+rim*0.37*glow;}
    if h.kind==3 {col=gold*(1.14+0.32*n.y);}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.107,0.034,0.067));}
    if h.kind==5 {col=fxBrass(n,d,gold)+0.169*gold;}
    if h.kind==6 {
        let r=reflect(d,n);
        let shine=0.5+0.48*cos(8.3*r.y+3.21*r.x);
        let pulse=fxGlow(fract(h.u-0.57*time)-0.5,0.067);
        col=mix(plum,vec3f(0.383,0.841,1.14),shine)*0.71+fxBrass(n,d,glow)*0.49+glow*pulse*0.51;
    }
    let floorHit=fxPlane(ro,rd,vec3f(0,1,0),0.013);
    if floorHit>0 && floorHit<h.depth {
        let q=ro.xz+rd.xz*floorHit;
        let p=fxFold(fxRotate(0.34*time)*q,6.);
        let outline=fxGlow(p.x-0.304,0.0028)+0.47*fxGlow(p.x-0.321,0.0017);
        let cracks=fxGlow(abs(p.y)-0.037+0.3*(p.x-0.26),0.0022)*(1.-smoothstep(0.01,0.089,abs(p.x-0.24)));
        col+=glow*(0.49*outline+0.34*cracks)+0.58*gold*fxGlow(length(p.xy-vec2f(0.304,0)),0.008);
    }
    var shine=vec3f(0.);
    for(var i=0;i<32;i++){
        let u0=f32(i)/32.;
        let u1=u0+1./32.;
        let p0=vec3f((u0-0.5)*0.557,0.209+sin(3.14159*u0)*0.11,0.235);
        let p1=vec3f((u1-0.5)*0.557,0.209+sin(3.14159*u1)*0.11,0.235);
        let arc=fxTrail(o,d,p0,p1);
        let delta=mix(u0,u1,arc.y);
        if arc.z<h.depth {
            let f=fxGlow(fract(delta*7.-3.36*time)-0.5,0.19);
            shine=max(shine,glow*(0.39+0.48*f)*fxGlow(arc.x,0.0026)*sin(3.141593*delta));
        }
    }
    col+=shine;
    let gem=vec3f(0.014,0.331,-0.026)-o;
    if dot(gem,d)<h.depth+0.013 {col+=glow*fxStar(gem,d,0.015)*(0.88+0.32*cos(time*4.1));}
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
