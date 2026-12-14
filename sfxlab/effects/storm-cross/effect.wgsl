const pink=vec3f(1.0,0.093,0.38);
const cyan=vec3f(0.076,0.66,1.0);
const white=vec3f(1.0,0.91,1.0);

fn vane(p:vec3f,t:f32)->vec2f {
    let q=fxFold(p.xy,4.0);
    let h=q.x-0.289-0.015*sin(t*5.31);
    let z=p.z-select(-0.061,0.061,abs(p.x)>abs(p.y));
    let frame=abs(abs(q.y)+0.76*h-0.046);
    let wing=max(abs(h)-0.053,max(frame-0.009,abs(z)-0.026));
    let tip=max(abs(h-0.055)-0.026,max(abs(q.y)-0.011,abs(z)-0.035));
    let stone=0.61*abs(h+0.019)+abs(q.y)+0.79*abs(z)-0.038;
    return vec2f(min(min(wing,tip),stone),select(0.0,1.0,stone<min(wing,tip)));
}

fn clash(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.38*sin(t*1.72));
    let lean=fxRotate(0.67+0.82*sin(t*1.58));
    let x=turn*ro.xz;
    let y=turn*rd.xz;
    let o=vec3f(lean*vec2f(x.x,ro.y-0.329),x.y);
    let d=vec3f(lean*vec2f(y.x,rd.y),y.y);
    var col=fxFloor(ro,rd,vec3f(0.162,0.041,0.15),0.31);
    let bounds=boxRange(o,d,vec3f(-0.401,-0.401,-0.117),vec3f(0.401,0.401,0.117));
    var depth=10.0;
    var z=bounds.x;
    for(var i=0;i<72 && z<bounds.y;i++){
        let p=o+d*z;
        let hit=vane(p,t);
        if hit.x<0.00042 {
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*vane(p+e.xyy,t).x+e.yyx*vane(p+e.yyx,t).x
                           +e.yxy*vane(p+e.yxy,t).x+e.xxx*vane(p+e.xxx,t).x);
            let tint=select(cyan,pink,abs(p.x)>abs(p.y));
            col=fxBrass(n,d,vec3f(0.61,0.55,0.73))+tint*0.18;
            if hit.y==1.0 {col=fxBrass(n,d,tint)+tint*0.68;}
            depth=z;
            break;
        }
        z+=hit.x*0.65;
    }
    let pulse=0.5+0.5*cos(t*5.31);
    for(var i=0;i<4;i++){
        let k=f32(i);
        let axis=fxPolar(k*fxTau/4.0);
        let normal=vec2f(-axis.y,axis.x);
        let direction=select(-1.0,1.0,i%2==0);
        let dye=select(cyan,pink,i%2==0);
        let reach=0.24+0.015*sin(t*5.31);
        let charge=0.52+0.48*cos(t*5.31+1.571*k);
        var wire=1.0;
        var fan=1.0;
        for(var j=0;j<3;j++){
            let side=f32(j)-1.0;
            var prior=vec3f(0);
            for(var m=1;m<=31;m++){
                let h=f32(m)/31.0;
                let shake=vec3f(f32(m),k+side*t*0.83,t*8.51);
                let jitter=noise3(shake)-0.5;
                let spread=sin(3.14159*h);
                let r=h*reach;
                let bend=spread*(0.042*jitter+side*(0.024+0.041*charge)+0.013*cos(h*17.1+t*4.16));
                let p=vec3f(axis*r+normal*bend,0.061*direction*h+0.073*spread*direction*(0.37+noise3(shake.zxy)));
                let s=fxTrail(o,d,prior,p);
                if s.z<depth {
                    if j==1 {wire=min(wire,s.x);} else {fan=min(fan,s.x);}
                }
                prior=p;
            }
        }
        col+=dye*(0.31+0.56*charge)*(fxGlow(wire,0.0091)+0.63*fxGlow(fan,0.0031));
        col+=white*(0.47+0.37*charge)*fxGlow(wire,0.0023);
        col+=dye*fxStar(vec3f(axis*reach,0.061*direction)-o,d,0.0068);
    }
    col+=white*fxStar(-o,d,0.009+0.009*pulse);
    for(var j=0;j<113;j++) {
        let k=f32(j);
        let h=fract(t*1.81+hash21(vec2f(k,0.77)));
        let theta=k*2.4+0.87*t;
        let v=normalize(vec3f(fxPolar(theta),1.13*sin(k*4.7)));
        let p=v*h*(0.184+0.224*hash21(vec2f(k,4.71)));
        let s=fxTrail(o,d,p,p-v*0.068*h);
        if s.z<depth {
            col+=mix(cyan,pink,0.5+0.5*cos(k))*fxGlow(s.x,0.0019)*sin(h*3.14159)*(1.0-s.y);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(clash(ro,normalize(rd+r),time)+clash(ro,normalize(rd-r),time));
}
