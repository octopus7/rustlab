const pearl=vec3f(1.38,1.04,.71);
const copper=vec3f(1.29,.445,.145);
const aqua=vec3f(.073,1.14,1.27);

fn voyage(t:f32)->vec3f{
    return vec3f(-.048+.044*cos(t*1.49),.355+.041*sin(t*1.49),.04*sin(.88*t));
}
fn local(p:vec3f,t:f32)->vec3f{
    let q=(p-voyage(t))*.86;
    let u=fxRotate(.48*sin(1.04*t))*q.xz;
    return vec3f(fxRotate(.15*cos(1.49*t))*vec2f(u.x,q.y),u.y);
}
fn shell(p:vec3f,t:f32)->vec2f{
    let pos=local(p,t);
    let q=vec3f(pos.xy,abs(pos.z));
    let radius=length(q.xy);
    let a=atan2(q.y,q.x);
    var nacre=length(q)-.042;
    var alloy=1.;
    var lit=length(q-vec3f(0,0,.036))-.024;
    for(var k=0;k<3;k++){
        let theta=a+f32(k)*fxTau;
        let phi=clamp(theta,-.95,12.5);
        let r=.167*exp(-.165*(phi+.95));
        let u=length(q-vec3f(fxPolar(phi)*r,0))-.478*r;
        let ridge=.5+.5*cos(phi*14.);
        nacre=min(nacre,u+.002*ridge);
        alloy=min(alloy,max(u-.003,(.903-ridge)*r*.13));
        let chase=.50+.50*cos(phi*3.+4.1*t);
        let inlay=length(q-vec3f(fxPolar(phi)*r,.43*r))-.09*r;
        lit=min(lit,max(inlay,(.43-chase)*r*.057));
    }
    let brow=length((q-vec3f(.118,-.093,.0))*vec3f(.85,1.,.84))-.089;
    alloy=min(alloy,brow);
    let eye=vec3f(.181,-.087,.071);
    alloy=min(alloy,length(q-eye)-.038);
    lit=min(lit,length(q-eye-vec3f(.011,.005,.016))-.029);
    nacre=min(nacre,length(q-eye-vec3f(.022,.005,.04))-.013);
    for(var k=0;k<3;k++){
        let j=f32(k);
        let root=vec3f(.172,-.112,.039);
        let middle=vec3f(.219+.038*j,-.192+.041*j,.031+.031*j);
        let end=middle+vec3f(.062-.012*j,.017*sin(t*4.+j)-.082+.029*j,.034*cos(3.*t+j));
        alloy=min(alloy,fxRod(q,root,middle)-.012);
        nacre=min(nacre,fxRod(q,middle,end)-.007);
        lit=min(lit,min(length(q-middle)-.014,length(q-end)-.012));
    }
    let d=min(nacre,min(alloy,lit));
    return vec2f(d,select(select(0.,1.,alloy==d),2.,lit==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,aqua*.035,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<106;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=shell(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(shell(p+h.xyy,t).x,shell(p+h.yxy,t).x,shell(p+h.yyx,t).x)-m.x);
            let tint=select(select(pearl,copper,m.y>0.),aqua,m.y>1.);
            c=fxBrass(n,rd,tint);
            if m.y==2.{c+=aqua*.81;}
            let occlusion=clamp(shell(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.64*m.x;
    }
    let o=local(ro,t);
    let v=normalize(local(ro+rd,t)-o);
    for(var k=0;k<31;k++){
        let j=f32(k);
        let age=fract(t*.48+j*.619);
        let p=vec3f(-.041-.252*age,-.156+.109*sin(j*8.)*age+.269*age*age,.177*sin(j*7.1)*age);
        let delta=p-o;
        if dot(delta,v)<hit*.86{
            let size=.005+.009*hash21(vec2f(j,8.));
            let ring=fxGlow(fxRay(delta,v)-size,.0016);
            c+=aqua*(ring*.65+fxStar(delta+vec3f(0,size,0),v,.0025))*sin(age*3.14);
        }
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
