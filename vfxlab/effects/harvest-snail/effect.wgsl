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

fn sprout(o:vec3f,d:vec3f,prev:Contact,root:vec3f,scale:f32,t:f32,kind:i32)->Contact {
    let flower=root+scale*vec3f(0.019*sin(t),0.106+0.013*cos(t),0.027*cos(t));
    var hit=link(o,d,prev,root,flower,0.004*scale,0.003*scale,3);
    let mid=mix(root,flower,0.51);
    hit=link(o,d,hit,mid,mid+vec3f(0.042,0.022,0.023)*scale,0.013*scale,0.001,3);
    hit=link(o,d,hit,mid,mid+vec3f(-0.037,0.019,-0.012)*scale,0.013*scale,0.001,3);
    hit=egg(o,d,hit,flower,vec3f(0.017*scale),5);
    for(var j=0;j<7;j++){
        let a=f32(j)*fxTau/7.0+0.22*cos(t);
        let petal=vec3f(cos(a),0.55*sin(a),-0.79*sin(a))*scale;
        hit=link(o,d,hit,flower+petal*0.011,flower+petal*0.036,0.009*scale,0.014*scale,kind);
    }
    return hit;
}

fn world(o:vec3f,d:vec3f,time:f32)->Contact {
    var hit=Contact(9.0,d,0,0);
    let cycle=time*3.56;
    let r=vec3f(0.211,0.207,0.151);
    let shell=vec3f(-0.063,0.277+0.008*sin(cycle),0);
    hit=egg(o,d,hit,shell,r,2);
    for(var s=-1.0;s<2.0;s+=2.0){
        var start=shell+vec3f(0,0,s*r.z);
        for(var i=1;i<=54;i++){
            let u=f32(i)/54.0;
            let angle=12.13*u+1.18;
            let xy=fxPolar(angle)*r.xy*u*0.97;
            let end=shell+vec3f(xy,s*r.z*sqrt(1.0-u*u*0.9409));
            hit=link(o,d,hit,start,end,0.011,0.011,4);
            start=end;
        }
    }
    hit=sprout(o,d,hit,shell+vec3f(-0.009,0.194,0),1.3,1.54*time,6);
    hit=sprout(o,d,hit,shell+vec3f(-0.117,0.143,0.032),0.88,1.53*time+1.1,7);
    hit=sprout(o,d,hit,shell+vec3f(0.093,0.151,-0.037),0.97,1.71*time+3.2,7);
    hit=egg(o,d,hit,vec3f(-0.031,0.063,0),vec3f(0.35+0.022*cos(cycle),0.061,0.106),1);
    let head=vec3f(0.249+0.016*cos(cycle),0.185+0.017*sin(cycle),0.022*cos(time));
    hit=link(o,d,hit,vec3f(0.154,0.076,0),head,0.063,0.081,1);
    for(var s=-1.;s<2.;s+=2.){
        let stalk=head+vec3f(0.056+0.032*cos(2.35*time+s),0.149+0.011*sin(time*2.43+s),s*0.084);
        hit=link(o,d,hit,head+vec3f(0,0.048,s*0.027),stalk,0.016,0.009,1);
        hit=egg(o,d,hit,stalk,vec3f(0.036),8);
        hit=egg(o,d,hit,stalk+vec3f(0.023,0.006,s*0.012),vec3f(0.019),9);
        let mouth=head+vec3f(0.073,-0.012,0.037*s);
        hit=link(o,d,hit,mouth,mouth+vec3f(0.049,0.034,0.056*s),0.009,0.004,1);
    }
    for(var j=0;j<5;j++){
        let f=f32(j);
        let age=fract(time*0.23+f/5.0);
        let pos=vec3f(0.172-0.586*age,0.022,0.14+0.033*sin(f*7.61));
        let scale=0.64*sin(3.14159*age)+0.031;
        hit=sprout(o,d,hit,pos,scale,time+f,select(7,6,j%2==0));
    }
    return hit;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(-0.68+0.138*sin(time));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let hit=world(o,d,time);
    let p=o+d*hit.depth;
    let n=hit.normal;
    let light=normalize(vec3f(-0.38,0.91,0.76));
    let shade=0.67+0.42*dot(light,n);
    let rim=pow(1.0-clamp(-dot(n,d),0,1),2);
    let shine=pow(max(0.0,dot(reflect(d,n),light)),26);
    let honey=vec3f(1.26,0.67,0.104);
    let rose=vec3f(1.0,0.21,0.41);
    let ivory=vec3f(1.0,0.944,0.84);
    var col=fxFloor(ro,rd,vec3f(0.171,0.123,0.042),0.4);
    if hit.kind==1 {
        let spots=smoothstep(0.73,0.91,noise3(p*65.0));
        col=mix(vec3f(0.17,0.63,0.21),vec3f(0.83,0.96,0.46),spots)*shade;
        col+=vec3f(0.65,0.96,0.32)*(0.49*rim+0.46*shine);
        col*=0.7+0.3*smoothstep(0.011,0.078,p.y);
    }
    if hit.kind==2 {
        let xy=p.xy-vec2f(-0.063,0.277+0.008*sin(time*3.56));
        let dist=length(xy);
        let phase=atan2(xy.y,xy.x)-dist*59.72;
        let vein=pow(0.5+0.5*sin(3.0*phase),4);
        let copper=mix(vec3f(0.42,0.12,0.038),vec3f(0.91,0.42,0.07),vein);
        col=copper*shade+0.32*fxBrass(n,d,copper)+honey*(0.23*rim+shine*0.31);
    }
    if hit.kind==3 {col=vec3f(0.24,0.67,0.038)*shade;}
    if hit.kind==4 {
        let dist=length(p.xy-vec2f(-0.063,0.277+0.008*sin(time*3.56)));
        let pulse=0.5+0.47*cos(89.0*dist-5.11*time);
        col=honey*(0.67+0.35*n.y)+fxBrass(n,d,honey)*0.36+ivory*pulse*0.47;
    }
    if hit.kind==5 {col=honey*1.3;}
    if hit.kind==6 {col=rose*shade+ivory*0.26*rim;}
    if hit.kind==7 || hit.kind==8 {col=ivory*shade;}
    if hit.kind==9 {col=fxBrass(n,d,vec3f(0.034,0.113,0.062))+vec3f(1.6*shine);}
    let floorDepth=fxPlane(o,d,vec3f(0,1,0),0.013);
    if floorDepth>0 && floorDepth<hit.depth {
        let xz=o.xz+d.xz*floorDepth;
        let grain=fbm(xz*42.0+vec2f(time*2.61,0));
        let edge=abs(xz.y+0.027*sin(11.0*xz.x+time*0.61))-0.137;
        let fade=1.0-smoothstep(0.271,0.434,abs(xz.x+0.056));
        col+=honey*fade*(fxGlow(edge,0.004)*0.63+grain*0.75*(1.0-smoothstep(-0.02,0.0,edge)));
    }
    for(var j=0;j<32;j++){
        let f=f32(j);
        let u=fract(time*0.38+f*0.618);
        let c=vec3f(-0.42+0.68*fract(f*0.391),0.018+0.32*u,0.21*sin(f*3.82+u));
        if dot(c-o,d)<hit.depth {col+=honey*fxStar(c-o,d,0.0037)*sin(3.14159*u);}
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
