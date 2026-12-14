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

fn coil(u:f32,t:f32)->vec3f {
    let rad=0.191+0.11*sin(2.89*u);
    let a=1.58+u*9.31;
    let y=0.204-0.444*u+0.029*cos(1.96*t+u*12.53);
    return vec3f(rad*cos(a),y,rad*sin(a));
}

fn crown(o:vec3f,d:vec3f,prev:Contact,time:f32)->Contact {
    var hit=egg(o,d,prev,vec3f(0,0.005,0),vec3f(0.099,0.083,0.106),1);
    hit=egg(o,d,hit,vec3f(0.096,-0.026,0),vec3f(0.085,0.042,0.059),1);
    hit=egg(o,d,hit,vec3f(0.114,-0.053,0),vec3f(0.058,0.024,0.051),2);
    hit=egg(o,d,hit,vec3f(0.147,-0.013,0),vec3f(0.043,0.031,0.054),3);
    for(var s=-1.;s<=1.;s+=2.){
        hit=egg(o,d,hit,vec3f(0.177,0.0,0.026*s),vec3f(0.0095),4);
        hit=egg(o,d,hit,vec3f(0.065,0.019,0.071*s),vec3f(0.024,0.021,0.025),5);
        hit=egg(o,d,hit,vec3f(0.079,0.022,0.086*s),vec3f(0.008,0.016,0.008),4);
        hit=link(o,d,hit,vec3f(0.092,0.029,0.061*s),vec3f(-0.034,0.078,0.127*s),0.011,0.005,2);
        let horn=vec3f(-0.068,0.109,0.113*s);
        hit=link(o,d,hit,vec3f(-0.016,0.059,0.061*s),horn,0.025,0.016,3);
        hit=link(o,d,hit,horn,horn+vec3f(-0.091,0.063,0.021*s),0.016,0.002,3);
        hit=link(o,d,hit,horn,horn+vec3f(-0.014,0.067,0.023*s),0.012,0.002,3);
        for(var j=0;j<4;j++){
            let f=f32(j);
            let q=vec3f(-0.011,0.049-f*0.028,0.071*s);
            let fan=vec3f(-0.147-0.02*cos(time+f),0.111-f*0.055,(0.102+0.036*sin(f))*s);
            hit=link(o,d,hit,q,fan,0.026,0.001,2);
        }
        var base=vec3f(0.136,-0.035,0.039*s);
        for(var i=1;i<=21;i++){
            let u=f32(i)/21.0;
            let ang=5.34*u+0.31*sin(time*2.11+u);
            let point=vec3f(0.136+0.083*sin(ang)-0.155*u*u,
                -0.025-0.051*sin(u*5.69+time)*u-0.053*u,s*(0.039+0.154*u));
            hit=link(o,d,hit,base,point,0.005,0.0045,3);
            base=point;
        }
    }
    hit=egg(o,d,hit,vec3f(0.063,0.069,0),vec3f(0.019),6);
    return hit;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(-0.49+0.32*cos(time*1.08));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.305,a.y)/0.939;
    let d=vec3f(b.x,rd.y,b.y);
    let first=coil(0,time);
    var hit=crown(o-first,d,Contact(9,d,0,0),time);
    var prev=first;
    var radius=0.067;
    for(var i=1;i<=81;i++){
        let u=f32(i)/81.0;
        let p=coil(u,time);
        let r=0.006+0.061*(1.0-u*u);
        let body=link(o,d,hit,prev,p,radius,r,7);
        if body.depth<hit.depth {
            hit=body;
            hit.u=u-(1.0-body.u)/81.0;
        }
        if i%2==0 {
            let spine=p+vec3f(0.0,r*0.78,0.0);
            let tip=spine+vec3f(-sin(1.58+9.31*u)*r*1.48,r*0.96,cos(1.58+9.31*u)*r*1.48);
            hit=link(o,d,hit,spine,tip,r*0.35,0.001,2);
        }
        if i%15==0 {
            hit=egg(o,d,hit,p,vec3f(r*1.12),3);
        }
        radius=r;
        prev=p;
    }
    let pearl=vec3f(0.085+0.032*cos(time*1.9),0.014+0.021*sin(time*2.6),0.046);
    hit=egg(o,d,hit,pearl,vec3f(0.083),6);
    let p=o+hit.depth*d;
    let n=hit.normal;
    let rim=pow(1.0-clamp(-dot(n,d),0,1),2);
    let sun=normalize(vec3f(0.14,0.81,0.78));
    let light=0.67+0.38*dot(n,sun);
    let gleam=pow(max(0.0,dot(reflect(d,n),sun)),22);
    let rose=vec3f(1.18,0.131,0.085);
    let gold=vec3f(1.03,0.64,0.163);
    var col=fxFloor(ro,rd,vec3f(0.21,0.054,0.07),0.311);
    if hit.kind==1 || hit.kind==7 {
        let scales=0.5+0.5*sin(470.0*hit.u+1.42*cos(222.0*p.y));
        let waves=select(0.74+0.16*fbm3(p*124.0),scales,hit.kind==7);
        let ivory=mix(vec3f(0.77,0.8,0.84),vec3f(1.0,0.94,0.88),smoothstep(0.018,0.82,waves));
        col=ivory*light+vec3f(0.16,0.59,0.73)*rim+vec3f(gleam*0.31);
        col+=rose*0.46*exp(-14.0*length(p-pearl))*max(0.0,dot(n,normalize(pearl-p)));
    }
    if hit.kind==2 {col=vec3f(0.71,0.041,0.094)*light+rose*rim*0.69;}
    if hit.kind==3 {col=fxBrass(n,d,gold)+gold*0.12;}
    if hit.kind==4 {col=fxBrass(n,d,vec3f(0.033,0.018,0.036));}
    if hit.kind==5 {col=gold*(0.97+0.39*n.y)+vec3f(gleam);}
    if hit.kind==6 {
        let plume=fbm3(p*39.28-vec3f(0,time*2.33,0));
        col=rose*(0.53+0.46*n.y+0.84*plume)+gold*(0.38*rim+0.67*plume)+vec3f(gleam);
    }
    if dot(pearl-o,d)<hit.depth+0.085 {
        col+=rose*fxGlow(fxRay(pearl-o,d),0.066)*0.37;
    }
    for(var j=0;j<59;j++){
        let f=f32(j);
        let u=fract(0.38*time+f*0.618);
        let pos=fxPolar(0.91*time+f*7.435)*vec2f(0.361,0.304);
        let loc=vec3f(pos.x,0.603*u-0.27,pos.y);
        if dot(loc-o,d)<hit.depth {
            col+=mix(rose,gold,fract(0.721*f))*fxStar(loc-o,d,0.0026+0.0021*fract(f*7.3))*sin(3.14*u);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
