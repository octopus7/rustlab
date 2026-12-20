const gild=vec3f(1.48,.675,.17);
const ink=vec3f(.052,.124,.23);
const ember=vec3f(1.39,.077,.11);
const ice=vec3f(.16,.9,1.62);
fn bearing(t:f32)->f32{
    return t*.74+sin(2.31*t)*.51;
}
fn compass(p:vec3f,t:f32)->vec2f{
    let center=vec3f(0,.329+.019*sin(t*1.14),0);
    let v=p-center;
    let q=vec3f(v.x,fxRotate(.49)*v.yz);
    let r=length(q.xy);
    let drum=vec2f(r,q.z);
    let step=fxFold(q.xy,16.);
    var housing=max(r-.298,abs(q.z+.027)-.025);
    let face=max(r-.262,abs(q.z)-.01);
    var gold=min(length(drum-vec2f(.286,0))-.019,length(drum-vec2f(.242,.009))-.007);
    gold=min(gold,length(drum-vec2f(.304,-.041))-.007);
    gold=min(gold,length(vec2f(length(q.xy-vec2f(0,.336))-.041,q.z+.026))-.01);
    gold=min(gold,length(vec2f(length(q.xy-vec2f(0,-.321))-.026,q.z+.026))-.006);
    gold=min(gold,length(vec3f(step.xy,q.z)-vec3f(.286,0,.013))-.014);
    let pin=length(vec2f(r-.036,q.z-.057))-.007;
    gold=min(gold,min(pin,max(r-.024,abs(q.z-.024)-.068)));
    let z=fxRotate(-bearing(t))*q.xy;
    let arrow=max(max(abs(z.x)-.242,abs(z.y)+.23*abs(z.x)-.057),abs(q.z-.047)-.008);
    let lip=max(max(abs(z.x)-.252,abs(z.y)+.23*abs(z.x)-.065),abs(q.z-.047)-.006);
    gold=min(gold,lip);
    let gem=length(q-vec3f(0,0,.092))-.022;
    let d=min(min(gold,housing),min(face,min(arrow,gem)));
    let kind=select(select(0.,1.,d==face),2.,d==gold);
    return vec2f(d,select(kind,select(3.,4.,z.x>0. || d==gem),d==arrow || d==gem));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,ice*.042,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=compass(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(compass(p+h.xyy,t).x,compass(p+h.yxy,t).x,compass(p+h.yyx,t).x)-m.x);
            let tint=select(select(ink,gild,m.y==2.),select(ember,ice,m.y==4.),m.y>2.);
            c=fxBrass(n,rd,tint);
            if m.y==1.{
                let v=p-vec3f(0,.329+.019*sin(t*1.14),0);
                let q=vec3f(v.x,fxRotate(.49)*v.yz);
                let u=fxFold(q.xy,8.);
                let a=fxFold(q.xy,64.);
                let mark=max(abs(a.y)-.0018,abs(a.x-.227)-.008);
                let outer=max(abs(u.y)+u.x*.24-.049,.078-u.x);
                c+=gild*(.59*fxGlow(outer,.0025)+fxGlow(mark,.0025));
            }
            if m.y==0.{
                let v=p-vec3f(0,.329+.019*sin(t*1.14),0);
                let q=vec3f(v.x,fxRotate(.49)*v.yz);
                let r=length(q.xy);
                let folded=fxFold(fxRotate(.26*t)*q.xy,12.);
                let rune=abs(folded.x-.226)+abs(folded.y)-.028;
                let ring=min(abs(r-.274),abs(r-.182));
                let mariner=fxFold(fxRotate(-bearing(t))*q.xy,8.);
                let flare=abs(mariner.y)+.24*mariner.x-.036;
                let star=length(mariner.xy-vec2f(.149,0));
                c+=gild*(.88*fxGlow(ring,.003)+.73*fxGlow(rune,.003)+.8*fxGlow(flare,.004));
                c+=ice*(fxGlow(star,.006)+1.6*fxGlow(r,.022));
            }
            if m.y>=3.{c+=tint*.42;}
            let occlusion=clamp(compass(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let center=vec3f(0,.329+.019*sin(t*1.14),0);
    let q=ro-center;
    let o=vec3f(q.x,fxRotate(.49)*q.yz);
    let v=vec3f(rd.x,fxRotate(.49)*rd.yz);
    var a=vec3f(.328*fxPolar(bearing(t)),.066);
    let beam=fxTrail(o,v,vec3f(.236*fxPolar(bearing(t)),.047),a);
    if beam.z<hit+.009{c+=ice*fxGlow(beam.x,.0035);}
    let star=a-o;
    if dot(star,v)<hit+.02{c+=ice*1.23*fxStar(star,v,.011);}
    for(var k=1;k<34;k++){
        let f=f32(k)/33.;
        let b=vec3f(.328*fxPolar(bearing(t-.64*f)),.066);
        let ray=fxTrail(o,v,a,b);
        if ray.z<hit{c+=ice*fxGlow(ray.x,.0028)*(1.-f)*.48;}
        a=b;
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
