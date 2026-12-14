struct Contact {
    depth:f32,
    normal:vec3f,
    kind:i32,
    u:f32,
}

fn egg(o:vec3f,d:vec3f,prev:Contact,c:vec3f,r:vec3f,kind:i32)->Contact {
    let ray=d/r;
    let h=fxBall((o-c)/r,normalize(ray),1)/length(ray);
    if h.x>=prev.depth || h.x>=h.y || h.x<0.0 {return prev;}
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

fn limbs(o:vec3f,d:vec3f,prev:Contact,t:f32,side:f32)->Contact {
    var hit=prev;
    for(var i=0;i<4;i++){
        let f=f32(i);
        let phase=t*7.1+side*2.4+f*2.28;
        let z=-0.122+0.057*f;
        let root=vec3f(0.059,0.014,z);
        let knee=vec3f(0.173+0.035*sin(0.94*f),0.022+0.024*sin(phase),z*1.56);
        let toe=vec3f(0.265+0.034*sin(1.2*f),-0.094+0.035*max(0.0,cos(phase)),z*1.84+0.049*sin(phase));
        hit=link(o,d,hit,root,knee,0.015,0.019,1);
        hit=egg(o,d,hit,knee,vec3f(0.021),2);
        hit=link(o,d,hit,knee,toe,0.015,0.002,1);
    }
    let tick=t*3.4+side*0.49;
    let elbow=vec3f(0.159,0.012+0.012*cos(tick),0.152);
    let grip=vec3f(0.217,0.067+0.046*sin(tick),0.213);
    let outer=grip+vec3f(0.04,0.046,0.062);
    let pinch=grip+vec3f(-0.046,-0.014,0.052);
    let op=0.017*(1.67+sin(tick*1.61));
    hit=link(o,d,hit,vec3f(0.057,0.016,0.086),elbow,0.027,0.019,1);
    hit=egg(o,d,hit,elbow,vec3f(0.029),3);
    hit=link(o,d,hit,elbow,grip,0.018,0.048,1);
    hit=link(o,d,hit,grip,outer,0.051,0.035,2);
    hit=link(o,d,hit,outer,outer+vec3f(-0.043+op,0.005+op,0.073),0.034,0.002,1);
    hit=link(o,d,hit,grip,pinch,0.029,0.021,2);
    hit=link(o,d,hit,pinch,pinch+vec3f(0.032-op,0.01-op,0.061),0.022,0.002,1);
    return hit;
}

fn spiral(u:f32,t:f32)->vec3f {
    let a=-1.235+4.18*u;
    let l=0.177+0.032*cos(2.7*t+u);
    return vec3f(0.101*sin(2.28*t)*u*u,0.2+0.197*sin(a),-0.105-l*cos(a));
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.812+0.213*cos(1.45*time));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let y=0.152+0.014*cos(4.0*time);
    let o=vec3f(a.x,ro.y-y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var hit=Contact(9.0,d,0,0);
    for(var i=0;i<7;i++){
        let u=f32(i)/6.0;
        let zw=-0.17+0.27*u;
        let r=0.068+0.038*sin(2.53*u);
        hit=egg(o,d,hit,vec3f(0,-0.011+0.032*u,zw),vec3f(r,r*0.72,0.062),1);
    }
    for(var side=-1.;side<2.;side+=2.){
        hit=egg(o,d,hit,vec3f(side*0.039,0.06,0.141),vec3f(0.018,0.009,0.011),4);
        hit=link(o,d,hit,vec3f(side*0.04,0.006,0.132),vec3f(side*0.017,0.029,0.206),0.02,0.002,2);
        let fold=vec3f(side,1,1);
        let folded=limbs(o*fold,d*fold,hit,time,side);
        if folded.depth<hit.depth {
            hit=folded;
            hit.normal*=fold;
        }
    }
    var start=spiral(0,time);
    for(var j=1;j<=10;j++){
        let u=f32(j)*0.1;
        let end=spiral(u,time);
        let r=0.046-0.018*u;
        hit=link(o,d,hit,start,end,r*0.64,r,1);
        hit=egg(o,d,hit,end,vec3f(r+0.0015),2);
        start=end;
    }
    let tip=start+vec3f(0.019*cos(time),-0.061,0.012);
    hit=egg(o,d,hit,start,vec3f(0.041,0.049,0.037),4);
    hit=link(o,d,hit,start,tip,0.028,0.002,2);
    var col=fxFloor(ro,rd,vec3f(0.216,0.119,0.043),0.34);
    let aqua=vec3f(0.07,1.27,0.78);
    let amber=vec3f(1,0.51,0.097);
    if hit.kind!=0 {
        let p=o+d*hit.depth;
        let n=hit.normal;
        let rim=pow(1.0-clamp(-dot(n,d),0,1),2);
        col=fxBrass(n,d,vec3f(0.144,0.097,0.193))+amber*rim*0.49;
        if abs(p.x)<0.104 && abs(p.z+0.019)<0.146 && p.y>0.021 && p.y<0.109 {
            let ridges=fxGlow(abs(fract((p.z-0.031-abs(p.x)*0.27)/0.045)-0.5),0.079);
            col+=amber*ridges;
        }
        if hit.kind==2 {col=fxBrass(n,d,vec3f(0.94,0.57,0.147))+amber*0.11;}
        if hit.kind==3 {col=amber*1.39;}
        if hit.kind==4 {
            let gloss=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.3,0.69,0.91)))),16);
            col=aqua*(0.45+0.21*cos(5.9*time)+0.31*n.y+0.37*rim)+0.31*fxBrass(n,d,aqua)+vec3f(gloss);
            if p.y<0.081 {col+=aqua*0.7;}
        }
    }
    let venom=tip+vec3f(0,-0.023,0);
    if dot(venom-o,d)<hit.depth+0.012 {
        col+=aqua*fxStar(venom-o,d,0.009+0.004*sin(5.9*time));
    }
    let sand=fxPlane(ro,rd,vec3f(0,1,0),0.007);
    if sand>0 && sand<hit.depth {
        let p=ro.xz+rd.xz*sand;
        let dist=length(p);
        let wind=fxRotate(time*0.82-dist*11.0)*p;
        let grain=fbm(wind*28.0)*noise2(wind*159.0);
        col+=amber*(grain*1.51*exp(-223.0*(dist-0.277)*(dist-0.277))+fxGlow(dist-0.328,0.002)*0.28);
    }
    for(var j=0;j<82;j++){
        let f=f32(j);
        let age=fract(time*0.83+f*0.618);
        let rad=0.294+0.094*sin(4.61*f+age*1.18);
        let pos=fxPolar(time*1.65+f*2.54)*rad;
        let mote=vec3f(pos.x,0.005+0.231*age*age-y,pos.y)-o;
        if dot(d,mote)>hit.depth {continue;}
        col+=amber*fxGlow(fxRay(mote,d),0.0019+0.0015*cos(f))*sin(3.14159*age);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
