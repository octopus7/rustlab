const gold=vec3f(1.26,.63,.16);
const dark=vec3f(.12,.18,.29);
const star=vec3f(.34,.64,1.64);
const center=vec3f(.028,.332,0);
fn tube(p:vec3f,t:f32)->vec3f{
    let v=p-center;
    let x=fxRotate(.41*sin(1.18*t))*v.xz;
    return vec3f(fxRotate(.35+.11*sin(2.36*t))*vec2f(x.x,v.y),x.y);
}
fn telescope(p:vec3f,t:f32)->vec2f{
    let leg=fxFold((p-center).xz,3.);
    let q=vec3f(leg.xy,p.y);
    let foot=vec3f(.196,0,.019);
    let head=vec3f(.018,0,.256);
    let joint=mix(foot,head,.62);
    var metal=min(fxRod(q,head,joint)-.019,length(q-foot)-.019);
    var steel=min(fxRod(q,foot,joint)-.011,length(q-joint)-.022);
    metal=min(metal,max(length(q.xy)-.052,abs(p.y-.253)-.014));
    metal=min(metal,fxRod(p,center,center-vec3f(0,.105,0))-.022);
    metal=min(metal,fxRod(q,mix(foot,head,.39),vec3f(0,0,.147))-.005);
    metal=min(metal,length(q-vec3f(0,0,.147))-.018);
    metal=min(metal,max(length(q.xy-foot.xy)-.028,abs(q.z-.009)-.005));
    let u=tube(p,t);
    let r=length(u.yz);
    let extension=.167+.04*sin(t*2.14);
    steel=min(steel,max(r-.059,abs(u.x)-.113));
    metal=min(metal,max(r-.049,abs(u.x-.124)-.069));
    steel=min(steel,max(r-.033,abs(u.x-.207)-.038));
    metal=min(metal,max(r-.073,abs(u.x+extension*.5)-.5*extension));
    metal=min(metal,max(r-.091,abs(u.x+extension)-.021));
    metal=min(metal,max(r-.04,abs(u.x-.243)-.011));
    steel=min(steel,length(vec2f(u.x+.031,r-.073))-.011);
    metal=min(metal,length(vec2f(u.x-.049,r-.059))-.009);
    let lens=min(max(r-.075,abs(u.x+extension+.021)-.005),max(r-.029,abs(u.x-.253)-.003));
    let s=min(metal,min(steel,lens));
    return vec2f(s,select(select(0.,1.,s==steel),2.,s==lens));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,star*.053,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=telescope(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(telescope(p+h.xyy,t).x,telescope(p+h.yxy,t).x,telescope(p+h.yyx,t).x)-m.x);
            c=fxBrass(n,rd,select(gold,dark,m.y>0.));
            if m.y==2.{c+=star*.96;}
            let occlusion=clamp(telescope(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let ground=fxPlane(ro,rd,vec3f(0,1,0),.004);
    if ground>0. && ground<hit{
        let q=ro.xz+rd.xz*ground-center.xz;
        let a=fxFold(q,3.);
        c+=star*.59*fxGlow(length(a.xy-vec2f(.196,0))-.034,.002);
        c+=star*.22*fxGlow(length(q)-.25,.0018);
    }
    let o=tube(ro,t);
    let v=tube(ro+rd,t)-o;
    let lip=-.192-.04*sin(t*2.14);
    let spanLight=boxRange(o,v,vec3f(-.409,-.163,-.163),vec3f(lip,.163,.163));
    let dt=(min(hit,spanLight.y)-spanLight.x)/32.;
    if dt>0.{
        for(var i=0;i<32;i++){
            let p=o+v*(spanLight.x+dt*(f32(i)+.5));
            let f=(p.x-lip)/(-.409-lip);
            let u=length(p.yz)/(.074+.088*f);
            c+=star*dt*mix(2.4,.25,f)*(1.-smoothstep(.72,1.,u))*(1.-f);
        }
    }
    var a=vec3f(lip,0,0);
    for(var i=0;i<11;i++){
        let j=f32(i);
        let x=fxPolar(t*.61+2.28*j)*(.119+.023*sin(j*8.));
        let b=vec3f(-.322-.039*sin(j*3.6),x);
        let line=fxTrail(o,v,a,b);
        let delta=b-o;
        if line.z<hit{
            c+=star*.34*fxGlow(line.x,.0017);
            c+=mix(star,gold,.5+.5*cos(j))*fxStar(delta,v,.0052);
        }
        a=b;
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
