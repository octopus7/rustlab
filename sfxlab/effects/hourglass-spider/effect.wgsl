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

fn leg(o:vec3f,d:vec3f,prev:Contact,index:i32,t:f32,side:f32)->Contact {
    let f=f32(index);
    let phase=5.16*t+side*1.21+2.513*f;
    let bend=cos(phase);
    let sweep=0.067*sin(phase);
    let a=-1.094+f*0.693;
    let root=vec3f(0.046,0.035*f-0.068,0.026);
    let knee=vec3f(fxPolar(a+sweep)*vec2f(0.152,0.175),0.095+0.018*bend);
    let heel=vec3f(fxPolar(a+sweep*1.19)*vec2f(0.249,0.232),0.023+0.045*bend);
    let foot=vec3f(fxPolar(a+sweep*1.07)*vec2f(0.276,0.252),-0.051+0.032*max(0.0,bend));
    var hit=link(o,d,prev,root,knee,0.017,0.012,1);
    hit=egg(o,d,hit,knee,vec3f(0.0164),2);
    hit=link(o,d,hit,knee,heel,0.012,0.0078,1);
    hit=link(o,d,hit,heel,foot,0.009,0.002,2);
    return hit;
}

fn weave(o:vec3f,d:vec3f,t:f32,depth:f32)->vec3f {
    var silk=vec3f(0);
    let violet=vec3f(0.54,0.38,0.94);
    let blue=vec3f(0.37,0.73,0.94);
    for(var j=0;j<14;j++){
        let f=f32(j);
        let polar=fxPolar(fxTau*f/14.0);
        let next=fxPolar(fxTau*(f+1.0)/14.0);
        let edge=vec3f(polar*vec2f(0.464,0.332),0.042*cos(4.0*f));
        let rim=vec3f(next*vec2f(0.464,0.332),0.042*cos(4.0*(f+1.0-14.0*floor((f+1.0)/14.0))));
        let beam=fxTrail(o,d,vec3f(0),edge);
        if beam.z<depth {
            let phase=0.65+0.43*cos(t*4.13-22.0*beam.y);
            silk=max(silk,blue*fxGlow(beam.x,0.00167)*phase);
        }
        for(var k=1;k<7;k++){
            let u=f32(k)/6.0;
            let pulse=sin(5.21*t-9.63*u);
            let a=u*edge;
            let b=u*rim;
            let mid=(a+b)*0.471+vec3f(0,0,0.019*u*pulse);
            let first=fxTrail(o,d,a,mid);
            let end=fxTrail(o,d,mid,b);
            let crossbar=select(first,end,first.x>end.x);
            if crossbar.z>depth {continue;}
            let flash=0.62+0.29*pulse;
            silk=max(silk,violet*fxGlow(crossbar.x,0.00136)*flash);
            let seed=f*6.0+f32(k);
            let dew=0.45+0.41*cos(4.0*t+seed*2.714);
            if fract(seed*0.514)<0.28 {
                silk+=vec3f(0.81,0.74,1.0)*fxStar(a-o,d,0.004)*dew;
            }
        }
    }
    return silk;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(0.21+0.17*cos(1.28*time));
    let v=ro-fxCenter;
    let orig=angle*v.xz;
    let ray=angle*rd.xz;
    let q=vec3f(orig.x,fxRotate(-0.21)*vec2f(v.y,orig.y));
    let rd0=vec3f(ray.x,fxRotate(-0.21)*vec2f(rd.y,ray.y));
    let center=vec3f(0.067*sin(time*1.37),0.038*cos(time*2.17),0.056);
    let spin=fxRotate(0.17*sin(time*1.37));
    let o=vec3f(spin*(q.xy-center.xy),q.z-center.z);
    let d=vec3f(spin*rd0.xy,rd0.z);
    var hit=Contact(10,d,0,0);
    for(var side=-1.;side<1.5;side+=2.){
        let mirror=vec3f(side,1,1);
        for(var i=0;i<4;i++){
            let limb=leg(o*mirror,d*mirror,hit,i,time,side);
            if limb.depth<hit.depth {
                hit=limb;
                hit.normal*=mirror;
            }
        }
        for(var i=0;i<4;i++){
            let f=f32(i);
            let c=vec3f(side*(0.012+f*0.015),-0.089+f*f*0.003,0.072-0.0031*f*f);
            hit=egg(o,d,hit,c,vec3f(0.0093-0.0011*f),3);
        }
        hit=link(o,d,hit,vec3f(0.028*side,-0.112,0.036),vec3f(0.006*side,-0.152,0.062),0.014,0.001,2);
    }
    hit=egg(o,d,hit,vec3f(0,-0.068,0.025),vec3f(0.061,0.064,0.049),1);
    hit=egg(o,d,hit,vec3f(0,0.045,0.045),vec3f(0.089,0.109,0.073),4);
    let red=vec3f(1.52,0.078,0.16);
    let gold=vec3f(1,0.55,0.28);
    var col=fxFloor(ro,rd,vec3f(0.058,0.028,0.13),0.34);
    if hit.kind>0 {
        let p=o+d*hit.depth;
        let n=hit.normal;
        let rim=pow(1.0-clamp(-dot(n,d),0,1),2.1);
        col=fxBrass(n,d,vec3f(0.16,0.097,0.266))+vec3f(0.46,0.21,0.81)*rim+vec3f(0.043,0.025,0.051);
        if hit.kind==2 {col=fxBrass(n,d,gold)+0.11*gold;}
        if hit.kind==3 {col=red*(0.91+0.35*n.y);}
        if hit.kind==4 {
            let local=vec2f(p.x,p.y-0.057);
            let glass=max(abs(local.x)-0.63*abs(local.y),abs(local.y)-0.052);
            let frameDist=length(local)-0.071;
            col+=gold*fxGlow(frameDist,0.0024)*0.91;
            col+=red*((1.0-smoothstep(-0.001,0.001,glass))*0.73+fxGlow(glass,0.0026)*0.72);
            let sand=fxGlow(fract(local.y*9.0+time*0.82)-0.5,0.071);
            col+=gold*sand*(1.0-smoothstep(0.001,0.002,glass));
        }
    }
    col+=weave(q,rd0,time,hit.depth);
    // The dragline runs from the spinnerets to the top of the web.
    let silk=fxTrail(q,rd0,center+vec3f(0,0.089,0),
        vec3f(0.10325,0.32368,0.0354));
    if silk.z<hit.depth {
        col+=vec3f(0.84,0.64,1.0)*fxGlow(silk.x,0.00136);
    }
    let glint=vec3f(0.0,0.057,0.118)-o;
    if dot(glint,d)<hit.depth+0.01 {
        col+=gold*fxStar(glint,d,0.0051)*(0.47+0.37*sin(5.3*time));
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
