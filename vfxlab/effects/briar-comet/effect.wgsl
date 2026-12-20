fn flight(u:f32)->vec3f {
    let t=clamp(u,0.0,1.0);
    return vec3f(-0.247+0.384*t,0.112+0.435*(1.0-t*t),0.151*sin(5.71*t));
}
fn burst(i:f32,u:f32,t:f32)->vec3f {
    let a=i*2.39996;
    let seed=hash21(vec2f(i,18.41));
    let r=(0.197+0.103*seed)*u;
    let dir=fxPolar(a+0.761*sin(u*3.14159)+0.21*t);
    let base=flight(1.0);
    let y=(0.173+0.217*seed)*sin(2.37*u)+0.078*seed*u;
    return vec3f(base.x*(1.0-u)+r*dir.x,0.026+y,base.z*(1.0-u)+r*dir.y);
}
fn seedHull(p:vec3f)->vec3f {
    let bump=length(p)-0.078;
    let row=round(atan2(p.y,length(p.xz))*2.12);
    let h=row/2.12;
    let sector=fxFold(fxRotate(row*0.33)*p.xz,10.0);
    let n=vec3f(cos(h),sin(h),0);
    let q=vec3f(sector.x,p.y,sector.y);
    let d=dot(q,n);
    let radius=0.021*clamp((0.123-d)/0.052,0.0,1.0);
    let spine=max(max(0.066-d,d-0.123),length(q-n*d)-radius);
    return vec3f(min(bump,spine),select(0.0,1.0,spine<bump),d);
}
fn collision(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let age=fract(0.379*t+0.59);
    let arrive=clamp(age/0.56,0.0,1.0);
    let spent=clamp((age-0.56)/0.44,0.0,1.0);
    let center=flight(arrive);
    let scale=0.001+0.999*smoothstep(0.0,0.102,age)*(1.0-smoothstep(0.71,1.0,spent));
    let gold=vec3f(1.0,0.607,0.104);
    let lime=vec3f(0.482,1.0,0.187);
    let bark=vec3f(0.239,0.313,0.067);
    var color=fxFloor(ro,rd,lime*0.083,0.347);
    var stop=5.0;
    let spin=fxRotate(7.1*t);
    let tilt=fxRotate(3.65*t);
    let delta=ro-center;
    let span=fxBall(delta,rd,0.132*scale);
    var z=span.x;
    for(var k=0;k<89 && z<span.y;k++){
        let p=(delta+rd*z)/scale;
        let v=vec3f(tilt*p.xy,p.z);
        let q=vec3f(spin*v.xz,v.y).xzy;
        let m=seedHull(q);
        if m.x*scale<0.00049 {
            let e=vec2f(0.00081,-0.00081);
            let n=normalize(e.xyy*seedHull(q+e.xyy).x+e.yyx*seedHull(q+e.yyx).x+
                       e.yxy*seedHull(q+e.yxy).x+e.xxx*seedHull(q+e.xxx).x);
            let light=0.49+0.62*max(0.0,dot(n,normalize(vec3f(-0.49,0.87,0.63))));
            color=bark*light+lime*(0.41+0.46*sin(34.0*q.x+3.4*t));
            if m.y>0.5 {color=mix(bark,gold,smoothstep(0.062,0.119,m.z))*light;}
            stop=z;
            break;
        }
        z+=0.61*m.x*scale;
    }
    var streaks=vec3f(0);
    for(var j=0;j<14;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,18.41));
        var last=center;
        let angle=f*2.39996+t*4.3;
        for(var k=1;k<=11;k++){
            let u=f32(k)/11.0;
            let u0=age/0.56-u*0.703;
            let axis=fxPolar(angle-u*6.34);
            let pos=flight(u0)+vec3f(axis.x,0.32*cos(angle+u),axis.y)*(0.104+0.06*seed)*u;
            let ray=fxTrail(ro,rd,last,pos);
            if ray.z<stop && u0>0.0 && u0<1.0 {
                let weight=(1.0-u)*(1.0-smoothstep(0.38,0.71,spent));
                streaks+=mix(lime,gold,seed)*weight*fxGlow(ray.x,0.0024+0.0021*seed)*0.34;
            }
            last=pos;
        }
        let growth=smoothstep(0.0,0.32,spent)*(1.0-smoothstep(0.64,1.0,spent));
        last=burst(f,0.0,spent);
        for(var k=1;k<=18 && growth>0.03;k++){
            let u=f32(k)/18.0;
            let next=burst(f,growth*u,spent);
            let shoot=fxTrail(ro,rd,last,next);
            let near=u-(1.0-shoot.y)/18.0;
            let w=0.016-0.013*near;
            let front=shoot.z-sqrt(max(0.0,w*w-shoot.x*shoot.x));
            if front<stop && shoot.x<w {
                color=mix(bark,lime,near)*(0.47+0.56*sqrt(max(0.0,1.0-shoot.x/w)));
                let tip=fxGlow(near-1.47*spent,0.095)*0.67;
                color+=gold*tip;
                stop=front;
            }
            last=next;
        }
        if dot(last-ro,rd)<stop+0.031 {
            streaks+=lime*growth*fxStar(last-ro,rd,0.0036);
        }
    }
    // Small seeds keep drifting while a new comet forms at the opposite end.
    for(var i=0;i<76;i++){
        let f=f32(i);
        let phase=fract(age-0.57+0.061*sin(3.27*f));
        let seed=hash21(vec2f(f,7.41));
        let r=(0.081+0.216*seed)*sin(2.72*phase);
        let u=fxPolar(f*2.39996+phase*2.39);
        let crest=sin(phase*3.14159);
        let p=flight(1.0)*(1.0-phase)+vec3f(r*u.x,crest*(0.16+0.341*seed),r*u.y);
        let delta=p-ro;
        if dot(delta,rd)<stop {
            color+=mix(gold,lime,seed)*crest*fxGlow(fxRay(delta,rd),0.0028);
        }
    }
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.004);
    if ground>0.0 && ground<stop {
        let q=(ro+rd*ground).xz-flight(1.0).xz*0.49;
        let phase=sqrt(spent);
        color+=gold*fxGlow(length(q)-0.332*phase,0.0041)*sin(phase*3.14159);
    }
    let source=fxRay(center-ro,rd);
    color+=lime*(0.29+0.42*exp(-8.1*spent)*step(0.56,age))*fxGlow(source,0.064*scale);
    return color+streaks;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(collision(ro,normalize(rd+dx),t)+collision(ro,normalize(rd-dx),t));
}
