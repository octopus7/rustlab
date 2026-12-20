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

fn plume(o:vec3f,d:vec3f,t:f32,index:i32,front:vec4f)->vec4f {
    let f=f32(index);
    let row=select(0.,1.,index>=25);
    let lane=select(f/24.,(f-25.)/16.,row>0.);
    let spread=0.75+0.25*sin(1.63*t-1.61);
    let a=(lane-0.5)*(3.31+0.27*row)*spread;
    let base=vec3f(0.,-0.104,-0.081+0.046*row);
    let up=normalize(vec3f(sin(a),cos(a),-0.23+0.18*row+0.073*cos(t*3.74+f*0.96)));
    let slot=normalize(vec3f(cos(a),-sin(a),0.));
    let normal=cross(slot,up);
    let dep=fxPlane(o-base,d,normal,0.);
    if dep<0. || dep>=front.w {return front;}
    let p=o+dep*d-base;
    let span=0.462-0.13*row-0.021*abs(sin(a))+0.012*sin(2.8*t+f*1.63);
    let u=dot(p,up)/span;
    if u<=0 || u>=1 {return front;}
    let width=(0.037+0.004*row)*pow(1.-abs(2.*u-1.),0.37)*(0.65+u);
    let x=dot(p,slot);
    let comb=0.54+0.46*cos(298.0*u-251.0*abs(x));
    if abs(x)>width*(0.94+0.06*comb) {return front;}
    let cyan=vec3f(0.021,0.842,0.81);
    let gold=vec3f(1.17,0.714,0.14);
    let cobalt=vec3f(0.048,0.109,0.39);
    let wave=0.5+0.5*sin(2.58*t-lane*8.61);
    let web=mix(vec3f(0.045,0.231,0.198),cyan,(0.24+0.42*wave)*comb);
    var col=web+gold*(0.41*fxGlow(x,0.0014)+0.21*fxGlow(abs(x)-width,0.0011));
    let ring=length(vec2f(x/0.027,(u-0.827)/0.102));
    if ring<1.13 {
        col=mix(cobalt,cyan*0.73,smoothstep(0.58,0.71,ring));
        col+=gold*fxGlow(ring-1.01,0.083)*(0.46+0.39*wave);
        col+=vec3f(0.47,0.151,1.0)*fxGlow(ring-0.49,0.139)*0.64;
        col+=gold*fxGlow(ring,0.21)*pow(wave,4.);
    }
    return vec4f(col,dep);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let m=fxRotate(0.28*cos(time*0.93));
    let a=m*ro.xz;
    let b=m*rd.xz;
    let o=vec3f(a.x,ro.y-0.328,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(1.13,0.701,0.174);
    let cyan=vec3f(0.061,0.914,0.819);
    var hit=Contact(10,d,0,0);
    hit=egg(o,d,hit,vec3f(0,-0.121,0.018),vec3f(0.107,0.119,0.146),1);
    let head=vec3f(0.027+0.019*cos(time*1.97),0.106+0.017*cos(time*2.43),0.134);
    let neck=vec3f(0,-0.024,0.107);
    hit=link(o,d,hit,vec3f(0,-0.096,0.084),neck,0.077,0.043,1);
    hit=link(o,d,hit,neck,head,0.043,0.031,1);
    hit=egg(o,d,hit,head,vec3f(0.061,0.056,0.062),1);
    hit=link(o,d,hit,head+vec3f(0.012,-0.006,0.049),head+vec3f(0.052,-0.024,0.131),0.025,0.001,2);
    for(var s=-1.;s<=1.;s+=2.){
        hit=egg(o,d,hit,head+vec3f(0.037*s,0.016,0.041),vec3f(0.018),4);
        hit=egg(o,d,hit,head+vec3f(0.039*s,0.017,0.052),vec3f(0.011),3);
        let ankle=vec3f(0.044*s,-0.284,0.013);
        hit=link(o,d,hit,ankle,ankle+vec3f(0,0.114,0),0.009,0.016,2);
        hit=link(o,d,hit,ankle,ankle+vec3f(0.026*s,-0.003,0.049),0.009,0.002,2);
        hit=egg(o,d,hit,vec3f(0.087*s,-0.116,0.011),vec3f(0.044,0.084,0.121),5);
    }
    for(var j=-3;j<=3;j++){
        let tip=head+vec3f(0.019*f32(j),0.107-0.002*f32(j*j),-0.037);
        hit=link(o,d,hit,head,tip,0.003,0.0017,2);
        hit=egg(o,d,hit,tip,vec3f(0.0097),5);
    }
    let n=hit.normal;
    let p=o+d*hit.depth;
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    var col=fxFloor(ro,rd,vec3f(0.043,0.16,0.19),0.37);
    if hit.kind==1 {
        col=fxBrass(n,d,vec3f(0.067,0.261,0.843))+cyan*(0.43*rim+0.21*noise3(p*144.));
        if abs(p.y+0.037)<0.007 {col=gold*1.14;}
    }
    if hit.kind==2 {col=fxBrass(n,d,gold)+gold*0.196;}
    if hit.kind==3 {col=fxBrass(n,d,vec3f(0.012,0.039,0.101));}
    if hit.kind==4 {col=vec3f(0.917,0.956,1.);}
    if hit.kind==5 {col=fxBrass(n,d,cyan)+cyan*0.19;}
    var result=vec4f(col,hit.depth);
    for(var i=0;i<42;i++){result=plume(o,d,time,i,result);}
    var glow=vec3f(0.);
    for(var j=0;j<25;j++){
        let f=f32(j);
        let lane=f/24.;
        let spread=0.75+0.25*sin(1.63*time-1.61);
        let angle=(lane-0.5)*3.31*spread;
        let axis=normalize(vec3f(sin(angle),cos(angle),-0.23+0.073*cos(time*3.74+f*0.96)));
        let size=0.462-0.021*abs(sin(angle))+0.012*sin(2.8*time+f*1.63);
        let delta=vec3f(0,-0.104,-0.081)+axis*size*0.827-o;
        let pulse=pow(0.5+0.5*sin(2.58*time-lane*8.61),11.);
        if dot(delta,d)<result.w+0.031 {
            glow+=gold*fxStar(delta,d,0.0087)*pulse*0.89;
        }
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.017);
    if plane>0 && plane<result.w {
        let q=ro.xz+rd.xz*plane;
        let ring=fxFold(fxRotate(0.61*time)*q,23.);
        glow+=gold*fxGlow(length(ring.xy-vec2f(0.264,0)),0.005);
        glow+=cyan*fxGlow(length(q)-0.246,0.0029)*0.61;
    }
    return result.rgb+glow;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
