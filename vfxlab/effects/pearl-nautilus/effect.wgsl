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
    let rot=fxRotate(-0.447+0.219*sin(time*1.81));
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y-0.315-0.027*cos(time*2.58),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var h=Contact(10,d,0,0);
    let center=vec3f(-0.123,0.081,0.);
    let r=vec3f(0.232,0.234,0.124);
    h=egg(o,d,h,center,r,1);
    for(var s=-1.;s<=1.;s+=2.){
        var last=center+vec3f(0,0,s*r.z);
        for(var i=1;i<=52;i++){
            let u=f32(i)/52.;
            let angle=fxPolar(11.81*u+0.57);
            let end=center+vec3f(r.xy*angle*u*0.966,s*r.z*sqrt(1.-0.933*u*u));
            h=link(o,d,h,last,end,0.006,0.006,2);
            last=end;
        }
        h=egg(o,d,h,center+vec3f(0,0,s*0.121),vec3f(0.041),5);
    }
    let head=vec3f(0.067,-0.061,0);
    h=egg(o,d,h,head,vec3f(0.129,0.099,0.133),3);
    for(var s=-1.;s<=1.;s+=2.){
        let eye=head+vec3f(0.057,0.027,0.106*s);
        h=egg(o,d,h,eye,vec3f(0.037),2);
        h=egg(o,d,h,eye+vec3f(0.018,0.003,s*0.02),vec3f(0.023,0.027,0.019),4);
    }
    for(var i=0;i<15;i++){
        let f=f32(i);
        let v=fxPolar(f*fxTau/15.);
        var start=head+vec3f(0.058,v*0.076);
        for(var j=1;j<=19;j++){
            let u=f32(j)/19.;
            let k=3.41*time+f*1.43-5.76*u;
            let spread=v*(0.081+u*0.105+0.039*u*cos(k));
            let end=head+vec3f(0.055+0.223*u+0.047*u*u*sin(k),spread.x+0.034*u*cos(k),spread.y);
            h=link(o,d,h,start,end,0.017-0.013*u,0.016-0.013*u,3);
            start=end;
        }
        h=egg(o,d,h,start,vec3f(0.009),5);
    }
    let n=h.normal;
    let p=o+d*h.depth;
    let light=0.71+0.34*dot(n,normalize(vec3f(-0.39,0.77,0.69)));
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let opal=vec3f(0.18,0.917,1.13);
    let gold=vec3f(1.09,0.694,0.191);
    let ivory=vec3f(1.04,0.921,0.784);
    let magenta=vec3f(0.869,0.144,0.493);
    var col=fxFloor(ro,rd,vec3f(0.084,0.117,0.203),0.351);
    if h.kind==1 {
        let q=p-center;
        let wave=19.*atan2(q.y,q.x)+6.83*sin(12.6*length(q.xy));
        let hue=mix(ivory,magenta,smoothstep(0.52,0.86,sin(wave)));
        col=hue*light+fxBrass(n,d,opal)*0.26+opal*rim*0.41;
    }
    if h.kind==2 {col=fxBrass(n,d,gold)+gold*0.26;}
    if h.kind==3 {col=mix(vec3f(0.289,0.157,0.623),magenta,0.49+0.47*sin(22.*p.x-time*3.7))*light+opal*rim*0.54;}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.044,0.034,0.069));}
    if h.kind==5 {col=fxBrass(n,d,opal)+opal*0.49;}
    for(var i=0;i<31;i++){
        let f=f32(i);
        let u=fract(0.33*time+0.618*f);
        let orbit=fxPolar(f*2.33+u*4.63)*vec2f(0.416,0.339);
        let pos=mix(vec3f(orbit.x,0.178*sin(7.41*f+u*5.93),orbit.y),head,0.64*u*u);
        let delta=pos-o;
        if dot(delta,d)<h.depth {
            col+=mix(opal,gold,fract(f*0.39))*fxStar(delta,d,0.0051)*sin(3.14159*u);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
