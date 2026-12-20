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

fn horn(t:f32)->vec3f {
    return vec3f(0.,0.227+0.036*sin(4.31*t),0.368);
}

fn rhino(o:vec3f,d:vec3f,t:f32)->Contact {
    let dip=0.036*sin(4.31*t);
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,vec3f(0,0.019,-0.074),vec3f(0.169,0.151,0.242),1);
    h=egg(o,d,h,vec3f(0,0.056,0.052),vec3f(0.184,0.161,0.126),2);
    h=egg(o,d,h,vec3f(0,0.026,-0.201),vec3f(0.178,0.141,0.131),2);
    let head=vec3f(0,0.029+dip,0.18);
    h=egg(o,d,h,head,vec3f(0.136,0.127,0.113),1);
    h=egg(o,d,h,head+vec3f(0,-0.068,0.105),vec3f(0.104,0.086,0.096),1);
    let a=head+vec3f(0,-0.017,0.112);
    let b=head+vec3f(0,0.121,0.144);
    h=link(o,d,h,a,b,0.063,0.033,3);
    h=link(o,d,h,b,horn(t),0.033,0.002,3);
    h=link(o,d,h,head+vec3f(0,0.086,0.071),head+vec3f(0,0.172,0.089),0.028,0.002,3);
    for(var s=-1.;s<=1.;s+=2.){
        let ear=head+vec3f(0.086*s,0.083,-0.029);
        h=link(o,d,h,ear,ear+vec3f(0.071*s,0.086,-0.006),0.032,0.009,1);
        h=egg(o,d,h,head+vec3f(0.093*s,0.019,0.079),vec3f(0.018,0.012,0.017),4);
        h=egg(o,d,h,head+vec3f(0.051*s,-0.061,0.184),vec3f(0.018,0.022,0.011),5);
        for(var k=-1.;k<=1.;k+=2.){
            let phase=6.73*t+s*1.36+k;
            let root=vec3f(0.113*s,-0.046,-0.061+k*0.139);
            let knee=root+vec3f(0.019*s,-0.086+0.017*cos(phase),0.061*sin(phase));
            let foot=knee+vec3f(0,-0.093+0.019*cos(phase),0.043*sin(phase+1.41));
            h=link(o,d,h,root,knee,0.067,0.053,1);
            h=link(o,d,h,knee,foot,0.056,0.042,2);
            h=egg(o,d,h,foot,vec3f(0.058,0.031,0.061),5);
            h=egg(o,d,h,knee,vec3f(0.058,0.013,0.058),4);
        }
    }
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(-0.893+0.23*sin(1.28*time));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x,ro.y-0.291-0.021*cos(time*6.73),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=rhino(o,d,time);
    let n=h.normal;
    let p=o+d*h.depth;
    let light=0.71+0.33*dot(n,normalize(vec3f(-0.49,0.74,0.65)));
    let rim=pow(1.-clamp(-dot(d,n),0.,1.),2.);
    let cyan=vec3f(0.135,0.81,1.16);
    let purple=vec3f(0.63,0.217,1.17);
    var col=fxFloor(ro,rd,vec3f(0.071,0.091,0.232),0.359);
    if h.kind==1 {
        col=vec3f(0.33,0.31,0.42)*light*(0.83+0.31*noise3(p*107.))+cyan*rim*0.35;
    }
    if h.kind==2 {
        let q=abs(p.z+0.072);
        let band=fxGlow(q-0.128,0.0034);
        let crest=fxGlow(q-0.102-0.018*abs(cos(p.y*33.0)),0.0026);
        col=fxBrass(n,d,vec3f(0.19,0.147,0.39))+0.24*purple*rim+cyan*(band+0.74*crest);
    }
    if h.kind==3 {col=vec3f(0.68,0.913,1.0)*light+fxBrass(n,d,cyan)*0.36;}
    if h.kind==4 {col=cyan*(1.27+0.23*sin(6.31*time));}
    if h.kind==5 {col=fxBrass(n,d,vec3f(0.151,0.124,0.196));}
    let floorHit=fxPlane(ro,rd,vec3f(0.,1.,0.),0.009);
    if floorHit>0 && floorHit<h.depth {
        let q=ro.xz+rd.xz*floorHit;
        let v=angle*q;
        let age=fract(v.y*4.+2.11*time);
        let track=fxGlow(abs(v.x)-0.132,0.018);
        col+=cyan*track*exp(-12.*dot(v,v))*sin(3.141593*age)*(1.-age)*0.74;
    }
    let source=horn(time);
    if dot(source-o,d)<h.depth+0.018 {
        col+=cyan*(fxStar(source-o,d,0.014)+fxGlow(fxRay(source-o,d)-0.051,0.003));
    }
    for(var j=0;j<6;j++){
        let f=f32(j);
        var last=source;
        var arc=vec3f(0);
        let side=select(-1.,1.,j%2==1);
        for(var i=1;i<=25;i++){
            let u=f32(i)/25.;
            let jitter=vec3f(noise2(vec2f(23.9*u+f,17.2*time)),noise2(vec2f(91.73*u,19.11*time+f)),0.5)-vec3f(0.5);
            let x=side*mix(0.06*f,0.291,0.63)*sin(u*2.63);
            let y=mix(source.y,0.023-0.057*f,u)+0.121*sin(3.14*u);
            let end=vec3f(x,y,0.368-u*0.762)+jitter*0.087*sqrt(u);
            let tr=fxTrail(o,d,last,end);
            if tr.z<h.depth {
                let hue=mix(cyan,purple,u);
                arc=max(arc,hue*fxGlow(tr.x,0.0023+0.002*fract(f*0.39))*(1.-u));
            }
            last=end;
        }
        col+=arc*(0.71+0.29*cos(7.21*time+f*1.67));
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
