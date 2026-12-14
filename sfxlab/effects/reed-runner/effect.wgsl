fn land(side:f32)->vec3f {
    return vec3f(side*0.184,0.067,0.066-side*0.061);
}
fn bank(p:vec3f,t:f32,age:f32,side:f32)->vec3f {
    let pm=select(-1.0,1.0,p.x>0.0);
    let q=p-land(pm);
    let r=length(q.xz);
    let angle=atan2(q.z,q.x);
    let notch=fxRotate(-0.984*pm)*q.xz;
    let wave=0.006*sin(5.2*t+2.3*angle)*r*6.4;
    let bend=select(0.0,-0.017*cos(age*16.4)*exp(-7.8*age),pm==side);
    let plate=max(abs(q.y-wave-bend-0.57*r*r)-0.006,r-0.151-0.006*cos(7.0*angle));
    var m=vec3f(max(plate,0.21*notch.x-abs(notch.y)),1,angle);
    let stem=length(vec2f(q.x,q.z))-0.011;
    let stalk=max(max(stem,-p.y),q.y);
    if stalk<m.x {m=vec3f(stalk,2,0);}
    for(var j=0;j<5;j++){
        let f=f32(j)-2.0;
        let root=vec3f(0.121*f,0,-0.157+0.073*cos(2.81*f));
        let head=root+vec3f(0.025*f+0.039*sin(2.71*t+f),0.424+0.119*sin(f*2.97+1.38),0.039*cos(t+f));
        let dx=normalize(head-root);
        let tube=fxRod(p,root,head)-0.007;
        let cat=fxRod(p,head-dx*0.037,head+dx*0.055)-0.024;
        if tube<m.x {m=vec3f(tube,2,0);}
        if cat<m.x {m=vec3f(cat,3,dot(p-head,dx));}
        let blade=p-root;
        let u=clamp(blade.y/0.31,0.0,1.0);
        let drift=vec2f(0.046*sin(f*1.66+t),0.119)*u*u;
        let width=0.027*sin(3.14159*u);
        let grass=max(max(abs(blade.z-drift.y)-0.004,abs(blade.x-drift.x)-width),max(-blade.y,blade.y-0.31));
        if grass<m.x {m=vec3f(grass,2,0);}
    }
    return m;
}
fn frog(p:vec3f,lift:f32)->vec3f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let head=length(vec3f(p.x*0.89,(p.y-0.028)*1.51,p.z-0.031))-0.082;
    let belly=length(vec3f(p.x,p.y*1.28,(p.z+0.033)*0.887))-0.078;
    var m=vec3f(0.66*min(head,belly),4,p.y);
    let eye=q-vec3f(0.048,0.077,0.054);
    let socket=length(eye)-0.031;
    if socket<m.x {m=vec3f(socket,4,p.y);}
    let lens=eye-vec3f(0.002,0.003,0.013);
    let iris=length(lens)-0.024;
    if iris<m.x {m=vec3f(iris,5,length(lens.xy*vec2f(0.77,1.69)));}
    let elbow=vec3f(0.079,-0.041,0.026);
    let toe=vec3f(0.086,-0.054+0.052*lift,0.087+0.071*lift);
    let front=min(fxRod(q,vec3f(0.053,0.021,0.021),elbow)-0.015,fxRod(q,elbow,toe)-0.012);
    let knee=vec3f(0.092,-0.029,-0.029-0.068*lift);
    let foot=vec3f(0.093,-0.049-0.031*lift,-0.101-0.082*lift);
    let leg=min(fxRod(q,vec3f(0.041,-0.017,-0.061),knee)-0.029,fxRod(q,knee,foot)-0.017);
    if min(leg,front)<m.x {m=vec3f(min(leg,front),4,0.019);}
    var pads=min(length(q-toe),length(q-foot))-0.015;
    for(var i=0;i<3;i++){
        let tip=toe+vec3f((f32(i)-1.0)*0.016,0.001,0.024);
        pads=min(pads,min(length(q-tip)-0.007,fxRod(q,toe,tip)-0.0049));
    }
    if pads<m.x {m=vec3f(pads,6,0);}
    return m;
}
fn leap(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let stage=t*0.79;
    let age=fract(stage);
    let side=1.0-2.0*(floor(stage)-2.0*floor(0.5*stage));
    let phase=smoothstep(0.11,1.0,age);
    let lift=4.0*phase*(1.0-phase);
    let center=mix(land(side),land(-side),phase)+vec3f(0,0.069+0.373*lift-0.016*cos(age*16.4)*exp(-8.0*age),0.091*lift);
    let facing=smoothstep(0.0,0.207,age)*(1.0-smoothstep(0.781,1.0,age));
    let turn=fxRotate(-side*(0.62+0.23*lift)*facing);
    let gold=vec3f(1.0,0.62,0.154);
    let jade=vec3f(0.118,0.819,0.439);
    let blue=vec3f(0.132,0.561,1.0);
    var color=fxFloor(ro,rd,blue*0.21,0.385);
    let span=boxRange(ro,rd,vec3f(-0.447,0,-0.323),vec3f(0.447,0.666,0.415));
    var z=span.x;
    var stop=4.0;
    for(var k=0;k<133 && z<span.y;k++){
        let p=ro+rd*z;
        let q=vec3f(turn*(p.xz-center.xz),p.y-center.y).xzy;
        let soil=bank(p,t,age,side);
        let spirit=frog(q,lift);
        let m=select(soil,spirit,spirit.x<soil.x);
        if m.x<0.00053 {
            let e=vec2f(0.00074,-0.00074);
            var n=vec3f(0,1,0);
            if m.y<4.0 {
                n=normalize(e.xyy*bank(p+e.xyy,t,age,side).x+e.yyx*bank(p+e.yyx,t,age,side).x+
                           e.yxy*bank(p+e.yxy,t,age,side).x+e.xxx*bank(p+e.xxx,t,age,side).x);
            } else {
                let local=normalize(e.xyy*frog(q+e.xyy,lift).x+e.yyx*frog(q+e.yyx,lift).x+
                                    e.yxy*frog(q+e.yxy,lift).x+e.xxx*frog(q+e.xxx,lift).x);
                n=vec3f(transpose(turn)*local.xz,local.y).xzy;
            }
            let light=0.35+0.71*max(0.0,dot(n,normalize(vec3f(-0.47,0.84,0.63))));
            let rim=pow(clamp(dot(n,rd)+1.0,0.0,1.0),2.26);
            color=vec3f(0.126,0.55,0.235)*(0.59+0.51*noise3(81.0*p))*light;
            if m.y==1.0 {color+=jade*0.18*pow(abs(cos(7.0*m.z)),12.0);}
            if m.y==3.0 {color=vec3f(0.55,0.29,0.107)*light+gold*0.51*fxGlow(m.z-0.049,0.006);}
            if m.y==4.0 {
                color=mix(vec3f(0.82,0.94,0.42),jade,smoothstep(-0.035,0.01,m.z))*light;
                if q.z>0.086 && abs(q.y-0.003-3.34*q.x*q.x)<0.0028 {color*=0.23;}
                color+=0.20*fxBrass(n,rd,jade);
                if q.z< -0.031 {color+=gold*0.19*smoothstep(0.69,0.87,noise3(q*64.0));}
            }
            if m.y==5.0 {
                color=select(gold*1.2,vec3f(0.016,0.021,0.043),m.z<0.012);
                color+=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.37,0.83,0.42)))),18.0);
            }
            if m.y==6.0 {color=gold*light;}
            color+=blue*0.31*rim;
            stop=z;
            break;
        }
        z+=0.60*m.x;
    }
    let floorZ=fxPlane(ro,rd,vec3f(0,1,0),0.002);
    if floorZ>0.0 && floorZ<stop {
        let r=length((ro+rd*floorZ).xz-land(side).xz);
        color+=blue*(fxGlow(r-0.249*age,0.0036)+0.37*fxGlow(r-0.186*age,0.0043))*(1.0-age);
    }
    for(var j=0;j<57;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,0.741));
        let arc=4.0*age*(1.0-age);
        let dx=fxPolar(2.39*f)*(0.052+0.143*seed)*sqrt(age);
        let delta=land(side)+vec3f(dx,arc*(0.26*seed+0.052)).xzy-ro;
        if dot(delta,rd)<stop {color+=mix(blue,jade,seed)*arc*fxGlow(fxRay(delta,rd),0.0039);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.229*(dpdx(rd)+dpdy(rd));
    return 0.5*(leap(ro,normalize(rd-dx),t)+leap(ro,normalize(rd+dx),t));
}
