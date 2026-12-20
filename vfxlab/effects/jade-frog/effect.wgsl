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

fn frog(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    let lift=0.037*sin(3.29*t);
    let breath=0.5+0.49*cos(3.29*t);
    let head=vec3f(0,0.216+lift,0.062);
    h=egg(o,d,h,vec3f(0,0.142,-0.023),vec3f(0.171,0.143,0.158),1);
    h=egg(o,d,h,head,vec3f(0.196,0.111,0.145),1);
    h=egg(o,d,h,head-vec3f(0,0.047,0),vec3f(0.184,0.086,0.131),2);
    let sac=vec3f(0,0.118+0.61*lift,0.114);
    h=egg(o,d,h,sac,vec3f(0.087,0.072,0.067)*(1.+0.571*breath),3);
    for(var side=-1.;side<=1.;side+=2.){
        let eye=head+vec3f(0.112*side,0.082,0.042);
        h=egg(o,d,h,eye,vec3f(0.074,0.089,0.068),1);
        h=egg(o,d,h,eye+vec3f(0,0.009,0.041),vec3f(0.058,0.058,0.043),3);
        h=egg(o,d,h,eye+vec3f(0,0.012,0.074),vec3f(0.042,0.014,0.016),4);
        let knee=vec3f(side*0.19,0.112,-0.049);
        let heel=vec3f(side*0.228,0.051,-0.177);
        let toe=vec3f(side*0.256,0.031,0.037);
        h=link(o,d,h,vec3f(side*0.069,0.074,-0.078),knee,0.061,0.069,1);
        h=link(o,d,h,knee,heel,0.056,0.036,1);
        h=link(o,d,h,heel,toe,0.025,0.015,2);
        let fore=vec3f(side*0.132,0.041,0.176);
        h=link(o,d,h,head+vec3f(0.114*side,-0.041,0),fore,0.036,0.023,1);
        for(var j=-1.;j<=1.;j+=1.){
            let digit=fore+vec3f(j*0.036,-0.013,0.062-0.013*abs(j));
            h=link(o,d,h,fore,digit,0.012,0.008,2);
            h=egg(o,d,h,digit,vec3f(0.013),2);
        }
    }
    let flower=vec3f(-0.274,0.046,0.125);
    for(var i=0;i<11;i++){
        let a=fxPolar(f32(i)*fxTau/11.);
        let p=flower+vec3f(a.x*0.079,0.051+lift*0.47,a.y*0.079);
        h=link(o,d,h,flower,p,0.027,0.004,5);
    }
    h=egg(o,d,h,flower+vec3f(0,0.029,0),vec3f(0.031),3);
    let pad=egg(o,d,h,vec3f(0),vec3f(0.393,0.024,0.349),6);
    if pad.kind==6 {
        let spot=fxRotate(0.32)*(o+d*pad.depth).xz;
        if spot.y>0. && abs(spot.x)<0.126*spot.y {return h;}
    }
    return pad;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.131+0.233*sin(time*1.31));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.133-0.024*cos(time*3.29),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=frog(o,d,time);
    let n=h.normal;
    let p=o+d*h.depth;
    let lamp=normalize(vec3f(-0.51,0.76,0.62));
    let light=0.67+0.37*dot(n,lamp);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let glint=pow(max(0.,dot(reflect(d,n),lamp)),21.);
    let jade=vec3f(0.091,0.941,0.513);
    let gold=vec3f(1.14,0.629,0.073);
    let rose=vec3f(1.08,0.194,0.414);
    var col=fxFloor(ro,rd,vec3f(0.051,0.161,0.104),0.407);
    if h.kind==1 {
        let flecks=fbm3(p*55.31);
        col=mix(vec3f(0.044,0.34,0.185),jade,0.7*flecks)*light+0.53*jade*rim+vec3f(0.32*glint);
        let nose=length((vec2f(abs(p.x),p.y)-vec2f(0.032,0.243+0.037*sin(3.29*time)))/vec2f(0.006,0.008));
        if p.z>0.18 && nose<1.0 {col=vec3f(0.026,0.184,0.081);}
        let smile=abs(p.y-0.19-0.037*sin(3.29*time)-0.71*p.x*p.x);
        if p.z>0.139 && smile<0.0042 {col=vec3f(0.033,0.084,0.038);}
    }
    if h.kind==2 {col=vec3f(0.65,0.89,0.33)*light;}
    if h.kind==3 {col=fxBrass(n,d,gold)+gold*0.37;}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.035,0.058,0.071))+vec3f(glint);}
    if h.kind==5 {col=rose*light+vec3f(0.66*rim);}
    if h.kind==6 {
        let vein=fxFold(p.xz,26.);
        col=(vec3f(0.046,0.341,0.173)*light+jade*fxGlow(vein.y,0.0024)*0.31)*smoothstep(0.048,0.29,length(p.xz));
    }
    let base=fxPlane(ro,rd,vec3f(0,1,0),0.013);
    if base>0 && base<h.depth {
        let r=length(ro.xz+rd.xz*base);
        let age=fract(time*0.64);
        col+=jade*fxGlow(r-0.19-0.272*age,0.0043)*(1.-age);
    }
    for(var i=0;i<15;i++){
        let f=f32(i);
        let age=fract(time*0.47+f/15.);
        let angle=f*2.4+time*0.624;
        let xz=fxPolar(angle)*(0.261+0.103*sin(1.69*f));
        let center=vec3f(xz.x,0.025+age*0.511,xz.y);
        let gate=smoothstep(0.124,0.263,abs(xz.x)+0.031)+smoothstep(0.394,0.46,center.y);
        let axis=normalize(vec3f(fxPolar(3.31*time+f),0.64+0.37*sin(f*1.71+time)));
        let u=normalize(cross(axis,vec3f(0,0,1)));
        let v=cross(axis,u);
        let z=fxPlane(o-center,d,axis,0);
        if z<=0 || z>h.depth {continue;}
        let q=o+d*z-center;
        let uv=abs(vec2f(dot(u,q),dot(v,q)));
        let size=(0.038*sin(3.14159*age)+0.001)*clamp(gate,0.012,1.0);
        let r=length(uv)/size;
        if r<1. && max(uv.x,uv.y)>size*0.273 {
            let normal=axis*(-sign(dot(axis,d)));
            col=fxBrass(normal,d,gold)+gold*(0.28+0.41*fxGlow(r-0.83,0.04));
        }
        col+=gold*fxGlow(r-1.,0.071)*0.63;
        col+=gold*fxStar(center-o,d,size*0.213)*0.48;
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
