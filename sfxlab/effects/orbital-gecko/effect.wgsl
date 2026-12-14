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

fn bend(p:vec3f)->vec3f {
    let a=p.x/0.275;
    let r=sqrt(max(0.004,(0.27+p.y)*(0.27+p.y)-p.z*p.z));
    return vec3f(sin(a)*r,cos(a)*r,p.z);
}

fn steps(o:vec3f,d:vec3f,prev:Contact,side:f32,f:f32,t:f32)->Contact {
    let phase=4.1*t+side*f*1.57;
    let x=f*0.078;
    let stride=0.032*sin(phase);
    let lift=max(0.0,cos(phase))*0.028;
    let root=bend(vec3f(x,0.015,side*0.038));
    let foreleg=bend(vec3f(x-f*0.026+stride*0.63,0.022+lift,side*0.102));
    let wrist=bend(vec3f(x+f*0.047+stride,-0.037+lift,side*0.154));
    var hit=link(o,d,prev,root,foreleg,0.021,0.016,1);
    hit=link(o,d,hit,foreleg,wrist,0.016,0.012,1);
    for(var i=-1;i<=1;i++){
        let toe=bend(vec3f(x+f*0.061+stride+f32(i)*0.029,-0.046+lift,side*(0.189-0.009*abs(f32(i)))));
        hit=link(o,d,hit,wrist,toe,0.006,0.004,1);
        hit=egg(o,d,hit,toe,vec3f(0.0094),2);
    }
    return hit;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let origin=ro-fxCenter;
    let tilt=fxRotate(-0.91-0.19*sin(time*1.43));
    let spin=fxRotate(0.36*sin(time*1.21-2.31)+0.89*sin(0.54*(time-2.0)));
    let a=tilt*origin.yz;
    let b=tilt*rd.yz;
    let o=vec3f(spin*vec2f(origin.x,a.x),a.y);
    let d=vec3f(spin*vec2f(rd.x,b.x),b.y);
    var hit=Contact(10,d,0,0);
    hit=egg(o,d,hit,vec3f(0),vec3f(0.218),5);
    let flex=0.012*sin(time*4.1);
    hit=egg(o,d,hit,vec3f(0,0.263,flex),vec3f(0.119,0.051,0.062),1);
    let neck=bend(vec3f(0.098,0.005,0));
    let head=bend(vec3f(0.153,0.013,0));
    let nose=bend(vec3f(0.219,-0.004,0));
    hit=link(o,d,hit,neck,head,0.047,0.063,1);
    hit=link(o,d,hit,head,nose,0.063,0.033,1);
    for(var side=-1.;side<2.;side+=2.){
        let eye=bend(vec3f(0.164,0.055,side*0.049));
        hit=egg(o,d,hit,eye,vec3f(0.024),2);
        hit=egg(o,d,hit,eye+vec3f(0.011,0.007,0.012*side),vec3f(0.014,0.016,0.012),3);
        hit=steps(o,d,hit,side,-1,time);
        hit=steps(o,d,hit,side,1,time);
    }
    var p0=bend(vec3f(-0.077,0.008,0));
    var r0=0.047;
    for(var i=1;i<=27;i++){
        let u=f32(i)/27.0;
        let p=bend(vec3f(-0.077-u*0.421,-0.029*u+0.07*u*u*u,0.104*u*sin(3.9*time-6.9*u)));
        let r=0.004+0.043*(1.0-u);
        hit=link(o,d,hit,p0,p,r0,r,1);
        r0=r;
        p0=p;
    }
    let aim=bend(vec3f(0.358,0.084,0.046*sin(time*3.1)));
    let tongue=mix(nose,aim,pow(0.5+0.5*cos(time*4.1-1.79),3));
    hit=link(o,d,hit,nose,tongue,0.008,0.004,4);
    var col=fxFloor(ro,rd,vec3f(0.045,0.05,0.19),0.31);
    let pink=vec3f(1.16,0.237,0.408);
    let amber=vec3f(1.0,0.78,0.203);
    let n=hit.normal;
    let dir=normalize(vec3f(-0.49,0.61,0.67));
    let light=0.66+0.33*dot(dir,n);
    let p=o+d*hit.depth;
    let rim=pow(1.0-clamp(-dot(n,d),0,1),2);
    if hit.kind==1 {
        let wave=sin(4.25*atan2(p.x,p.y)+time+3.14*p.z);
        let skin=mix(vec3f(0.021,0.77,0.48),vec3f(0.69,0.96,0.27),0.5+0.48*wave);
        let speckles=smoothstep(0.72,0.81,noise3(p*53.0));
        col=mix(skin,vec3f(0.034,0.39,0.29),speckles)*light+vec3f(0.17,0.79,0.55)*rim;
        col*=0.71+0.29*smoothstep(0.217,0.276,length(p));
    }
    if hit.kind==2 {col=amber*light;}
    if hit.kind==3 {col=fxBrass(n,d,vec3f(0.022,0.097,0.081));}
    if hit.kind==4 {col=pink;}
    if hit.kind==5 {
        let surface=origin+rd*hit.depth;
        let noise=fbm3(surface*14.0+vec3f(time*0.44,0,0));
        let bands=0.5+0.5*sin(surface.y*107.0+noise*6.1);
        let moon=mix(vec3f(0.14,0.092,0.43),vec3f(0.33,0.41,0.98),0.63*bands+0.31*noise);
        col=moon*(0.49+0.47*max(0.0,dot(normalize(surface),dir)))+vec3f(0.31,0.63,1.0)*rim;
    }
    let plane=normalize(vec3f(0.26,1,0.16));
    let across=normalize(cross(plane,vec3f(0,0,1)));
    let along=cross(plane,across);
    for(var i=0;i<3;i++){
        let f=f32(i);
        let u=1.71*time+2.0944*f;
        let moon=(across*cos(u)+along*sin(u))*0.383;
        let m=fxBall(origin-moon,rd,0.012+0.005*f);
        if m.x<m.y && m.x<hit.depth {
            let mn=normalize(origin+m.x*rd-moon);
            hit.depth=m.x;
            col=fxBrass(mn,rd,amber)+0.22*pink;
        }
        if dot(moon-origin,rd)<hit.depth {col+=pink*fxGlow(fxRay(moon-origin,rd),0.019)*0.28;}
    }
    let depth=fxPlane(origin,rd,plane,0);
    if depth>0 && depth<hit.depth {
        let v=origin+rd*depth;
        let angle=atan2(v.x,v.z);
        let dist=length(v);
        let dust=noise3(vec3f(dist*163.0,fxPolar(angle+time)*8.0));
        col+=pink*(fxGlow(dist-0.317,0.013)*(0.14+0.29*dust)+fxGlow(dist-0.383,0.0028));
        col+=amber*(fxGlow(dist-0.35,0.0031)+fxGlow(dist-0.294,0.0017));
    }
    if dot(aim-o,d)<hit.depth+0.01 {col+=pink*fxStar(aim-o,d,0.013);}
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
