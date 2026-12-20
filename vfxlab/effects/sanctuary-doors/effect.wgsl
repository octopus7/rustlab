const gold=vec3f(1.0,0.59,0.16);
const blue=vec3f(0.062,0.19,0.52);
const pearl=vec3f(0.91,0.76,0.57);
const sky=vec3f(0.27,0.74,1.0);

fn arch(p:vec2f)->f32 {
    return length(vec2f(p.x,max(0.0,p.y-0.368)));
}

fn chapel(p:vec3f,angle:f32)->vec3f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let radius=arch(q.xy);
    let base=fxBox(q-vec3f(0,0.024,0.013),vec3f(0.324,0.024,0.11));
    let step=fxBox(q-vec3f(0,0.01,0.057),vec3f(0.356,0.01,0.138));
    let wall=max(max(abs(radius-0.245)-0.039,abs(q.z)-0.034),-p.y);
    let rim=max(max(abs(abs(radius-0.245)-0.036)-0.009,abs(q.z)-0.048),-p.y);
    let baseRing=fxBox(q-vec3f(0.245,0.083,0),vec3f(0.055,0.036,0.055));
    let finial=fxBox(q-vec3f(0.245,0.369,0),vec3f(0.051,0.011,0.051));
    let studs=length(vec3f(q.x-0.245,abs(q.y-0.235)-0.116,q.z))-0.049;
    var best=vec3f(min(min(base,step),wall),1,0);
    let gilt=min(min(baseRing,finial),min(studs,rim));
    if gilt<best.x {best=vec3f(gilt,2,0);}
    let crest=max(abs(q.y-0.609)+q.x*0.86-0.067,abs(q.z)-0.055);
    if crest<best.x {best=vec3f(crest,3,0);}
    let door=fxRotate(-angle)*vec2f(0.204-q.x,q.z);
    let x=0.204-door.x;
    let trim=max(max(arch(vec2f(x,q.y))-0.204,0.045-q.y),0.001-x);
    let surface=max(trim,abs(door.y)-0.012);
    let edge=max(trim,max(abs(trim+0.017)-0.008,abs(door.y)-0.018));
    let boss=length(vec3f(x-0.042,q.y-0.28,abs(door.y)-0.026))-0.022;
    if surface<best.x {best=vec3f(surface,4,x);}
    let mould=min(edge,boss);
    if mould<best.x {best=vec3f(mould,5,x);}
    return vec3f(best.x*0.75,best.yz);
}
fn entrance(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let v=fxRotate(0.18*sin(t*0.67));
    let a=v*ro.xz;
    let b=v*rd.xz;
    let o=vec3f(a.x,ro.y,a.y+0.066);
    let d=vec3f(b.x,rd.y,b.y);
    let phase=fract(t/5.8);
    let light=smoothstep(0.07,0.37,phase)*(1.0-smoothstep(0.68,0.94,phase));
    let angle=light*(1.42+0.03*sin(4.9*t));
    var col=fxFloor(ro,rd,mix(blue,pearl,light)*0.36,0.35);
    let zone=boxRange(o,d,vec3f(-0.365,-0.001,-0.073),vec3f(0.365,0.69,0.244));
    var k=zone.x;
    var depth=7.0;
    for(var j=0;j<132 && k<zone.y;j++){
        let p=o+d*k;
        let h=chapel(p,angle);
        if h.x<0.0004 {
            depth=k;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*chapel(p+e.xyy,angle).x+e.yyx*chapel(p+e.yyx,angle).x
                           +e.yxy*chapel(p+e.yxy,angle).x+e.xxx*chapel(p+e.xxx,angle).x);
            let sun=fxFold(p.xy-vec2f(0,0.616),8.0);
            let stripe=0.5+0.5*cos(374.0*arch(p.xy));
            let inner=0.5-0.5*sign(p.x)*n.x;
            col=pearl*(0.31+0.39*stripe+0.18*n.y+0.21*fbm3(p*51.0));
            if p.y<0.049 {
                col=pearl*(0.35+0.25*n.y+0.54*fbm3(p*22.0));
                if abs(abs(p.z-0.124)-0.043)<0.003 {col=gold;}
            }
            if h.y>1.5 {col=fxBrass(n,d,gold);}
            if h.y>2.5 {
                let glyph=abs(abs(sun.x-0.028)*0.42+abs(sun.y)-0.009);
                col=fxBrass(n,d,blue)+gold*(1.0+light)*fxGlow(glyph,0.0021);
            }
            if h.y>3.5 {
                let r=length(vec2f(h.z,p.y-0.287));
                let rays=fxFold(vec2f(h.z,p.y-0.287),12.0);
                let star=abs(abs(rays.x-0.095)*0.37+abs(rays.y)-0.016);
                let frame=abs(0.58*abs(p.y-0.301)+abs(h.z)-0.162);
                let mark=min(min(star,frame),abs(abs(r-0.088)-0.046));
                col=blue*(0.28+0.36*noise3(p*143.0))+gold*fxGlow(mark,0.0018);
            }
            if h.y>4.5 {col=fxBrass(n,d,gold);}
            col+=pearl*light*inner*0.73*exp(-6.0*abs(p.x));
            break;
        }
        k+=h.x*0.85;
    }
    var lit=false;
    let gate=fxPlane(o,d,vec3f(0,0,1),-0.031);
    if gate>0.0 && gate<depth {
        let p=o+d*gate;
        let radius=arch(p.xy);
        if radius<0.212 && p.y>0.042 {
            let wind=fbm3(vec3f(p.xy*10.7+vec2f(0,-0.63*t),0.49*t));
            let sun=p.xy-vec2f(0,0.291);
            let rays=pow(0.5+0.5*sin(16.0*atan2(sun.x,sun.y)+t),4.0);
            col=mix(blue*0.58,sky,smoothstep(0.24,0.69,wind))*(0.19+0.48*light+0.29*rays);
            let ring=fract(length(sun)*7.6-0.51*t);
            col+=gold*fxGlow(ring-0.5,0.019)*0.55;
            col+=gold*(0.67+light)*exp(-16.0*length(sun));
            col+=sky*fxGlow(radius-0.197,0.006);
            depth=gate;
            lit=true;
        }
    }
    let origin=vec3f(0,0.292,0.012);
    if lit || dot(origin-o,d)<depth {col+=gold*fxStar(origin-o,d,0.023*light+0.003);}
    for(var i=0;i<47;i++){
        let f=f32(i);
        let u=fract(f*0.618+t*0.57);
        let h=fxPolar(f*2.4+u*0.48);
        let p=origin+vec3f(h*(0.063+0.249*u),0.046+0.293*u);
        let trail=fxTrail(o,d,p,mix(p,origin,0.12));
        if trail.z<depth {
            col+=mix(gold,sky,fract(f*0.21))*light*fxGlow(trail.x,0.0022)*sin(3.14159*u)*(1.0-trail.y);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(entrance(ro,normalize(rd+delta),time)+entrance(ro,normalize(rd-delta),time));
}
