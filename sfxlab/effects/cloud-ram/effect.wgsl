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

fn ram(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,vec3f(0,0,-0.078),vec3f(0.179,0.151,0.212),1);
    for(var i=0;i<61;i++){
        let f=f32(i);
        let y=2.0*f/60.0-1.0;
        let a=2.399963*f;
        let s=sqrt(max(0.,1.-y*y));
        let c=vec3f(0.146*s*cos(a),0.117*y,-0.077+0.161*s*sin(a));
        let r=0.059+0.012*sin(7.16*f+2.72*t);
        h=egg(o,d,h,c,vec3f(r),1);
    }
    let head=vec3f(0,0.011,0.129);
    h=egg(o,d,h,head,vec3f(0.111,0.124,0.117),2);
    h=egg(o,d,h,head+vec3f(0,-0.052,0.081),vec3f(0.081,0.055,0.064),2);
    h=egg(o,d,h,head+vec3f(0,-0.045,0.147),vec3f(0.024,0.013,0.009),4);
    for(var side=-1.0;side<=1.0;side+=2.0){
        h=egg(o,d,h,head+vec3f(0.053*side,0.011,0.101),vec3f(0.019,0.022,0.015),5);
        h=egg(o,d,h,head+vec3f(0.056*side,0.013,0.112),vec3f(0.014,0.005,0.008),2);
        h=egg(o,d,h,head+vec3f(0.067*side,-0.016,0.089),vec3f(0.025,0.008,0.01),4);
        let ear=head+vec3f(0.086*side,0.017,0.066);
        h=link(o,d,h,ear,ear+vec3f(0.081*side,-0.062+0.011*sin(t*3.4),0.037),0.024,0.008,2);
        var prev=head+vec3f(0.082*side,0.061,0.012);
        for(var i=1;i<=42;i++){
            let u=f32(i)/42.;
            let spiral=fxPolar(7.84*u+1.21)*(0.104-0.081*u);
            let point=head+vec3f((0.136+0.076*u)*side,0.05+spiral.x,spiral.y-0.023);
            let r=0.042-0.031*u;
            h=link(o,d,h,prev,point,r+0.00075,r,3);
            if i%3==0 {h=egg(o,d,h,point,vec3f(1.074*r),6);}
            prev=point;
        }
        for(var j=-1.;j<=1.;j+=2.){
            let a=t*4.42+j*side*1.22;
            let contact=vec3f(0.087*side,-0.088,-0.084+j*0.088);
            let toe=contact+vec3f(0.013*side,-0.117+0.017*cos(a),0.054*sin(a));
            h=link(o,d,h,contact,toe,0.033,0.021,2);
            h=egg(o,d,h,toe,vec3f(0.029,0.022,0.033),3);
        }
    }
    for(var i=-2;i<=2;i++){
        let f=f32(i);
        h=egg(o,d,h,head+vec3f(0.04*f,0.123-0.009*f*f,0.047),vec3f(0.05),1);
    }
    h=egg(o,d,h,vec3f(0.027*sin(t*4.41),0.038,-0.29),vec3f(0.059),1);
    return h;
}

fn spectral(u:f32)->vec3f {
    return 0.53+0.49*cos(6.28318*(u+vec3f(0.,0.667,0.333)));
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=fxRotate(-0.551+0.296*cos(time*1.89));
    let xz=a*ro.xz;
    let ray=a*rd.xz;
    let y=0.354+0.057*cos(time*4.42);
    let o=vec3f(xz.x,ro.y-y,xz.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let h=ram(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let lamp=normalize(vec3f(-0.57,0.83,0.42));
    let light=0.68+0.32*dot(n,lamp);
    let cream=vec3f(1,0.96,0.917);
    let gold=vec3f(1.03,0.63,0.16);
    let blue=vec3f(0.17,0.81,1.28);
    let rim=pow(1.0-clamp(-dot(n,d),0.,1.),2.);
    var col=fxFloor(ro,rd,vec3f(0.043,0.125,0.22),0.37);
    if h.kind==1 {
        let fiber=fbm3(p*193.);
        let cloud=mix(vec3f(0.39,0.51,0.81),cream,smoothstep(-0.13,0.093,p.y));
        col=cloud*(light+0.18*fiber)+cream*rim*0.31;
    }
    if h.kind==2 {col=vec3f(0.144,0.095,0.214)*light+blue*rim*0.31;}
    if h.kind==3 {col=fxBrass(n,d,gold)+gold*0.17;}
    if h.kind==4 {col=vec3f(0.98,0.4,0.62)*light;}
    if h.kind==5 {col=gold*1.38;}
    if h.kind==6 {col=fxBrass(n,d,vec3f(0.53,0.21,0.064))+0.17*gold;}
    var closest=vec4f(10,0,0,0);
    var start=vec3f(0.364,0.221,-0.12);
    for(var i=1;i<=48;i++){
        let a=3.14159265*f32(i)/48.;
        let c=fxPolar(a);
        let end=vec3f(0.364*c.x,0.221+0.429*c.y,-0.12+0.081*sin(2.*a));
        let h0=fxTrail(ro,rd,start,end);
        if h0.x<closest.x {
            let delta=ro+h0.z*rd-mix(start,end,h0.y);
            let arc=fxPolar(a-(1.0-h0.y)*3.14159265/48.);
            closest=vec4f(h0.x,dot(delta.xy,arc),h0.z,arc.y);
        }
        start=end;
    }
    if closest.z<h.depth {
        let hue=spectral(0.42-10.2*closest.y+0.031*sin(time*2.3+closest.w*4.0));
        let fade=smoothstep(0.0,0.62,closest.w);
        let strength=fade*(0.77*fxGlow(closest.x,0.033)+0.51*fxGlow(closest.x-0.043,0.002));
        col=mix(col,hue*1.14,clamp(strength*select(1.,0.42,h.kind!=0),0.,1.));
    }
    let floorHit=fxPlane(ro,rd,vec3f(0,1,0),0.005);
    for(var i=0;i<51;i++){
        let f=f32(i);
        let age=fract(time*1.67+f*0.619);
        let xz0=fxPolar(f*6.74)*vec2f(0.25,0.208)*sqrt(fract(f*2.457));
        let point=vec3f(xz0.x,(y-0.091)*(1.0-age*age)+0.009,xz0.y);
        let g=fxTrail(ro,rd,point,point+vec3f(0.,0.043*age,0.));
        if floorHit>0. && floorHit<h.depth && i<20 {
            let dist=length((ro+rd*floorHit).xz-xz0);
            col+=blue*0.41*fxGlow(dist-age*0.066,0.00173)*(1.0-age);
        }
        if g.z>h.depth {continue;}
        col+=blue*fxGlow(g.x,0.0028)*(1.-0.77*g.y)*sin(3.14159*age);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
