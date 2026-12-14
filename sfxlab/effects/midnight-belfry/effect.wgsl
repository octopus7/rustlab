const pearl = vec3f(.48,.90,1.35);
const brass = vec3f(1.29,.69,.19);
const enamel = vec3f(.075,.22,.36);

fn belfry(p:vec3f,t:f32)->vec2f {
    let q=vec3f(max(abs(p.x),abs(p.z)),p.y,min(abs(p.x),abs(p.z)));
    let corner=vec2f(q.x-.095,q.z-.095);
    let height=q.y;
    let tower=max(q.x-.114,abs(q.y-.402)-.111);
    let foot=max(q.x-.147,abs(height-.055)-.019);
    let slope = q.x-(.167-.85*(height-.53));
    let facet = fract((height-.526)/.036);
    let roof=max(max(slope-.005*(1.-facet),.522-height),height-.70);
    var metal=min(max(length(corner)-.014,abs(height-.185)-.113),foot);
    metal=min(metal,min(max(q.x-.144,abs(height-.295)-.012),max(q.x-.145,abs(height-.526)-.01)));
    metal=min(metal,min(max(q.x-.134,abs(height-.092)-.008),max(q.x-.122,abs(height-.274)-.006)));
    metal=min(metal,min(length(q-vec3f(.126,.116,.126))-.016,length(p-vec3f(0,.695,0))-.018));
    metal=min(metal,max(max(abs(q.z-q.x)-.006,abs(q.x-(.167-.85*(height-.53)))-.005),abs(height-.615)-.088));
    metal=min(metal,max(length(q.xz)-.005,abs(height-.711)-.023));
    var bell=vec3f(p.x,fxRotate(.42*sin(t*fxTau*.58))*(p.yz-vec2f(.265,0)));
    let r=length(bell.xz);
    metal=min(metal, max(abs(r-(.029+3.1*bell.y*bell.y))-.004,abs(bell.y+.053)-.052));
    metal=min(metal,length(vec2f(r-.064,bell.y+.104))-.006);
    metal=min(metal,fxRod(bell,vec3f(0),vec3f(0,-.128,0))-.005);
    let stripe = max(abs(slope)-.008,abs(height-.554)-.003);
    let cap = max(abs(slope)-.008,abs(height-.655)-.003);
    let star = max(abs(slope)-.011,abs(height-.605)+.74*q.z-.019);
    metal=min(metal,min(star,min(stripe,cap)));
    let clapper=length(bell+vec3f(0,.126,0))-.014;
    let face=q.yz-vec2f(.407,0);
    let dial=vec2f(length(face),q.x-.123);
    metal=min(metal,length(dial-vec2f(.093,0))-.008);
    let index=fxFold(face,12.);
    let tick=max(max(abs(index.x-.074)-.009,abs(index.y)-.003),abs(q.x-.127)-.003);
    let direction=select(-1.,1.,abs(p.x)>abs(p.z))*sign(select(p.z,p.x,abs(p.x)>abs(p.z)));
    let f=vec3f(p.y-.407,select(p.x,p.z,abs(p.x)>abs(p.z))*direction,q.x-.131);
    let phase=floor(t*6.0)+smoothstep(.56,1.,fract(t*6.0));
    let needle=fxRod(f,vec3f(0),vec3f(.069*fxPolar(-phase*.132),0))-.003;
    let hours=fxRod(f,vec3f(0),vec3f(.044*fxPolar(2.09-t*.066),0))-.005;
    let clock=max(dial.x-.091,abs(q.x-.122)-.002);
    let body=min(min(tower,roof),min(needle,hours));
    let gem=min(clock,min(clapper,length(p-vec3f(0,.74,0))-.012));
    metal=min(metal,min(tick,length(f-vec3f(0,0,.006))-.009));
    let nearest=min(body,min(metal,gem));
    return vec2f(nearest,select(select(1.,0.,body==nearest),2.,gem==nearest));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let cycle=fract(t*1.16+.25);
    let wave=exp(-4.*cycle);
    var c=fxFloor(ro,rd,pearl*.103,.29);
    let span=boxRange(ro,rd,vec3f(-.19,.01,-.19),vec3f(.19,.76,.19));
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<98;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let d=belfry(p,t);
        if d.x<.00047{
            let e=vec2f(.00042,0);
            let n=normalize(vec3f(belfry(p+e.xyy,t).x,belfry(p+e.yxy,t).x,belfry(p+e.yyx,t).x)-d.x);
            let tint=select(select(enamel,brass,d.y>0.),pearl,d.y>1.);
            c=fxBrass(n,rd,tint)+pearl*(select(.0,.47,d.y>1.)+.59*wave*exp(-19.*abs(p.y-.18)));
            hit=z;
            break;
        }
        z+=.72*d.x;
    }
    for(var k=0;k<3;k++){
        let u=fract(cycle+f32(k)/3.);
        let d=fxPlane(ro,rd,vec3f(0,1,0),.157-.128*u);
        if d>0. && d<hit {
            let x=ro.xz+rd.xz*d;
            let dist=abs(length(x)-(.059+.348*u));
            let sc=fxFold(x,24.);
            let w=.50+.50*exp(-9000.*sc.y*sc.y);
            c+=pearl*2.3*fxGlow(dist,.003)*w*(1.-smoothstep(.32,1.,u));
        }
    }
    for(var i=0;i<21;i++){
        let j=f32(i);
        let u=fract(t*.34+j*.382);
        let x=fxPolar(1.71*j+.62*t)*(.186+.084*sin(3.14159*u));
        let delta=vec3f(x.x,.09+.55*u,x.y)-ro;
        if dot(delta,rd)<hit{c+=brass*fxStar(delta,rd,.0027)*sin(u*3.14159);}
    }
    c+=pearl*fxStar(vec3f(0,.74,0)-ro,rd,.006)*(.56+wave);
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
