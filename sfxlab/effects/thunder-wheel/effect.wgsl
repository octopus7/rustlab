const gold=vec3f(1.0,0.55,0.11);
const blue=vec3f(0.18,0.41,1);
const silver=vec3f(0.63,0.71,0.84);

fn roller(p:vec3f)->vec2f {
    let r=length(p.xy);
    let z=abs(p.z);
    let rail=length(vec2f(r-0.223,z-0.039))-0.009;
    let inner=length(vec2f(r-0.182,z-0.028))-0.006;
    let center=length(vec2f(r-0.066,z-0.051))-0.012;
    let cap=length(vec2f(r,z-0.053))-0.037;
    let hub=max(r-0.072,z-0.051);
    let q=fxFold(p.xy,22.0);
    let tread=fxBox(vec3f(q.x-0.236,q.y,z),vec3f(0.009,0.021,0.029))-0.0053;
    let pin=length(vec3f(q.x-0.223,q.y,z-0.047))-0.008;
    let lock=fxFold(p.xy,7.0);
    let claw=fxRod(vec3f(lock.xy,z),vec3f(0.174,0,0.025),vec3f(0.221,0,0.036))-0.011;
    var hit=vec2f(min(min(rail,inner),min(center,claw)),1);
    let steel=min(hub,tread);
    if steel<hit.x {hit=vec2f(steel,2);}
    if pin<hit.x {hit=vec2f(pin,3);}
    if cap<hit.x {hit=vec2f(cap,4);}
    return hit;
}

fn sprint(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(0.46+0.21*cos(t*2.86));
    let spin=fxRotate(5.64*t);
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x-0.031*sin(t*3.1),ro.y-0.271-0.016*cos(t*8.7),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let p=vec3f(spin*o.xy,o.z);
    let v=vec3f(spin*d.xy,d.z);
    let span=boxRange(p,v,vec3f(-0.26,-0.26,-0.097),vec3f(0.26,0.26,0.097));
    var col=fxFloor(ro,rd,vec3f(0.096,0.083,0.163),0.34);
    var depth=10.0;
    var z=span.x;
    for(var i=0;i<91 && z<span.y;i++){
        let q=p+v*z;
        let hit=roller(q);
        if hit.x<0.00038 {
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*roller(q+e.xyy).x+e.yyx*roller(q+e.yyx).x
                            +e.yxy*roller(q+e.yxy).x+e.xxx*roller(q+e.xxx).x);
            let tint=select(gold,silver*0.59,hit.y==2.0);
            col=fxBrass(n,v,tint)*(0.84+0.25*noise3(q*186.0));
            if hit.y==2.0 && length(q.xy)>0.198 {
                let groove=fxFold(q.xy,22.0);
                let rune=abs(abs(groove.y)+0.66*abs(q.z)-0.011);
                col+=gold*fxGlow(rune,0.00171);
            }
            if hit.y==3.0 {col=blue*1.54+0.34*fxBrass(n,v,blue);}
            if hit.y==4.0 {col=fxBrass(n,v,blue)+blue*0.73;}
            depth=z;
            break;
        }
        z+=hit.x*0.79;
    }
    for(var j=0;j<7;j++) {
        let k=f32(j);
        let angle=k*fxTau/7.0;
        var prior=vec3f(0.059*fxPolar(angle),0);
        var dist=1.0;
        for(var m=1;m<=16;m++){
            let h=f32(m)/16.0;
            let n=noise3(vec3f(k,f32(m),t*8.7))-0.5;
            let r=0.059+0.123*h;
            let point=vec3f(fxPolar(angle+(0.22+0.34*n)*sin(3.14159*h))*r,n*0.044);
            let wire=fxTrail(p,v,prior,point);
            if wire.z<depth {dist=min(dist,wire.x);}
            prior=point;
        }
        col+=blue*fxGlow(dist,0.0072)+vec3f(0.83,0.97,1)*fxGlow(dist,0.0022);
    }
    let contact=vec3f(0,-0.241,0);
    col+=gold*fxStar(contact-o,d,0.014);
    for(var j=0;j<79;j++) {
        let k=f32(j);
        let h=fract(1.61*t+hash21(vec2f(k,0.872)));
        let r=0.155+0.23*hash21(vec2f(0.14,k));
        let q=contact+vec3f(-r*h,0.163*abs(sin(h*3.14159))*abs(cos(k)),h*0.235*sin(k*2.4));
        let wire=fxTrail(o,d,q,q+vec3f(0.047,-0.018*cos(3.14*h),-0.03*sin(k*2.4)));
        if wire.z<depth {col+=gold*(1.0-wire.y)*fxGlow(wire.x,0.00194)*(1.0-h);}
    }
    for(var j=0;j<49;j++){
        let k=f32(j);
        let h=fract(t*1.7+hash21(vec2f(0.46,k)));
        let q=vec3f(0.32-h*0.683,0.227*cos(k*2.4),0.14*sin(k*2.4));
        let s=fxTrail(o,d,q,q+vec3f(0.132,0,0));
        if s.z<depth {col+=blue*(1.0-s.y)*fxGlow(s.x,0.0018)*sin(h*3.14159);}
    }
    let front=vec3f(0,0,0.083*sign(o.z));
    if dot(front-o,d)<depth+0.012 {col+=blue*fxStar(front-o,d,0.014);}
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(sprint(ro,normalize(rd+r),time)+sprint(ro,normalize(rd-r),time));
}
