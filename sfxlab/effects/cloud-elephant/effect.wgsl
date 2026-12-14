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

fn trunk(u:f32,t:f32)->vec3f {
    let a=3.14159*u;
    return vec3f(0.051*u*sin(t*2.9-u),0.071-0.164*sin(a)+0.108*u*u+0.037*u*cos(t*2.9),0.173+0.189*u);
}

fn elephant(o:vec3f,d:vec3f,t:f32)->Contact {
    var h=Contact(10,d,0,0);
    h=egg(o,d,h,vec3f(0,0,-0.113),vec3f(0.18,0.164,0.234),1);
    h=egg(o,d,h,vec3f(0,0.049,0.098),vec3f(0.153,0.161,0.148),1);
    h=egg(o,d,h,vec3f(0,0.162,0.159),vec3f(0.093,0.057,0.066),2);
    h=egg(o,d,h,vec3f(0,0.159,0.212),vec3f(0.032,0.042,0.022),3);
    h=egg(o,d,h,vec3f(0,0.112,-0.139),vec3f(0.187,0.071,0.147),5);
    h=egg(o,d,h,vec3f(0,0.191,-0.139),vec3f(0.113,0.044,0.128),2);
    for(var s=-1.;s<=1.;s+=2.){
        let eye=vec3f(s*0.092,0.073,0.206);
        h=egg(o,d,h,eye,vec3f(0.024,0.029,0.022),4);
        let sweep=0.058*sin(t*4.16);
        let ear=vec3f(s*0.193,0.088,0.059+sweep);
        h=egg(o,d,h,ear,vec3f(0.106,0.142,0.051),1);
        h=egg(o,d,h,ear+vec3f(0.008*s,0,0.027),vec3f(0.079,0.113,0.031),6);
        h=egg(o,d,h,ear+vec3f(0.056*s,-0.108,0.029),vec3f(0.021),2);
        h=link(o,d,h,vec3f(s*0.081,0.012,0.187),vec3f(s*0.147,-0.019,0.257),0.029,0.017,7);
        h=link(o,d,h,vec3f(s*0.147,-0.019,0.257),vec3f(s*0.181,0.039,0.301),0.017,0.001,7);
        for(var j=-1.;j<=1.;j+=2.){
            let phase=3.61*t+j*s*1.571;
            let root=vec3f(0.103*s,-0.059,-0.111+j*0.109);
            let foot=root+vec3f(0.009*s,-0.143+0.026*cos(phase),0.039*sin(phase));
            h=link(o,d,h,root,foot,0.067,0.049,1);
            h=egg(o,d,h,foot+vec3f(0,0.017,0),vec3f(0.056,0.018,0.056),2);
            h=egg(o,d,h,foot-vec3f(0,0.042,0),vec3f(0.084,0.032,0.079),8);
            for(var i=0;i<6;i++){
                let a=fxPolar(f32(i)*fxTau/6.+t);
                let c=foot+vec3f(a.x*0.062,-0.043,a.y*0.056);
                h=egg(o,d,h,c,vec3f(0.041,0.033,0.041),8);
            }
        }
    }
    let tail=vec3f(0.061*sin(3.11*t),-0.122,-0.359);
    h=link(o,d,h,vec3f(0.,0.004,-0.29),tail,0.019,0.011,1);
    h=egg(o,d,h,tail,vec3f(0.019,0.026,0.022),5);
    var last=trunk(0,t);
    var r=0.067;
    for(var i=1;i<=22;i++){
        let u=f32(i)/22.;
        let p=trunk(u,t);
        let s=0.067-0.04*u;
        h=link(o,d,h,last,p,r,s,1);
        r=s;
        last=p;
    }
    h=egg(o,d,h,last,vec3f(0.035,0.024,0.032),2);
    return h;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(0.66+0.21*sin(time*1.63));
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y-0.319-0.016*sin(3.61*time),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=elephant(o,d,time);
    let p=o+d*h.depth;
    let n=h.normal;
    let lamp=normalize(vec3f(-0.46,0.81,0.51));
    let light=0.71+0.31*dot(n,lamp);
    let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
    let glint=pow(max(0.,dot(reflect(d,n),lamp)),21.);
    let gold=vec3f(1.18,0.63,0.131);
    let blue=vec3f(0.11,0.741,1.07);
    let ivory=vec3f(1.,0.946,0.84);
    var col=fxFloor(ro,rd,vec3f(0.054,0.105,0.237),0.38);
    if h.kind==1 {
        col=vec3f(0.234,0.34,0.627)*light*(0.83+0.31*noise3(p*112.))+blue*rim*0.42;
    }
    if h.kind==2 {col=fxBrass(n,d,gold)+gold*0.143;}
    if h.kind==3 {col=blue*light+vec3f(glint);}
    if h.kind==4 {col=fxBrass(n,d,vec3f(0.047,0.033,0.057))+vec3f(glint);}
    if h.kind==5 {
        let hem=fxFold(vec2f(p.x,p.z+0.139),17.);
        let stitch=abs(hem.y)+abs(p.y-0.117)-0.026;
        col=vec3f(0.619,0.064,0.216)*light+gold*fxGlow(stitch,0.0023);
    }
    if h.kind==6 {col=vec3f(0.63,0.297,0.531)*light+blue*0.33*rim;}
    if h.kind==7 {col=ivory*light;}
    if h.kind==8 {col=mix(vec3f(0.46,0.71,1.),ivory,light)*light+blue*rim*0.46;}
    for(var i=0;i<76;i++){
        let f=f32(i);
        let u=fract(time*0.97+0.6171*f);
        let spread=fxPolar(f*2.399)*u*(0.096+0.143*fract(f*0.476));
        let drop=trunk(1.,time-u)+vec3f(spread.x,u*0.534-u*u*0.661,spread.y-0.113*u);
        let delta=drop-o;
        if dot(delta,d)<h.depth {
            let hue=mix(blue,gold,fract(f*7.61));
            col+=hue*fxStar(delta,d,0.0027+0.0017*cos(f+time))*(1.-u*u)*0.73;
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
