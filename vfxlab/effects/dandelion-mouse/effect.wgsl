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
    let yaw=fxRotate(0.36+0.31*sin(time*1.63));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.287-0.032*sin(time*2.41),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let center=vec3f(0.126*sin(2.13*time),-0.096,0.);
    let head=center+vec3f(0,0.056,0.051);
    let bloom=vec3f(-center.x*0.34-0.063,0.244,0.113);
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,center-vec3f(0,0.034,0),vec3f(0.084,0.096,0.078),1);
    h=egg(o,d,h,center+vec3f(0,-0.039,0.049),vec3f(0.063,0.078,0.042),2);
    h=egg(o,d,h,head,vec3f(0.098,0.081,0.079),1);
    h=link(o,d,h,head,head+vec3f(0,-0.013,0.097),0.066,0.027,2);
    h=egg(o,d,h,head+vec3f(0,-0.012,0.121),vec3f(0.016),3);
    let grip=center+vec3f(-0.134,0.104,0.137);
    h=link(o,d,h,bloom,grip,0.005,0.009,4);
    h=egg(o,d,h,bloom,vec3f(0.037),5);
    for(var s=-1.;s<=1.;s+=2.){
        for(var j=-1.;j<=1.;j+=1.){
            h=link(o,d,h,head+vec3f(0.018*s,-0.017,0.102),
                head+vec3f(0.109*s,-0.022+j*0.024,0.147),0.0014,0.00057,2);
        }
        let ear=head+vec3f(0.081*s,0.051,-0.016);
        h=egg(o,d,h,ear,vec3f(0.058,0.061,0.036),1);
        h=egg(o,d,h,ear+vec3f(0,0.,0.022),vec3f(0.043,0.046,0.021),3);
        h=egg(o,d,h,head+vec3f(0.051*s,0.013,0.068),vec3f(0.013,0.018,0.012),6);
        let hand=select(grip,center+vec3f(0.141,0.016*sin(time*5.),0.073),s>0);
        h=link(o,d,h,center+vec3f(0.061*s,-0.012,0.),hand,0.023,0.014,1);
        h=egg(o,d,h,hand,vec3f(0.026),3);
        h=egg(o,d,h,center+vec3f(0.046*s,-0.121,0.029*s*cos(time*4.2)),vec3f(0.029,0.021,0.046),3);
    }
    var start=center-vec3f(0,0.083,0);
    for(var i=1;i<=31;i++){
        let u=f32(i)/31.;
        let end=center+vec3f(0.192*u+0.084*sin(u*5.8+time*3.11)*u,-0.083+0.076*u*sin(6.12*u),-0.276*u);
        h=link(o,d,h,start,end,0.008,0.008,3);
        start=end;
    }
    let n=h.normal;
    let p=o+d*h.depth;
    let sun=normalize(vec3f(-0.39,0.74,0.63));
    let light=0.71+0.37*dot(n,sun);
    let gold=vec3f(1.12,0.76,0.187);
    let cream=vec3f(1.06,0.917,0.713);
    var col=fxFloor(ro,rd,vec3f(0.175,0.15,0.057),0.321);
    if h.kind==1 {col=vec3f(0.67,0.609,0.713)*light*(0.81+0.41*noise3(p*241.));}
    if h.kind==2 {col=cream*light;}
    if h.kind==3 {col=vec3f(1.,0.43,0.54)*light;}
    if h.kind==4 {col=vec3f(0.46,0.721,0.142)*light;}
    if h.kind==5 {col=gold*1.28;}
    if h.kind==6 {col=fxBrass(n,d,vec3f(0.061,0.038,0.072))+vec3f(pow(max(0.,dot(reflect(d,n),sun)),14.));}
    for(var j=0;j<132;j++){
        let f=f32(j);
        let y=2.*f/131.-1.;
        let q=fxPolar(f*2.39996+0.81*time)*sqrt(max(0.,1.-y*y));
        let dir=vec3f(q.x,y,q.y);
        let axis=bloom+dir*(0.149+0.009*sin(time*3.3+f));
        let v=fxTrail(o,d,bloom,axis);
        if v.z<h.depth {
            col+=cream*fxGlow(v.x,0.00081)*v.y*0.39;
            col+=cream*fxStar(axis-o,d,0.0038)*0.51;
        }
    }
    for(var i=0;i<23;i++){
        let f=f32(i);
        let age=fract(f*0.631+time*0.34);
        let side=select(-1.,1.,i%2==1);
        let c=vec3f(side*(0.141+0.243*age),0.269-age*0.476+0.041*sin(f),0.24*cos(8.64*f+age));
        let v=fxTrail(o,d,c,c+vec3f(0.017,0.037,0.014));
        if v.z<h.depth {
            col+=gold*fxGlow(v.x,0.0019)*sin(3.14*age);
            col+=cream*fxGlow(fxRay(c-o,d),0.006)*sin(3.14*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
