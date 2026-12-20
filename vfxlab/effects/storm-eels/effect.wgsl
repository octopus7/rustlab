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

fn route(u:f32,t:f32,side:f32)->vec3f {
    let a=t*1.64-u*2.604+side*3.141593;
    let r=0.278+0.039*cos(11.61*u-t*3.1+side);
    return vec3f(fxPolar(a)*r,0.117*sin(2.13*t-8.26*u+3.14*side));
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(0.246+0.119*sin(time));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x,ro.y-0.309,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var h=Contact(9,d,0,0);
    h=egg(o,d,h,vec3f(0),vec3f(0.103),5);
    for(var j=0;j<2;j++){
        let side=f32(j);
        let start=route(0.,time,side);
        let tangent=normalize(start-route(0.011,time,side));
        let radial=normalize(vec3f(start.xy,0));
        let lateral=normalize(cross(tangent,radial));
        h=egg(o,d,h,start,vec3f(0.074),j+7);
        h=link(o,d,h,start,start+tangent*0.071,0.069,0.039,j+7);
        for(var s=-1.;s<=1.;s+=2.){
            let eye=start+radial*0.028+tangent*0.034+lateral*0.049*s;
            h=egg(o,d,h,eye,vec3f(0.018),3);
            h=egg(o,d,h,eye+lateral*0.014*s,vec3f(0.009),4);
            let fin=start-lateral*0.047*s;
            h=link(o,d,h,fin,fin-tangent*0.106-lateral*0.078*s,0.019,0.001,6);
        }
        var last=start;
        var r=0.066;
        for(var i=1;i<=59;i++){
            let u=f32(i)/59.;
            let p=route(u,time,side);
            let radius=0.005+0.061*(1.-u);
            let body=link(o,d,h,last,p,r,radius,j+1);
            if body.depth<h.depth {h=body;h.u=u+(body.u-1.)/59.;}
            if i%2==0 {
                let tip=p+normalize(vec3f(p.xy,0))*radius*1.72-normalize(last-p)*0.031;
                h=link(o,d,h,p,tip,radius*0.53,0.001,6);
            }
            last=p;
            r=radius;
        }
    }
    let n=h.normal;
    let p=o+d*h.depth;
    let blue=vec3f(0.044,0.787,1.09);
    let rose=vec3f(1.11,0.086,0.519);
    let white=vec3f(0.846,0.93,1.04);
    let light=0.67+0.32*dot(n,normalize(vec3f(-0.51,0.81,0.62)));
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    var col=fxFloor(ro,rd,vec3f(0.094,0.047,0.187),0.358);
    if h.kind==1 || h.kind==2 || h.kind>=7 {
        let wave=select(pow(0.5+0.5*sin(h.u*99.71-3.24*time+1.41*n.z),4.),0.39+0.26*noise3(p*91.),h.kind>=7);
        let hue=select(blue,rose,h.kind==2 || h.kind==8);
        col=hue*light*(0.73+0.41*wave)+white*rim*0.47;
    }
    if h.kind==3 {col=vec3f(1.27,0.757,0.134);}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.031,0.029,0.043));}
    if h.kind==5 {col=fxBrass(n,d,mix(blue,rose,0.5+0.5*n.y))+white*(0.23+0.47*rim);}
    if h.kind==6 {col=white*light+blue*rim;}
    for(var j=0;j<8;j++){
        let f=f32(j);
        let source=route(0.073*f,time,fract(f*0.5)*2.);
        var last=source;
        var bolt=vec3f(0);
        for(var k=1;k<=12;k++){
            let u=f32(k)/12.;
            let jitter=vec3f(noise2(vec2f(f+u*13.72,14.41*time)),noise2(vec2f(u*41.3,17.41*time+f)),0.5)-vec3f(0.5);
            let point=source*(1.-u)+jitter*0.072;
            let tr=fxTrail(o,d,last,point);
            if tr.z<h.depth {
                bolt=max(bolt,mix(select(blue,rose,j%2==1),white,u)*fxGlow(tr.x,0.0026));
            }
            last=point;
        }
        col+=bolt*(0.65+0.33*cos(f*5.3+time*6.31));
    }
    if dot(-o,d)<h.depth+0.104 {col+=white*fxGlow(fxRay(o,d)-0.101,0.0031)*0.52;}
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
