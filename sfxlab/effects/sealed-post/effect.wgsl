const rose=vec3f(1.62,.067,.165);
const gold=vec3f(1.51,.75,.183);
const silk=vec3f(1.12,.91,.65);
fn fly(p:vec3f,t:f32)->vec3f{
    let v=p-vec3f(.021*sin(1.8*t),.336+.04*cos(5.6*t),.026*cos(.9*t));
    let u=fxRotate(.55*sin(t*.96))*v.xz;
    return vec3f(fxRotate(.149*cos(1.8*t))*vec2f(u.x,v.y),u.y);
}
fn letter(p:vec3f,t:f32)->vec2f{
    let v=fly(p,t);
    let q=vec3f(abs(v.x),v.yz);
    let paper=fxBox(v,vec3f(.151,.102,.018))-.005;
    let flap=max(max(.82*q.x-q.y-.026,q.y-.103),abs(q.z-.027)-.005);
    let border=max(abs(q.z-.028)-.006,abs(.82*q.x-q.y-.026)-.003);
    let lower=max(abs(q.z-.024)-.004,abs(.66*q.x+q.y)-.003);
    let seam=max(max(q.x-.154,abs(q.y)-.104),min(border,lower));
    var ivory=min(paper,flap);
    var metal=min(seam,length(q-vec3f(.164,.033,0))-.035);
    let ring=length(vec2f(length(q.xy-vec2f(0,-.028))-.044,q.z-.047))-.006;
    metal=min(metal,ring);
    var wax=max(length(q.xy-vec2f(0,-.028))-.046,abs(q.z-.041)-.011);
    let root=vec3f(.164,.033,0);
    let u=vec3f(fxRotate(-.37-.53*sin(5.6*t))*((q-root).xy),q.z);
    for(var i=0;i<5;i++){
        let j=f32(i);
        let w=vec3f(fxRotate(-.62+.236*j)*u.xy,u.z);
        let len=.219-.018*j;
        let feather=length(w*vec3f(.23,1.,1.1)-vec3f(.23*len*.50,0,0))-.023+.0019*j;
        ivory=min(ivory,feather);
        metal=min(metal,fxRod(w,vec3f(.029,0,.017),vec3f(len-.019,0,.014))-.005);
        wax=min(wax,length(w-vec3f(len-.013,0,.005))-.009);
    }
    let d=min(ivory,min(metal,wax));
    return vec2f(d,select(select(0.,1.,metal==d),2.,wax==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,rose*.034,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<118;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=letter(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(letter(p+h.xyy,t).x,letter(p+h.yxy,t).x,letter(p+h.yyx,t).x)-m.x);
            let v=fly(p,t);
            let dye=select(select(silk,gold,m.y>0.),rose,m.y==2.);
            c=fxBrass(n,rd,dye)+.25*dye;
            if m.y==2.{
                let h=v.xy-vec2f(0,-.028);
                let star=fxFold(h,5.);
                let rune=abs(star.y)+star.x*.37-.011;
                c+=gold*fxGlow(rune,.002);
            }
            if abs(v.z)<.028 && v.z<-.018{
                let a=abs(v.x)+abs(v.y)*1.46-.146;
                let crest=fxFold(v.xy,6.);
                let crestEdge=abs(crest.y)+.34*crest.x-.023;
                c*=1.-.72*exp(-225.*dot(v.xy,v.xy));
                c+=gold*.76*fxGlow(a,.003)+rose*.86*fxGlow(crestEdge,.003);
            }
            let occlusion=clamp(letter(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.9*m.x;
    }
    for(var i=0;i<39;i++){
        let j=f32(i);
        let u=fract(j*.618+t*.77);
        let k=select(-1.,1.,i%2==0);
        let a=vec3f(k*(.151+.148*hash21(vec2f(j,2.))+.032*sin(7.*u+j)),.386-.314*u,.129*sin(j*4.3));
        let d=a-ro;
        if dot(d,rd)<hit{c+=mix(gold,rose,u)*fxStar(d,rd,.0036)*sin(3.14*u);}
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
