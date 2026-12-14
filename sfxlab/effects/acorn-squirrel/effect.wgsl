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

fn bush(u:f32,t:f32)->vec3f {
    let arc=fxPolar(-1.057+4.31*u);
    return vec3f(0.082*u*sin(3.1*t-2.74*u),0.052+0.203*arc.y,-0.244-0.141*arc.x);
}

fn squirrel(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    let bounce=0.02*sin(4.38*t);
    let head=vec3f(0,0.111+bounce,0.121);
    h=egg(o,d,h,vec3f(0,-0.069,0.026),vec3f(0.111,0.156,0.119),1);
    h=egg(o,d,h,vec3f(0,-0.075,0.079),vec3f(0.091,0.139,0.12),2);
    h=egg(o,d,h,head,vec3f(0.143,0.131,0.132),1);
    h=egg(o,d,h,head+vec3f(0,-0.027,0.144),vec3f(0.023,0.017,0.016),3);
    let nut=vec3f(0,-0.056+bounce,0.242);
    h=egg(o,d,h,nut,vec3f(0.051,0.071,0.049),4);
    h=egg(o,d,h,nut+vec3f(0,0.044,0),vec3f(0.058,0.027,0.056),5);
    h=link(o,d,h,nut+vec3f(0,0.052,0),nut+vec3f(0.016,0.098,0.047),0.008,0.004,5);
    let shoot=nut+vec3f(0.013,0.083,0.035);
    for(var s=-1.;s<=1.;s+=2.){
        let ear=head+vec3f(s*0.088,0.087,-0.03);
        h=link(o,d,h,ear,ear+vec3f(0.033*s,0.111,-0.044),0.043,0.002,1);
        h=egg(o,d,h,ear+vec3f(0.011*s,0.029,0.009),vec3f(0.016,0.028,0.02),2);
        h=egg(o,d,h,head+vec3f(0.049*s,-0.044,0.097),vec3f(0.071,0.055,0.043),2);
        h=egg(o,d,h,head+vec3f(0.077*s,0.021,0.106),vec3f(0.024,0.031,0.023),3);
        let elbow=vec3f(0.123*s,-0.073,0.129);
        let hand=nut+vec3f(0.052*s,-0.011,0.01);
        h=link(o,d,h,vec3f(0.072*s,0.021,0.049),elbow,0.039,0.033,1);
        h=link(o,d,h,elbow,hand,0.031,0.016,1);
        h=egg(o,d,h,hand,vec3f(0.026,0.036,0.028),2);
        h=egg(o,d,h,vec3f(0.081*s,-0.146,0.018),vec3f(0.077,0.093,0.087),1);
        h=egg(o,d,h,vec3f(0.091*s,-0.222,0.093),vec3f(0.051,0.034,0.091),2);
        h=link(o,d,h,shoot,shoot+vec3f(0.067*s,0.036+0.013*sin(t*4.31+s),0.025),0.017,0.001,6);
    }
    var start=vec3f(0,-0.151,-0.046);
    var radius=0.041;
    for(var i=0;i<=39;i++){
        let u=f32(i)/39.;
        let p=bush(u,t);
        let r=0.055+0.047*sin(3.48*u);
        let branch=link(o,d,h,start,p,radius,r,7);
        if branch.depth<h.depth {
            h=branch;
            h.u=u+(branch.u-1.)/39.;
        }
        start=p;
        radius=r;
    }
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.753+0.171*cos(time*2.21));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.296-0.024*sin(time*4.38),a.y-0.046);
    let d=vec3f(b.x,rd.y,b.y);
    let h=squirrel(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let sun=normalize(vec3f(-0.36,0.83,0.74));
    let light=0.67+0.33*dot(n,sun);
    let rim=pow(1.-clamp(-dot(n,d),0,1),2.);
    let gloss=pow(max(0.,dot(reflect(d,n),sun)),14.);
    let honey=vec3f(1.14,0.658,0.144);
    let leaf=vec3f(0.47,1.04,0.17);
    let rust=vec3f(0.81,0.287,0.073);
    let cream=vec3f(1.,0.813,0.561);
    var col=fxFloor(ro,rd,vec3f(0.161,0.125,0.043),0.348);
    if h.kind==1 || h.kind==7 || h.kind==2 {
        let fur=0.77+0.36*noise3(p*224.11);
        var coat=select(rust,cream,h.kind==2);
        if h.kind==7 {
            let stripe=abs(sin(11.7*h.u-0.34));
            coat=mix(rust,cream,smoothstep(0.73,0.97,stripe)*0.41+0.31*smoothstep(0.79,0.94,h.u));
        }
        col=coat*light*fur+honey*rim*0.32;
    }
    if h.kind==3 {col=fxBrass(n,d,vec3f(0.114,0.047,0.033))+vec3f(gloss);}
    if h.kind==4 {col=fxBrass(n,d,honey)+honey*0.46;}
    if h.kind==5 {col=vec3f(0.408,0.153,0.044)*light*(0.71+0.61*noise3(p*166.));}
    if h.kind==6 {col=leaf*light;}
    let nut=vec3f(0,-0.056+0.02*sin(4.38*time),0.242);
    if dot(nut-o,d)<h.depth+0.061 {col+=honey*fxStar(nut-o,d,0.021)*0.42;}
    for(var j=0;j<29;j++){
        let f=f32(j);
        let u=fract(0.294*time+f*0.619);
        let orbit=fxPolar(time+f*1.78)*(0.36+0.034*cos(f*3.4));
        let c=vec3f(orbit.x,0.311-0.549*u,orbit.y);
        let axis=normalize(vec3f(fxPolar(time*3.4+f),0.41));
        let z=fxPlane(o-c,d,axis,0.);
        if z<=0 || z>h.depth {continue;}
        let x=normalize(cross(axis,vec3f(0,0,1)));
        let v=o+d*z-c;
        let uv=abs(vec2f(dot(v,x),dot(v,cross(axis,x))))/vec2f(0.027,0.013);
        let edge=length(uv)+0.46*uv.x*uv.y;
        if edge<1. {
            let tint=mix(leaf,honey,fract(0.63*f));
            col=mix(col,tint*(0.74+0.3*fxGlow(uv.y,0.07)),sin(3.14159*u));
        }
        col+=honey*fxGlow(edge,0.57)*0.25*sin(3.14159*u);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
