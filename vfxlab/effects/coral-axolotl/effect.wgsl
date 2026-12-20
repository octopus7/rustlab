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

struct Facet {
    depth:f32,
    n:vec3f,
    uvw:vec3f,
    label:i32,
}

fn face(o:vec3f,d:vec3f,prev:Facet,a:vec3f,b:vec3f,c:vec3f,label:i32)->Facet {
    let edge=b-a;
    let other=c-a;
    let n=cross(edge,other);
    let den=dot(n,d);
    if abs(den)<1e-9 {return prev;}
    let dist=dot(n,a-o)/den;
    if dist<0.0 || dist>=prev.depth {return prev;}
    let v=o+d*dist-a;
    let u=dot(n,cross(v,other))/dot(n,n);
    let w=dot(n,cross(edge,v))/dot(n,n);
    if min(u,w)<0 || u+w>1 {return prev;}
    return Facet(dist,normalize(n)*-sign(den),vec3f(1.0-u-w,u,w),label);
}

fn gill(o:vec3f,d:vec3f,prev:Contact,t:f32,side:f32,row:f32)->Contact {
    let base=vec3f(0.109*side,0.052+0.043*row,0.111);
    let a=0.46+row*0.62+0.107*sin(4.0*t+side+row);
    let axis=vec3f(side*cos(a),sin(a),-0.29);
    let normal=vec3f(-side*sin(a),cos(a),0);
    let end=base+axis*(0.209-row*0.007);
    var hit=link(o,d,prev,base,end,0.023,0.008,2);
    for(var f=0;f<11;f++){
        let u=f32(f)/10.0;
        let start=mix(base,end,0.15+0.85*u);
        let length0=0.011+0.046*sin(2.93*u);
        for(var k=-1.;k<=1.;k+=2.){
            let delta=normal*k+axis*(0.52+0.27*cos(5.9*t-5.28*u));
            let tip=start+length0*delta+vec3f(0.,0.,0.017*cos(u*7.11+t*4.37));
            hit=link(o,d,hit,start,tip,0.008,0.0025,2);
        }
    }
    return hit;
}

fn tail(u:f32,t:f32)->vec3f {
    return vec3f(0.138*sin(4.13*t-4.27*u)*u,0.056*cos(3.1*t-5.9*u)*u,0.069-0.482*u);
}

fn amphibian(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,vec3f(0,0.041,0.159),vec3f(0.163,0.109,0.126),1);
    h=egg(o,d,h,vec3f(0,-0.009,-0.019),vec3f(0.114,0.091,0.196),1);
    var start=tail(0,t);
    var radius=0.091;
    var membrane=Facet(10,d,d,0);
    var wing=start+vec3f(0,0.064,0);
    var keel=start-vec3f(0,0.039,0);
    for(var i=1;i<=28;i++){
        let u=f32(i)/28.;
        let c=tail(u,t);
        let r=0.005+0.086*(1.0-u);
        h=link(o,d,h,start,c,radius,r,1);
        let fin=c+vec3f(0,0.018*sin(u*3.141593),0);
        let top=fin+vec3f(0,(0.019+0.097*sin(2.89*u+0.18))*(1.-u*u*u*u*u*u),0);
        let low=fin-vec3f(0,(0.014+0.079*sin(3.02*u))*(1.-u*u*u*u*u*u),0);
        membrane=face(o,d,membrane,start,wing,top,3);
        membrane=face(o,d,membrane,start,c,top,3);
        membrane=face(o,d,membrane,start,keel,low,3);
        membrane=face(o,d,membrane,start,c,low,3);
        wing=top;
        keel=low;
        start=c;
        radius=r;
    }
    if membrane.depth<h.depth {h=Contact(membrane.depth,membrane.n,3,0);}
    for(var s=-1.;s<=1.;s+=2.){
        for(var row=-1.;row<=1.;row+=1.){
            h=gill(o,d,h,t,s,row);
        }
        let eye=vec3f(0.093*s,0.059,0.261);
        h=egg(o,d,h,eye,vec3f(0.022,0.025,0.023),4);
        for(var f=-1.;f<=1.;f+=2.){
            let phase=t*4.89+s+f*1.74;
            let root=vec3f(0.066*s,-0.029,0.102*f-0.034);
            let wrist=root+vec3f(0.061*s,-0.063+0.016*sin(phase),0.052*cos(phase));
            let paw=wrist+vec3f(0.049*s,-0.023,0.054*f);
            h=link(o,d,h,root,wrist,0.025,0.019,1);
            h=link(o,d,h,wrist,paw,0.017,0.011,1);
            for(var j=-1.;j<=1.;j+=1.){
                let toe=paw+vec3f(s*j*0.021,-0.012,f*(0.031-0.009*abs(j)));
                h=link(o,d,h,paw,toe,0.008,0.005,1);
            }
        }
    }
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.57+0.214*sin(1.87*time));
    let xz=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(xz.x,ro.y-0.296-0.045*cos(2.79*time),xz.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=amphibian(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let lamp=normalize(vec3f(-0.49,0.74,0.84));
    let light=0.71+0.33*dot(n,lamp);
    let rim=pow(1.-clamp(-dot(d,n),0,1),2.);
    let spec=pow(max(0.,dot(reflect(d,n),lamp)),23.);
    let pink=vec3f(1.14,0.151,0.364);
    let lilac=vec3f(0.67,0.32,1.13);
    let blue=vec3f(0.149,0.78,1.09);
    let cream=vec3f(1.0,0.794,0.772);
    var col=fxFloor(ro,rd,vec3f(0.046,0.125,0.222),0.407);
    if h.kind==1 {
        let dots=smoothstep(0.71,0.83,noise3(p*91.0));
        col=mix(cream,vec3f(1.0,0.46,0.501),0.31+0.42*dots)*light+cream*(0.31*rim+0.21*spec);
        if p.z>0.221 {
            let blush=length((vec2f(abs(p.x),p.y)-vec2f(0.101,0.023))/vec2f(0.032,0.014));
            col=mix(col,pink,0.63*exp(-blush*blush));
            let smile=abs(p.y-0.016-7.91*p.x*p.x);
            if abs(p.x)<0.044 && smile<0.0034 {col=vec3f(0.36,0.057,0.149);}
        }
    }
    if h.kind==2 {
        let hue=mix(pink,lilac,0.47+0.47*sin(length(p)*24.1-4.21*time));
        col=hue*light+vec3f(0.96,0.45,0.69)*rim*0.59;
    }
    if h.kind==3 {col=mix(lilac,blue,0.54+0.37*sin(19.0*p.z+time))*light+cream*0.41*rim;}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.073,0.033,0.092));}
    if h.kind==4 {col+=vec3f(1.18)*smoothstep(0.867,0.951,dot(reflect(d,n),lamp));}
    for(var s=-1.;s<=1.;s+=2.){
        for(var row=-1.;row<=1.;row+=1.){
            let seed=4.0*time+s+row;
            let base=vec3f(0.109*s,0.052+0.043*row,0.111);
            let a=0.46+row*0.62+0.107*sin(seed);
            let tip=base+vec3f(s*cos(a),sin(a),-0.29)*(0.209-row*0.007);
            if dot(tip-o,d)<h.depth+0.011 {
                col+=cream*fxStar(tip-o,d,0.0061)*(0.31+0.31*cos(seed));
            }
        }
    }
    let floorDepth=fxPlane(ro,rd,vec3f(0,1,0),0.009);
    if floorDepth>0 && floorDepth<h.depth {
        let q=ro.xz+rd.xz*floorDepth;
        let f=fbm(q*11.17+vec2f(0.41,-0.35)*time);
        let wave=fxGlow(f-0.51,0.033);
        col+=blue*wave*exp(-11.74*dot(q,q))*0.59;
    }
    for(var j=0;j<41;j++){
        let f=f32(j);
        let age=fract(time*0.31+f*0.6174);
        let pos=fxPolar(f*6.93+age*0.41)*(0.196+0.191*fract(f*0.29));
        let v=vec3f(pos.x,-0.26+age*0.563,pos.y)-o;
        if dot(v,d)<h.depth {
            let r=0.008+0.016*fract(f*1.73);
            let glint=fxRay(v+r*vec3f(-0.39,0.47,0.26),d);
            col+=sin(3.14159*age)*(blue*fxGlow(fxRay(v,d)-r,0.00142)*0.43+cream*fxGlow(glint,0.0027)*0.72);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
