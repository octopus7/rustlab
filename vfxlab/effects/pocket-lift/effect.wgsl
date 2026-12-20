const jade=vec3f(.072,1.44,.71);
const brass=vec3f(1.28,.64,.19);
const basalt=vec3f(.145,.29,.25);

fn channel(u:f32)->f32{
    return u*fxTau*1.37-.79;
}
fn at(u:f32)->vec3f{
    let emerge=smoothstep(.0,.135,min(u,1.-u));
    let p=(.032+.206*emerge)*fxPolar(channel(u));
    return vec3f(p.x,.103+.063*emerge+u*.468,p.y);
}
fn lift(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let cyl=vec2f(r,p.y);
    let thread=fract((p.y-.084)/.071-atan2(p.z,p.x)/fxTau+t*1.06);
    let groove=abs(thread-.5);
    let upright=max(r-.048-.017*smoothstep(.094,.32,groove),abs(p.y-.329)-.284);
    let disk=fxFold(p.xz,12.);
    var metal=max(disk.x-.146,abs(p.y-.051)-.029);
    metal=min(metal,min(length(cyl-vec2f(.147,.051))-.009,length(cyl-vec2f(.092,.078))-.011));
    metal=min(metal,max(r-.094,abs(p.y-.588)-.013));
    metal=min(metal,length(cyl-vec2f(.085,.618))-.008);
    var lamp=min(length(cyl-vec2f(.096,.048))-.04,length(p-vec3f(0,.631,0))-.047);
    var dark=upright;
    let phase=fract(t*2.15);
    let index=round((p.y-.133)/.026-phase);
    for(var i=-2;i<=2;i++){
        let j=clamp(index+f32(i),0.,17.);
        let u=(j+phase)/18.;
        let emerge=smoothstep(.0,.135,min(u,1.-u));
        let x=fxRotate(-channel(u))*p.xz;
        let q=vec3f(x.x,p.y-.103-u*.468,x.y);
        let end=.066+.206*emerge;
        let ramp=max(max(.056-x.x,x.x-end),abs(x.y)-.195*x.x);
        let step=max(ramp,abs(q.y)-.011*emerge);
        dark=min(dark,step);
        metal=min(metal,max(max(ramp,abs(x.x-end+.017)-.012),abs(q.y)-.013*emerge));
        let arrow=max(abs(q.y-.012*emerge)-.002,max(abs(abs(q.z)+q.x-.182)-.004,abs(q.z)-.018));
        lamp=min(lamp,max(arrow,ramp));
        let rail=vec3f(end-.034,0,0);
        metal=min(metal,fxRod(q,rail,rail+vec3f(0,.063*emerge,0))-.006*emerge);
        lamp=min(lamp,length(q-rail-vec3f(0,.063*emerge,0))-.010*emerge);
    }
    let d=min(metal,min(lamp,dark));
    return vec2f(d,select(select(0.,1.,dark==d),2.,lamp==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,jade*.056,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<120;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=lift(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(lift(p+h.xyy,t).x,lift(p+h.yxy,t).x,lift(p+h.yyx,t).x)-m.x);
            let tint=select(select(brass,basalt,m.y>0.),jade,m.y==2.);
            c=fxBrass(n,rd,tint)+select(vec3f(0),jade*.75,m.y==2.);
            if length(p.xz)<.067 && m.y==1.{
                c+=brass*.48*smoothstep(.05,.067,length(p.xz));
            }
            let occlusion=clamp(lift(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=min(.025,.66*m.x);
    }
    let pulse=fract(t*.54);
    var a=at(.055);
    for(var i=1;i<=54;i++){
        let u=.055+.89*f32(i)/54.;
        let b=at(u);
        let edge=fxTrail(ro,rd,a,b);
        if edge.z<hit+.006{
            let hold=exp(-451.*(pulse-u)*(pulse-u));
            c+=mix(jade*.59,vec3f(2.3,1.58,.46),hold)*fxGlow(edge.x,.0028+.003*hold);
        }
        a=b;
    }
    let star=at(pulse)-ro;
    if dot(star,rd)<hit+.012{
        c+=vec3f(1.1,1.25,.5)*fxStar(star,rd,.009)*smoothstep(.094,.196,min(pulse,1.-pulse));
    }
    c+=jade*.45*fxGlow(fxRay(vec3f(0,.631,0)-ro,rd),.052);
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
