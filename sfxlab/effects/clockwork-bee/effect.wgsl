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

fn machine(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,vec3f(0,-0.008,-0.112),vec3f(0.118,0.109,0.182),1);
    h=egg(o,d,h,vec3f(0,0.011,0.039),vec3f(0.108,0.111,0.108),2);
    h=egg(o,d,h,vec3f(0,0.022,0.157),vec3f(0.121,0.106,0.108),1);
    h=link(o,d,h,vec3f(0,-0.021,-0.268),vec3f(0,-0.061,-0.329),0.031,0.001,2);
    for(var side=-1.;side<=1.;side+=2.){
        let eye=vec3f(0.077*side,0.028,0.213);
        h=egg(o,d,h,eye,vec3f(0.055,0.074,0.051),3);
        let stem=vec3f(side*0.063,0.076,0.166);
        let elbow=vec3f(side*0.091,0.151,0.224);
        let feeler=elbow+vec3f(side*(0.04+0.019*cos(t*5.13)),0.038,0.045);
        h=link(o,d,h,stem,elbow,0.008,0.006,2);
        h=link(o,d,h,elbow,feeler,0.006,0.004,2);
        h=egg(o,d,h,feeler,vec3f(0.016),4);
        h=egg(o,d,h,vec3f(side*0.087,0.077,-0.006),vec3f(0.036),2);
        for(var i=-1;i<=1;i++){
            let f=f32(i);
            let step=3.95*t+f*1.36+side*0.79;
            let root=vec3f(side*0.061,-0.049,f*0.075);
            let knee=vec3f(side*(0.125+0.015*cos(step)),-0.126,f*0.113+0.02*sin(step));
            let foot=knee+vec3f(-side*0.027,-0.057+0.021*sin(step),-0.044);
            h=link(o,d,h,root,knee,0.012,0.008,2);
            h=egg(o,d,h,knee,vec3f(0.016),1);
            h=link(o,d,h,knee,foot,0.008,0.004,2);
            h=egg(o,d,h,foot,vec3f(0.012),1);
        }
    }
    let key=vec3f(0,0.18,-0.195);
    h=link(o,d,h,key-vec3f(0,0.125,0),key,0.016,0.014,5);
    for(var j=0;j<2;j++){
        let axis=fxPolar(t*2.56);
        let dir=select(-1.0,1.0,j==1);
        var start=key;
        for(var i=1;i<=22;i++){
            let turn=fxPolar(fxTau*f32(i)/22.0);
            let v=0.05*axis*dir*(1.0-turn.x);
            let end=key+vec3f(v.x,turn.y*0.046,v.y);
            h=link(o,d,h,start,end,0.009,0.009,5);
            start=end;
        }
    }
    return h;
}

fn hexTile(uv:vec2f)->vec2f {
    let period=vec2f(1.0,1.73205);
    let a=(fract(uv/period+0.5)-0.5)*period;
    let b=(fract(uv/period)-0.5)*period;
    return select(a,b,dot(a,a)>dot(b,b));
}

fn wing(o:vec3f,d:vec3f,depth:f32,t:f32,big:bool)->vec3f {
    let angle=0.64+0.52*sin(t*12.57+select(0.52,0.,big));
    let hinge=vec3f(0.084,0.081,-0.008);
    let span=normalize(vec3f(fxPolar(angle),select(-1.06,-0.15,big)));
    let side=normalize(cross(span,vec3f(-sin(angle),cos(angle),0)));
    let n=cross(span,side);
    let z=fxPlane(o-hinge,d,n,0);
    if z<0 || z>depth {return vec3f(0);}
    let at=o+d*z-hinge;
    let size=select(0.118,0.166,big);
    let uv=vec2f(dot(at,span)-size,dot(at,side));
    let p=uv/vec2f(size,size*0.506);
    let edge=length(p)-1.;
    if edge>0.14 {return vec3f(0);}
    let cell=abs(hexTile(uv*36.0));
    let wall=max(cell.x,dot(cell,vec2f(0.5,0.866025)));
    let glass=mix(vec3f(0.074,0.23,0.66),vec3f(0.097,0.87,0.96),0.54+0.44*p.x);
    let veins=fxGlow(wall-0.5,0.036);
    let border=fxGlow(edge,0.021);
    let fill=1.0-smoothstep(-0.031,0.,edge);
    return glass*(0.52+0.47*veins)*fill+vec3f(0.73,0.91,1.0)*border*0.71;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=fxRotate(0.64+0.24*sin(time*1.37));
    let xy=a*ro.xz;
    let v=a*rd.xz;
    let o=vec3f(xy.x,ro.y-0.282-0.038*sin(time*4.12),xy.y);
    let d=vec3f(v.x,rd.y,v.y);
    let h=machine(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let gold=vec3f(1.17,0.667,0.083);
    let iron=vec3f(0.131,0.102,0.143);
    let blue=vec3f(0.14,0.96,1.17);
    var col=fxFloor(ro,rd,vec3f(0.19,0.117,0.041),0.319);
    if h.kind>0 {
        var metal=select(iron,gold,h.kind==1);
        if h.kind==1 && p.z<0 && fract((p.z-0.03)*13.67)<0.51 {
            metal=iron;
        }
        col=fxBrass(n,d,metal)+metal*0.121;
        if h.kind==3 {
            let uv=vec2f(abs(p.x)-p.z,p.y)*vec2f(32.0,43.0);
            let tile=hexTile(uv);
            col=fxBrass(n,d,blue)*0.51+blue*(0.22+0.39*fxGlow(length(tile),0.245));
        }
        if h.kind==4 {col=gold*(1.34+0.4*sin(time*3.1)+0.34*n.y);}
        if h.kind==5 {col=fxBrass(n,d,vec3f(1.0,0.31,0.076))+vec3f(0.35,0.138,0.041);}
        if h.kind==1 && p.z>0.246 {
            let smile=p.y+0.002-11.0*p.x*p.x;
            if abs(smile)<0.004 && abs(p.x)<0.024 {col=iron;}
        }
    }
    for(var side=-1.;side<=1.;side+=2.){
        let tip=vec3f(side*(0.131+0.019*cos(time*5.13)),0.189,0.269);
        if dot(tip-o,d)<h.depth+0.018 {col+=gold*fxStar(tip-o,d,0.009)*0.61;}
    }
    let mirror=vec3f(-1,1,1);
    for(var i=0;i<2;i++){
        col+=wing(o,d,h.depth,time,i==1)+wing(o*mirror,d*mirror,h.depth,time,i==1);
    }
    for(var i=0;i<47;i++){
        let f=f32(i);
        let age=fract(time*0.47+0.7196*f);
        let xy0=fxPolar(f*4.83+age*2.0)*(0.09+0.293*age);
        let mote=vec3f(xy0.x,-0.038-0.229*age,xy0.y);
        let depth=fxPlane(o-mote,d,normalize(vec3f(fxPolar(f),1)),0);
        if depth>0 && depth<h.depth {
            let delta=o+d*depth-mote;
            let hex=fxFold(fxRotate(f-time)*vec2f(dot(fxPolar(f+1.571),delta.xy),delta.z*1.414),6);
            col+=gold*fxGlow(hex.x-0.009,0.0016)*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
