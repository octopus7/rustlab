const red=vec3f(1.5,.077,.053);
const blue=vec3f(.071,.42,1.63);
const steel=vec3f(.65,.75,.98);
const bronze=vec3f(1.4,.75,.12);
fn local(p:vec3f,t:f32)->vec3f{
    let v=p-vec3f(0,.309+.028*sin(1.7*t),0);
    let x=fxRotate(.55*sin(1.14*t))*v.xz;
    return vec3f(fxRotate(.098*cos(1.7*t))*vec2f(x.x,v.y),x.y);
}
fn point(t:f32)->vec3f{
    return vec3f(.089*sin(2.8*t),.14+.034*cos(5.6*t),0);
}
fn magnet(p:vec3f,t:f32)->vec2f{
    let u=local(p,t);
    let q=vec3f(abs(u.x),u.yz);
    let v=vec2f(length(vec2f(q.x,min(q.y,0.)))-.188,q.z);
    let hull=max(max(abs(v.x)-.047,abs(v.y)-.049),q.y-.119)-.009;
    let tip=fxBox(q-vec3f(.188,.15,0),vec3f(.048,.037,.049))-.007;
    var metal=max(max(abs(v.x)-.059,abs(v.y)-.059),abs(q.y-.094)-.009)-.004;
    let phase=clamp(round((q.y+.008)/.024),0.,3.);
    let ring=fxBox(vec3f(q.x-.188,q.y+.008-.024*phase,q.z),vec3f(.055,.003,.054))-.006;
    metal=min(metal,ring);
    metal=min(metal,max(max(abs(v.x)-.058,abs(v.y)-.059),abs(q.x)-.017)-.004);
    let root=u-point(t);
    let crown=fxFold(fxRotate(2.4*t)*root.xz,5.);
    let gem=.81*crown.x+.57*abs(root.y)-.033;
    let d=min(min(hull,tip),min(metal,gem));
    return vec2f(d,select(select(select(select(0.,1.,u.x>0.),2.,tip==d),3.,metal==d),4.,gem==d));
}
fn field(u:f32,j:f32)->vec3f{
    let w=sin(3.14159*u);
    let r=fxPolar(j*fxTau/11.);
    return vec3f(-.188*cos(3.14159*u),.184+.076*w+.079*r.x*w,.168*r.y*w);
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,vec3f(.055,.064,.085),.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=magnet(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(magnet(p+h.xyy,t).x,magnet(p+h.yxy,t).x,magnet(p+h.yyx,t).x)-m.x);
            let localPoint=local(p,t);
            let pole=select(red,blue,m.y==1.);
            let tint=select(select(pole,steel,m.y>1.),bronze,m.y==3.);
            c=fxBrass(n,rd,tint)+select(vec3f(0),mix(red,blue,.6),m.y==4.);
            if m.y<2. && localPoint.y<-.036 {
                let r=length(localPoint.xy);
                let a=atan2(localPoint.x,-localPoint.y);
                let ring=fxGlow(r-.188,.002)*(.4+.5*pow(.5+.5*cos(18.*a+3.*t),3.));
                c+=pole*(.11+ring);
            }
            let occlusion=clamp(magnet(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let o=local(ro,t);
    let v=local(ro+rd,t)-o;
    for(var i=0;i<11;i++){
        let j=f32(i);
        let age=fract(j*.618+t*.47);
        var a=field(0.,j);
        for(var k=1;k<=20;k++){
            let u=f32(k)/20.;
            let b=field(u,j);
            let trail=fxTrail(o,v,a,b);
            if trail.z<hit{
                let pulse=exp(-520.*(age-u)*(age-u));
                c+=mix(red,blue,smoothstep(.16,.84,u))*(.29+.41*pulse)*fxGlow(trail.x,.00195);
            }
            a=b;
        }
        let spark=field(age,j)-o;
        if dot(spark,v)<hit{c+=mix(red,blue,age)*fxStar(spark,v,.0047);}
    }
    for(var k=0;k<2;k++){
        let source=vec3f(select(-.188,.188,k==1),.188,0);
        let bridge=fxTrail(o,v,source,point(t));
        if bridge.z<hit+.012{c+=select(red,blue,k==1)*fxGlow(bridge.x,.0027);}
    }
    c+=vec3f(.58,.12,.97)*fxGlow(fxRay(point(t)-o,v),.036)*.57;
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
