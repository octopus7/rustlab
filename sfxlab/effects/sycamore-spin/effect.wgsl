const gold=vec3f(1.0,0.62,0.134);
const stem=vec3f(0.54,0.244,0.07);
const amber=vec3f(0.971,0.27,0.049);

fn whorl(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let h=clamp((q.x-0.026)/0.298,0.0,1.0);
    let taper=pow(max(0.0,sin(h*3.141593)),0.67);
    let side=sign(p.x);
    let center=0.19*h+0.078*h*h+0.021*sin(t*3.78+h*2.41)*h;
    let u=fxRotate(side*(0.21+0.61*h))*vec2f(q.y-center,q.z);
    let rib=length(vec2f(u.x+0.083*taper,u.y+1.86*u.x*u.x+0.022*taper))-0.0043;
    let width=0.086*taper;
    let warp=u.y+1.86*u.x*u.x+0.022*taper;
    let wing=max(abs(warp)-0.0026,abs(u.x)-width);
    let nut=length(vec3f((q.x-0.038)*0.88,p.y*0.78,p.z))-0.042;
    let stalk=fxRod(q,vec3f(0.027,0,0),vec3f(0,-0.137,0.018))-0.0056;
    var hit=vec2f(min(stalk,nut),1.0);
    let membrane=max(max(0.025-q.x,q.x-0.324),wing);
    if membrane<hit.x {hit=vec2f(membrane,2);}
    let vein=max(max(0.025-q.x,q.x-0.324),rib);
    if vein<hit.x {hit=vec2f(vein,3);}
    return hit;
}

fn flight(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(t*3.11+0.24);
    let tilt=fxRotate(-0.21+0.33*cos(t*2.61));
    let x=tilt*vec2f(ro.x-0.019*sin(t),ro.y-0.252-0.039*cos(t*2.23));
    let y=tilt*rd.xy;
    let a=yaw*vec2f(x.x,ro.z);
    let b=yaw*vec2f(y.x,rd.z);
    let o=vec3f(a.x,x.y,a.y);
    let d=vec3f(b.x,y.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.114,0.083,0.029),0.27);
    let span=boxRange(o,d,vec3f(-0.335,-0.154,-0.138),vec3f(0.335,0.337,0.138));
    var z=span.x;
    var depth=9.0;
    for(var i=0;i<154 && z<span.y;i++){
        let p=o+d*z;
        let hit=whorl(p,t);
        if hit.x<0.00036 {
            let e=vec2f(0.00044,-0.00044);
            let n=normalize(e.xyy*whorl(p+e.xyy,t).x+e.yyx*whorl(p+e.yyx,t).x
                           +e.yxy*whorl(p+e.yxy,t).x+e.xxx*whorl(p+e.xxx,t).x);
            let grain=noise3(p*vec3f(42,158,166));
            col=fxBrass(n,d,stem)*0.45+stem*(0.33+0.51*grain+0.31*n.y);
            if hit.y==2.0 {
                let h=clamp((abs(p.x)-0.026)/0.298,0.0,1.0);
                let bend=0.19*h+0.078*h*h+0.021*sin(t*3.78+h*2.41)*h;
                let u=fxRotate(sign(p.x)*(0.21+0.61*h))*vec2f(p.y-bend,p.z);
                let veins=0.5+0.5*cos(141.0*h-51.0*u.x+0.83*grain);
                let edge=abs(u.x)/(0.086*pow(max(0.001,sin(h*3.14159)),0.67));
                let tone=mix(vec3f(0.79,0.114,0.043),gold,smoothstep(0.1,0.91,h));
                col=tone*(0.71+0.24*veins+0.13*grain+0.26*n.y)+gold*smoothstep(0.89,0.99,edge)*0.64;
            }
            if hit.y==3.0 {col=fxBrass(n,d,gold)+gold*0.44;}
            depth=z;
            break;
        }
        z+=hit.x*0.45;
    }
    for(var i=0;i<2;i++) {
        let side=2.0*f32(i)-1.0;
        let tip=vec3f(side*0.323,0.267+0.021*sin(t*3.78+2.41),0);
        var prior=tip;
        var energy=0.0;
        for(var m=1;m<=33;m++){
            let h=f32(m)/33.0;
            let q=fxPolar(h*3.14)*side*(0.323-0.026*h);
            let p=vec3f(q.x,tip.y-0.171*h,q.y);
            let line=fxTrail(o,d,prior,p);
            if line.z<depth {energy=max(energy,fxGlow(line.x,0.0028)*(1.0-h));}
            prior=p;
        }
        col+=gold*(energy+fxStar(tip-o,d,0.0061));
    }
    for(var i=0;i<91;i++){
        let k=f32(i);
        let h=fract(t*0.71+hash21(vec2f(k,0.61)));
        let q=fxPolar(k*2.4+h*3.51)*(0.061+0.243*hash21(vec2f(0.4,k)));
        let p=vec3f(q.x,0.278-h*0.444,q.y);
        if dot(p-o,d)<depth {col+=mix(amber,gold,h)*fxStar(p-o,d,0.0023)*sin(h*3.14159);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(flight(ro,normalize(rd+r),time)+flight(ro,normalize(rd-r),time));
}
