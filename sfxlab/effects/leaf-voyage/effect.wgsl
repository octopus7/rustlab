fn hull(p:vec3f,t:f32)->vec3f {
    let u=clamp(p.x/0.341,-1.0,1.0);
    let w=(1.0-u*u)*0.145;
    let ridge=0.036+0.134*u*u;
    let y=ridge+0.508*abs(p.z);
    let bow=max(max(abs(p.x)-0.341,abs(p.z)-w),abs(p.y-y)-0.0076);
    var m=vec3f(bow,1,p.z);
    let central=length(vec2f(p.z,p.y-ridge))-0.012;
    let stem=max(central,abs(p.x)-0.349);
    if stem<m.x {m=vec3f(stem,2,0);}
    let mast=fxRod(p,vec3f(0.049,0.043,0),vec3f(0.021,0.532,0))-0.009;
    if mast<m.x {m=vec3f(mast,2,0);}
    let tip=length(p-vec3f(0.021,0.53,0))-0.017;
    if tip<m.x {m=vec3f(tip,3,0);}
    let h=clamp((p.y-0.144)/0.359,0.0,1.0);
    let x=p.x-(0.044-0.021*h);
    let side=sign(x);
    let full=0.237-0.081*side;
    let chord=full*pow(max(0.0001,1.0-h),0.813);
    let across=clamp(abs(x)/max(chord,0.001),0.0,1.0);
    let gust=0.71+0.28*cos(3.21*t+h*3.17);
    let inflate=0.103*gust*(1.0-h*h)*sin(across*2.6);
    let base=0.152+0.033*side+0.049*across*across;
    let sail=max(max(abs(x)-chord,max(base-p.y,p.y-0.503)),abs(p.z-inflate)-0.0049);
    if sail<m.x {m=vec3f(sail,4,across);}
    let pilot=p-vec3f(0.232,0.183+0.017*sin(6.7*t),0.036);
    let lamp=length(pilot)-0.034;
    if lamp<m.x {m=vec3f(lamp,5,0);}
    let wing=vec3f(abs(pilot.x)-0.037,pilot.y-0.029-0.015*sin(14.21*t),pilot.z+0.013);
    let flit=0.37*(length(wing*vec3f(0.83,1,2.9))-0.031);
    if flit<m.x {m=vec3f(flit,6,0);}
    return m;
}
fn voyage(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.714,0.212);
    let pale=vec3f(0.57,0.976,1.0);
    let water=vec3f(0.038,0.479,0.761);
    let mint=vec3f(0.12,0.743,0.409);
    let center=vec3f(0.017*sin(1.62*t),0.062+0.011*sin(3.82*t),0.024*cos(t*1.61));
    let pitch=fxRotate(0.089*sin(3.14*t));
    let yaw=fxRotate(0.28*cos(1.66*t));
    let roll=fxRotate(0.138*cos(2.71*t));
    let nose=vec3f(yaw*(ro.xz-center.xz),ro.y-center.y).xzy;
    let heading=vec3f(yaw*rd.xz,rd.y).xzy;
    let v=vec3f(pitch*heading.xy,heading.z);
    let o=vec3f(pitch*nose.xy,nose.z);
    let origin=vec3f(o.x,roll*o.yz);
    let ray=vec3f(v.x,roll*v.yz);
    let window=boxRange(origin,ray,vec3f(-0.369,0,-0.177),vec3f(0.369,0.582,0.177));
    var color=fxFloor(ro,rd,water*0.19,0.34);
    var z=window.x;
    var stop=5.0;
    for(var k=0;k<148 && z<window.y;k++){
        let q=origin+z*ray;
        let m=hull(q,t);
        if m.x<0.00051 {
            let e=vec2f(0.00074,-0.00074);
            let n=normalize(e.xyy*hull(q+e.xyy,t).x+e.yyx*hull(q+e.yyx,t).x+
                         e.yxy*hull(q+e.yxy,t).x+e.xxx*hull(q+e.xxx,t).x);
            let light=0.42+0.59*abs(dot(n,normalize(vec3f(-0.59,0.83,0.62))));
            let edge=pow(clamp(1.0+dot(n,ray),0.0,1.0),2.4);
            let grain=fbm3(q*vec3f(124,66,53));
            color=mix(vec3f(0.036,0.213,0.119),mint,grain)*light;
            if m.y==1.0 {
                let ribs=pow(abs(cos(49.0*q.x-37.0*abs(m.z))),15.0);
                color+=gold*(0.34*ribs+0.58*fxGlow(m.z,0.003));
            }
            if m.y==2.0 {color=vec3f(0.59,0.336,0.132)*light;}
            if m.y==3.0 {color=fxBrass(n,ray,gold)+gold*0.58;}
            if m.y==4.0 {
                let bright=select(vec3f(0.53,0.89,0.193),mint,q.x>0.04);
                let ribs=pow(abs(cos(57.0*(q.y-0.31*abs(q.x)))),18.0);
                color=bright*(0.42+0.56*light)*(0.74+0.45*grain)+gold*0.23*ribs;
                color+=gold*(0.51*fxGlow(m.z-0.93,0.016)+0.43*fxGlow(m.z-0.22,0.019));
            }
            if m.y==5.0 {color=gold*(1.13+0.24*light);
                let face=q-vec3f(0.232,0.183+0.017*sin(6.7*t),0.036);
                if length(vec2f(abs(face.x)-0.013,face.y-0.005))<0.0058 {color=vec3f(0.103,0.053,0.031);}
            }
            if m.y==6.0 {color=pale*light;}
            color+=pale*0.23*edge;
            stop=z;
            break;
        }
        z+=m.x*0.52;
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.102);
    if plane>0.0 && plane<stop {
        let waterPt=ro+rd*plane;
        let r=length(waterPt.xz);
        let foam=fbm3(vec3f(waterPt.xz*31.4,t*1.31));
        let wave=abs(fract(r*13.7-0.75*t+0.16*foam)-0.5);
        let alpha=1.0-smoothstep(0.274,0.424,r);
        color+=alpha*(water*foam*0.49+pale*fxGlow(wave,0.046)*(0.28+0.54*foam));
        color+=gold*(0.139+0.26*foam)*exp(-135.0*dot(waterPt.xz-vec2f(0.229,0.056),waterPt.xz-vec2f(0.229,0.056)));
    }
    let lamp=vec3f(0.232,0.183+0.017*sin(6.7*t),0.036)-origin;
    if dot(lamp,ray)<stop+0.052 {color+=gold*0.39*fxGlow(fxRay(lamp,ray)-0.036,0.011);}
    for(var j=0;j<76;j++){
        let f=f32(j);
        let age=fract(t*0.61+0.618034*f);
        let seed=hash21(vec2f(f,127.3));
        let signZ=select(-1.0,1.0,j%2==0);
        let q=vec3f(0.253-0.601*age,0.058+sin(3.14*age)*(0.011+0.114*seed),signZ*(0.053+0.116*age+0.089*seed));
        let d=q-origin;
        if dot(d,ray)<stop {color+=pale*fxGlow(fxRay(d,ray),0.0036)*sin(3.14159*age);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.236*(dpdx(rd)-dpdy(rd));
    return 0.5*(voyage(ro,normalize(rd+dx),t)+voyage(ro,normalize(rd-dx),t));
}
