const frost=vec3f(.24,1.4,1.7);
const chrome=vec3f(.61,.76,.98);
const stone=vec3f(.039,.14,.86);
const center=vec3f(0,.392,0);

fn tool(t:f32)->vec2f{
    return vec2f(.245+.027*sin(2.*t),.397+.12*sin(3.12*t));
}

fn lathe(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let cyl=vec2f(r,p.y);
    let foot=fxFold(p.xz,9.);
    let platter=max(foot.x-.246,abs(p.y-.059)-.024);
    var silver=min(platter,max(r-.189,abs(p.y-.091)-.016));
    silver=min(silver,max(r-.086,abs(p.y-.119)-.03));
    silver=min(silver,max(r-.049,abs(p.y-.147)-.033));
    let lower=vec3f(fxRotate(t*2.4)*p.xz,p.y);
    let bolt=fxFold(lower.xy,12.);
    var dark=length(cyl-vec2f(.216,.059))-.042;
    dark=min(dark,fxBox(vec3f(bolt.xy,p.y)-vec3f(.15,0,.113),vec3f(.026,.018,.009))-.003);
    var glow=min(length(cyl-vec2f(.249,.059))-.012,length(cyl-vec2f(.094,.116))-.006);
    glow=min(glow,length(cyl-vec2f(.049,.176))-.005);
    let q=fxFold(fxRotate(-.41*t)*p.xz,3.);
    let u=vec3f(q.xy,p.y);
    let joint=vec3f(.311,0,.197+.043*cos(3.12*t));
    let head=vec3f(tool(t).x,0,tool(t).y);
    let offset=vec3f(u.x,abs(u.y)-.015,u.z);
    silver=min(silver,min(fxRod(offset,vec3f(.194,0,.071),joint)-.011,fxRod(offset,joint,head)-.009));
    silver=min(silver,min(length(u-head)-.039,length(u-joint)-.036));
    dark=min(dark,min(fxRod(u,joint,head)-.008,fxRod(u,vec3f(.19,0,.072),joint)-.009));
    dark=min(dark,max(abs(u.x-head.x+.025)-.022,length(u.yz-head.yz)-.025));
    glow=min(glow,min(length(u-joint-vec3f(.03,0,0))-.014,length(u-head+vec3f(.042,0,0))-.017));
    let v=p-center;
    let facet=fxFold(fxRotate(1.73*t)*v.xz,8.);
    let girdle=fxFold(fxRotate(1.73*t+.3927)*v.xz,8.);
    let lowerFacet=.80*facet.x-.6*v.y-.092;
    let topFacet=.68*girdle.x+.733*v.y-.107;
    let gem=max(max(max(lowerFacet,topFacet),v.y-.109),facet.x-.128);
    let d=min(min(silver,dark),min(glow,gem));
    return vec2f(d,select(select(select(0.,1.,dark==d),2.,glow==d),3.,gem==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,stone*.12,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=lathe(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(lathe(p+h.xyy,t).x,lathe(p+h.yxy,t).x,lathe(p+h.yyx,t).x)-m.x);
            c=fxBrass(n,rd,select(chrome,vec3f(.077,.093,.19),m.y>0.));
            if m.y==2.{c+=frost*.87;}
            if m.y==3.{
                let i=refract(rd,n,.62);
                let inner=fxFold(fxRotate(1.73*t)*(p+i*.091).xz,8.);
                let f=.5+.5*cos(51.*inner.x+18.*inner.y+6.*i.z);
                let rim=pow(1.-clamp(dot(n,-rd),0.,1.),2.);
                c=fxBrass(n,rd,stone)+mix(stone,frost,f*f)*(.36+rim);
            }
            let occlusion=clamp(lathe(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let axle=fxTrail(ro,rd,vec3f(0,.168,0),center);
    if axle.z<hit+.005{c+=frost*.99*fxGlow(axle.x,.0045);}
    for(var i=0;i<3;i++){
        let e=fxPolar(f32(i)*fxTau/3.+.41*t);
        let h=tool(t);
        let src=vec3f(e.x*(h.x-.05),h.y,e.y*(h.x-.05));
        let y=.65*(h.y-.392);
        let face=fxFold(fxRotate(1.73*t)*e,8.).x;
        let crown=fxFold(fxRotate(1.73*t+.3927)*e,8.).x;
        let radius=min(.128/face,min((.092+.6*y)/(.80*face),(.107-.733*y)/(.68*crown)));
        let dst=center+vec3f(radius*e.x,y,radius*e.y);
        let beam=fxTrail(ro,rd,src,dst);
        if beam.z<hit+.014{
            c+=frost*1.53*fxGlow(beam.x,.0034)+vec3f(1,.74,.29)*fxStar(src-ro,rd,.007);
        }
        let flare=dst-ro;
        if dot(flare,rd)<hit+.038{
            c+=vec3f(1.8,.99,.53)*fxStar(flare,rd,.0055);
        }
        for(var j=0;j<8;j++){
            let k=f32(j)+f32(i)*8.;
            let age=fract(t*1.34+k*.618);
            let spark=dst+vec3f(fxPolar(k*2.6)*.144,.155*cos(k))*age+vec3f(0,.156*age-.139*age*age,0);
            if dot(spark-ro,rd)<hit{c+=vec3f(1.7,.63,.23)*(1.-age)*fxStar(spark-ro,rd,.0025);}
        }
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
