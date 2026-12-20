const honey=vec3f(1.7,.88,.075);
const soot=vec3f(.12,.093,.142);
const mint=vec3f(.12,1.45,1.12);

fn hover(t:f32)->vec3f{
    return vec3f(.041*sin(1.22*t),.37+.044*sin(2.44*t),.041*cos(t));
}
fn cabin(p:vec3f,t:f32)->vec3f{
    let v=p-hover(t);
    let x=fxRotate(.38*sin(t*.67))*v.xz;
    return vec3f(fxRotate(.092*cos(1.22*t))*vec2f(x.x,v.y),x.y);
}
fn copter(p:vec3f,t:f32)->vec2f{
    let b=cabin(p,t);
    let q=vec3f(abs(b.x),b.yz);
    let body=length(q*vec3f(1.,1.12,.765))-.116;
    let stripe=abs(fract((q.z+.006)*10.)-.5);
    var painted=body;
    var black=max(body-.002,(stripe-.191)*.1);
    var gem=1.;
    let lens=vec3f(.052,.014,.126);
    black=min(black,length(q-lens)-.052);
    gem=min(gem,length(q-lens-vec3f(.007,0,.022))-.042);
    black=min(black,length(q-lens-vec3f(.004,.002,.058))-.021);
    gem=min(gem,length(q-lens-vec3f(-.003,.011,.075))-.007);
    let stem=vec3f(.059+.02*sin(4.7*t),.194,.068);
    black=min(black,fxRod(q,vec3f(.023,.07,.049),stem)-.006);
    gem=min(gem,length(q-stem)-.015);
    let axle=vec3f(.228,.072,0);
    black=min(black,fxRod(q,vec3f(.056,.021,0),axle)-.017);
    painted=min(painted,fxRod(q,vec3f(.061,.032,.011),axle+vec3f(0,.014,.015))-.008);
    painted=min(painted,length(q-vec3f(.149,.048,.0))-.023);
    painted=min(painted,max(length(q.xz-axle.xz)-.041,abs(q.y-.072)-.038)-.005);
    black=min(black,length(vec2f(length(q.xz-axle.xz)-.041,q.y-.069))-.007);
    black=min(black,fxRod(q,axle,axle+vec3f(0,.084,0))-.011);
    gem=min(gem,length(q-axle-vec3f(0,.089,0))-.014);
    let plane=q-axle-vec3f(0,.067,0);
    let rotor=fxFold(fxRotate(22.*t*sign(b.x))*plane.xz,3.);
    let blade=vec3f(rotor.x,fxRotate(.29)*vec2f(plane.y,rotor.y));
    let fin=fxBox(blade-vec3f(.068,0,0),vec3f(.061,.001,.014))-.003;
    black=min(black,fin);
    gem=min(gem,max(fin-.001,abs(blade.x-.114)-.009));
    painted=min(painted,max(fin-.001,abs(blade.x-.07)-.021));
    let rail=vec3f(.077,-.151,.092);
    let strut=vec3f(q.xy,abs(q.z));
    painted=min(painted,fxRod(strut,vec3f(.035,-.056,.041),rail)-.009);
    black=min(black,fxRod(strut,vec3f(rail.xy,0),rail)-.011);
    painted=min(painted,fxRod(strut,rail,rail+vec3f(0,.023,.033))-.011);
    let d=min(painted,min(black,gem));
    return vec2f(d,select(select(0.,1.,black==d),2.,gem==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.46,.145,-.32),vec3f(.46,.66,.32));
    var c=fxFloor(ro,rd,honey*.055,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=copter(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(copter(p+h.xyy,t).x,copter(p+h.yxy,t).x,copter(p+h.yyx,t).x)-m.x);
            let tint=select(select(honey,soot,m.y>0.),mint,m.y>1.);
            c=fxBrass(n,rd,tint)+select(vec3f(0.),mint*.91,m.y==2.);
            let occlusion=clamp(copter(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let o=cabin(ro,t);
    let d=cabin(ro+rd,t)-o;
    let rotor=fxPlane(o,d,vec3f(0,1,0),.139);
    if rotor>0. && rotor<hit+.006{
        let v=o+rotor*d;
        let q=vec2f(abs(v.x)-.228,v.z);
        let a=atan2(q.y,q.x)+22.*t*sign(v.x);
        let delta=length(q)-.114;
        c+=mint*(.18+.67*pow(.5+.5*cos(a*3.),2.))*fxGlow(delta,.006);
    }
    let flow=boxRange(o,d,vec3f(-.416,-.322,-.19),vec3f(.416,.038,.19));
    let end=min(hit,flow.y);
    if flow.x<end {
        let dt=(end-flow.x)/32.;
        for(var k=0;k<32;k++){
            let v=o+d*(flow.x+dt*(f32(k)+.5));
            let j=vec2f(abs(v.x)-.228,v.z);
            let u=.038-v.y;
            let mist=noise3(vec3f(j*17.,v.y*9.+t*4.));
            let wind=length(j)-(.062+.19*u);
            c+=mix(honey,mint,u*2.)*(.82*mist*mist*exp(-600.*wind*wind)*sin(8.72*u))*dt;
        }
    }
    for(var i=0;i<46;i++){
        let j=f32(i);
        let side=select(-1.,1.,i%2==0);
        let f=fract(t*.88+j*.3819);
        let r=.063+.046*f+.021*cos(j*4.7);
        let x=vec2f(side*.228,0)+r*fxPolar(j*1.4+side*(f*8.-t*3.));
        let p=vec3f(x.x,.047-f*.325,x.y);
        let trail=fxTrail(o,d,p,p+vec3f((x.y*side)*.13,.021,side*(side*.228-x.x)*.13));
        if trail.z<hit{c+=mix(honey,mint,f)*fxGlow(trail.x,.0028)*sin(3.14*f);}
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
