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

fn lotus(o:vec3f,d:vec3f,prev:Contact,t:f32)->Contact {
    var h=prev;
    let bud=vec3f(0.209,-0.156,0);
    let petal=0.5+0.5*cos(2.51*t+1.17);
    for(var i=0;i<26;i++){
        let f=f32(i%13);
        let inner=i>=13;
        let axis=fxPolar(f*fxTau/13.+select(0.,0.241,inner));
        let radius=select(0.139,0.087,inner)+0.039*petal;
        let lift=select(0.089,0.137,inner)-0.056*petal;
        let joint=bud+vec3f(axis.x*radius*0.46,lift*0.27,axis.y*radius*0.46);
        let end=bud+vec3f(axis.x*radius,lift,axis.y*radius);
        let kind=select(6,7,inner);
        h=link(o,d,h,bud,joint,0.029,0.031,kind);
        h=link(o,d,h,joint,end,0.031,0.002,kind);
    }
    h=egg(o,d,h,bud+vec3f(0,0.051,0),vec3f(0.061,0.038,0.061),5);
    h=link(o,d,h,bud,vec3f(0.164,-0.267,-0.017),0.016,0.009,1);
    return h;
}

fn bird(o:vec3f,d:vec3f,t:f32)->Contact {
    let s=sin(t*2.51);
    let root=vec3f(-0.115+0.037*s,0.088-0.046*s,0.006);
    let head=root+vec3f(0.105,0.053,0);
    let chest=root+vec3f(0.057,-0.009,0);
    let rump=root+vec3f(-0.086,-0.083,0);
    let bill=head+vec3f(0.188,-0.163-0.066*s,0);
    var h=Contact(10,d,0,0);
    h=link(o,d,h,rump,root,0.051,0.097,1);
    h=link(o,d,h,root,head,0.079,0.076,1);
    h=egg(o,d,h,chest,vec3f(0.083,0.091,0.086),2);
    h=egg(o,d,h,head,vec3f(0.079,0.078,0.083),1);
    h=egg(o,d,h,head-vec3f(0.006,0.062,0),vec3f(0.072,0.051,0.066),3);
    h=link(o,d,h,head,bill,0.022,0.002,4);
    for(var side=-1.;side<=1.;side+=2.){
        let eye=head+vec3f(0.027,0.014,side*0.073);
        h=egg(o,d,h,eye,vec3f(0.016),4);
        let shoulder=root+vec3f(0.,0.052,0.044*side);
        for(var j=0;j<16;j++){
            let u=f32(j)/15.;
            let phase=t*16.35-0.93*u;
            let flap=0.471+0.879*sin(phase);
            let l=(1.0-u*u*0.419)*0.264;
            let tip=shoulder+vec3f(-0.175*u+0.053*cos(phase),l*sin(flap)-0.117*u,l*cos(flap)*side);
            let joint=mix(shoulder,tip,0.62)+vec3f(0.018,0.047,0);
            let vane=link(o,d,h,shoulder,joint,0.031,0.021,8);
            let plume=link(o,d,vane,joint,tip,0.021,0.002,8);
            if plume.depth<h.depth {h=plume;h.u=u;}
        }
    }
    for(var j=-4;j<=4;j++){
        let f=f32(j);
        let tip=rump+vec3f(-0.136,-0.13+0.009*f*f+0.044*cos(4.2*t+f*0.21),0.023*f);
        h=link(o,d,h,rump,tip,0.027,0.002,8);
    }
    return lotus(o,d,h,t);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(-0.24+0.145*sin(1.21*time));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x,ro.y-0.289,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=bird(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let lamp=normalize(vec3f(-0.316,0.914,0.714));
    let glint=pow(max(0.,dot(reflect(d,n),lamp)),19.);
    let light=0.71+0.39*dot(n,lamp);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let gold=vec3f(1.12,0.697,0.142);
    let neon=vec3f(0.043,0.994,0.681);
    let blue=vec3f(0.073,0.317,0.939);
    let pink=vec3f(1.07,0.176,0.361);
    let ivory=vec3f(1.02,0.824,0.786);
    var col=fxFloor(ro,rd,vec3f(0.161,0.052,0.071),0.376);
    if h.kind==1 || h.kind==8 {
        let shift=0.49+0.49*cos(4.47*h.u+3.11*n.y+time);
        let hue=mix(blue,neon,shift);
        let barb=pow(noise3(p*172.),2.);
        col=hue*(light+0.34*barb)+neon*rim*0.48+vec3f(0.34*glint);
    }
    if h.kind==2 {col=ivory*light;}
    if h.kind==3 {col=pink*light+rim*gold*0.43;}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.048,0.036,0.094))+vec3f(glint);
        if p.x>0.094 {col+=gold*0.43;}}
    if h.kind==5 {col=gold*1.39;}
    if h.kind==6 || h.kind==7 {
        let bloom=mix(pink,ivory,0.7*clamp(h.u,0.,1.));
        col=bloom*light+0.37*rim*pink+0.16*gold;
    }
    let bud=vec3f(0.209,-0.079,0);
    if dot(bud-o,d)<h.depth+0.024 {col+=gold*fxStar(bud-o,d,0.019);}
    for(var i=0;i<59;i++){
        let f=f32(i);
        let age=fract(time*0.43+f*0.618);
        let cloud=fxPolar(f*7.41+age*2.86)*(0.059+age*0.201);
        let c=bud+vec3f(cloud.x-0.17*age,0.443*age,cloud.y);
        if dot(c-o,d)<h.depth {
            col+=mix(gold,pink,fract(f*0.638))*fxStar(c-o,d,0.0022+0.0019*fract(f*0.331))*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
