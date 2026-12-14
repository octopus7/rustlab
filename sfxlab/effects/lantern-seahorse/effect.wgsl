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

fn line(u:f32,t:f32)->vec3f {
    let a=0.29-7.69*u;
    let spiral=fxPolar(a)*(0.115-0.096*u);
    let center=vec2f(-0.184,-0.142);
    let swing=fxRotate(0.119*cos(2.89*t));
    let q=swing*(center+spiral);
    return vec3f(q.x,q.y,0.053*sin(3.97*t-4.73*u)*u);
}

fn courier(o:vec3f,d:vec3f,t:f32)->Contact {
    let belly=vec3f(0,0.019,0);
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,belly,vec3f(0.109,0.128,0.103),1);
    let collar=vec3f(0,0.137,0);
    let head=vec3f(0.038,0.254,0);
    h=egg(o,d,h,collar,vec3f(0.074,0.026,0.074),2);
    h=egg(o,d,h,vec3f(0,-0.096,0),vec3f(0.078,0.029,0.078),2);
    h=link(o,d,h,collar,head,0.048,0.067,3);
    h=egg(o,d,h,head,vec3f(0.109,0.079,0.078),3);
    let snout=head+vec3f(0.197,-0.085,0);
    h=link(o,d,h,head+vec3f(0.066,-0.017,0),snout,0.044,0.021,3);
    h=egg(o,d,h,snout,vec3f(0.024,0.031,0.031),2);
    h=egg(o,d,h,snout+vec3f(0.018,-0.011,0),vec3f(0.009,0.018,0.018),4);
    for(var s=-1.;s<=1.;s+=2.){
        let eye=head+vec3f(0.037,0.009,s*0.066);
        h=egg(o,d,h,eye,vec3f(0.026),2);
        h=egg(o,d,h,eye+vec3f(0.008,0.0,s*0.013),vec3f(0.018),4);
        let ear=head+vec3f(-0.022,0.045,0.032*s);
        h=link(o,d,h,ear,ear+vec3f(-0.097,0.077,0.054*s),0.025,0.002,2);
        for(var i=0;i<6;i++){
            let u=f32(i)/5.;
            let root=vec3f(-0.069,0.102-u*0.149,0.031*s);
            let rear=root+vec3f(-0.09-0.11*sin(3.14*u),0.091+0.041*cos(u*3.14),s*(0.092+0.064*cos(7.33*t-3.79*u)));
            h=link(o,d,h,root,rear,0.022,0.002,5);
        }
    }
    for(var i=0;i<7;i++){
        let u=f32(i)/6.;
        let root=vec3f(-0.026,0.315-0.194*u,0);
        h=link(o,d,h,root,root+vec3f(-0.084,0.061-0.031*u,0),0.022,0.001,5);
    }
    var prev=vec3f(0,-0.098,0);
    var rad=0.044;
    for(var i=0;i<=57;i++){
        let u=f32(i)/57.;
        let p=line(u,t);
        let r=0.041-0.036*u;
        h=link(o,d,h,prev,p,rad,r,3);
        if i%6==0 {h=egg(o,d,h,p,vec3f(r*1.136),2);}
        rad=r;
        prev=p;
    }
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(-0.29+0.18*sin(time*1.88));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let y=0.309+0.026*cos(time*2.21);
    let o=vec3f(a.x,ro.y-y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=courier(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let light=normalize(vec3f(0.47,0.75,0.66));
    let shade=0.71+0.35*dot(n,light);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let glint=pow(max(0.,dot(reflect(d,n),light)),22.);
    let gold=vec3f(1.22,0.67,0.138);
    let blue=vec3f(0.115,0.85,1.13);
    let lamp=vec3f(0,0.019,0);
    var col=fxFloor(ro,rd,vec3f(0.182,0.121,0.056),0.313);
    if h.kind==1 {
        let panel=fxFold(p.xz,11.);
        let bars=1.-smoothstep(0.003,0.0045,abs(panel.y));
        let pulse=0.7+0.3*cos(4.15*time);
        let glow=mix(vec3f(1.26,0.29,0.018),vec3f(1.85,1.34,0.45),exp(-95.*(p.y-0.019)*(p.y-0.019)));
        col=mix(glow*(pulse+0.34-rim*0.54),fxBrass(n,d,gold)*0.67,bars);
    }
    if h.kind==2 {col=fxBrass(n,d,gold)+0.15*gold;}
    if h.kind==3 {
        let scales=pow(noise3(p*139.),3.);
        col=mix(vec3f(0.17,0.089,0.52),vec3f(0.68,0.208,0.71),0.47+0.41*sin(24.*p.y))*shade;
        col+=blue*(rim*0.59+scales*0.49)+vec3f(0.34*glint);
    }
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.028,0.041,0.081))+vec3f(1.1*glint);}
    if h.kind==5 {col=mix(vec3f(0.21,0.17,0.64),blue,h.u)*shade+blue*0.46*rim;}
    if dot(lamp-o,d)<h.depth+0.133 {
        col+=gold*fxGlow(fxRay(lamp-o,d),0.079)*0.18;
    }
    // Translucent rays between the articulated pectoral spines.
    for(var side=-1.;side<=1.;side+=2.){
        for(var j=0;j<25;j++){
            let u=f32(j)/24.;
            let root=vec3f(-0.069,0.102-u*0.149,0.031*side);
            let span=vec3f(-0.09-0.11*sin(3.14*u),0.091+0.041*cos(u*3.14),side*(0.092+0.064*cos(7.33*time-3.79*u)));
            let v=fxTrail(o,d,root,root+span*0.91);
            if v.z<h.depth {
                col+=blue*fxGlow(v.x,0.004)*(0.087+0.12*v.y);
            }
        }
    }
    for(var i=0;i<47;i++){
        let f=f32(i);
        let age=fract(time*0.41+f*0.8612);
        let a0=fxPolar(f*2.69+age*1.38)*(0.171+0.185*fract(f*0.258));
        let drop=vec3f(a0.x,-0.204+age*0.603,a0.y);
        if dot(drop-o,d)<h.depth {
            let sparkle=fxStar(drop-o,d,0.0033+0.003*fract(f*0.933));
            col+=mix(blue,gold,fract(f*0.633))*sparkle*sin(3.14159*age)*0.74;
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
