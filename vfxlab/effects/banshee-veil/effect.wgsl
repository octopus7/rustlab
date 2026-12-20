fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn spirit(p: vec3f,time: f32)->vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let head=length(p*vec3f(1.08,0.83,1.05))-0.092;
    let socket=length((q-vec3f(0.036,0.019,0.071))*vec3f(1,1.45,1))-0.024;
    let gape=0.79+0.24*sin(time*4.11);
    let mouth=length((q-vec3f(0,-0.046,0.063))*vec3f(1.31,gape,1))-0.035;
    let hole=min(socket,mouth);
    var h=vec2f(max(head,-hole)*0.62,select(1.0,5.0,head < -hole));
    h=unite(h,vec2f(max(socket+0.008,p.z-0.062)*0.66,2));
    let hood=abs(length((p-vec3f(0,-0.036,-0.012))*vec3f(0.87,0.648,1.19))-0.116)-0.011;
    h=unite(h,vec2f(max(hood,p.z-0.043-p.y*0.29)*0.73,3));
    let collar=length(vec2f(length(p.xz)-0.112,p.y+0.117))-0.012;
    return unite(h,vec2f(collar,4));
}

fn shriek(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let twist=fxRotate(0.54*sin(time*1.37));
    let p0=twist*ro.xz;
    let d0=twist*rd.xz;
    let o=vec3f(p0.x,ro.y,p0.y)-vec3f(0,0.491+0.043*sin(2.23*time),0);
    let d=vec3f(d0.x,rd.y,d0.y);
    let blue=vec3f(0.097,0.714,1.232);
    let mist=vec3f(0.546,0.324,1.126);
    let milk=vec3f(0.75,0.91,1.06);
    let span=fxBall(o,d,0.244);
    var t=span.x;
    var depth=9.0;
    var color=fxFloor(ro,rd,blue*0.091,0.231);
    for(var i=0;i<119 && t<span.y;i++){
        let p=o+d*t;
        let h=spirit(p,time);
        if h.x<0.00038 {
            depth=t;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*spirit(p+e.xyy,time).x+e.yyx*spirit(p+e.yyx,time).x
                +e.yxy*spirit(p+e.yxy,time).x+e.xxx*spirit(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.51,0.77,0.58))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.3);
            color=milk*(0.24+key*0.73)+rim*blue*0.41;
            if h.y==5 {color=vec3f(0.024,0.017,0.041)+blue*0.162*rim;}
            if h.y==2 {color=blue*1.46;}
            if h.y==3 {color=mix(blue,mist,0.69)*(0.081+key*0.16+rim*0.79);}
            if h.y==4 {color=fxBrass(n,d,vec3f(0.49,0.71,0.96));}
            break;
        }
        t+=h.x*0.92;
    }
    // A procession of twisting, individually tapered strips forms the shroud.
    for(var k=0;k<22;k++){
        let id=f32(k);
        let phase=id*fxTau/22.0;
        let hem=0.309+0.062*cos(phase*4.0+time);
        var prev=vec3f(0);
        var aura=0.0;
        for(var j=0;j<=24;j++){
            let u=f32(j)/24.0;
            let r=0.112+0.061*sin(u*2.97)+0.032*u*cos(phase*3.0+4.4*time);
            let angle=phase+u*2.79+time*0.81;
            let point=fxPolar(angle)*r;
            let v=vec3f(point.x+0.087*u*cos(2.27*time+u*4.37),-0.107-u*hem,point.y);
            if j>0 {
                let ray=fxTrail(o,d,prev,v);
                if ray.z<depth {
                    let width=0.002+0.018*(1.0-u);
                    aura=max(aura,fxGlow(ray.x,width)*(1.0-u*u));
                }
            }
            prev=v;
        }
        color+=mix(blue,mist,0.5+0.49*sin(id))*aura*(0.203+0.137*sin(phase*3.0+time));
    }
    for(var j=0;j<3;j++){
        let age=fract(time*0.78+f32(j)/3.0);
        let ray=fxPlane(o,d,vec3f(0,0,1),0.072+age*0.281);
        if ray>0 && ray<depth {
            let p=o+ray*d;
            let delta=length(p.xy+vec2f(0,0.046))-0.019-0.171*age;
            color+=blue*fxGlow(delta,0.0037)*(1.0-age)*0.71;
        }
    }
    for(var j=0;j<41;j++){
        let id=f32(j);
        let age=fract(0.81*time+id*0.471);
        let pos=fxPolar(2.17*id+age*3.79)*(0.135+0.148*age);
        let v=vec3f(pos.x,-0.087-0.346*age,pos.y)-o;
        if dot(v,d)<depth {
            color+=mix(mist,milk,age)*fxStar(v,d,0.0022)*sin(3.14159*age)*0.51;
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(shriek(ro,normalize(rd+e),time)+shriek(ro,normalize(rd-e),time));
}
