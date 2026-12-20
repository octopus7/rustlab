const gold=vec3f(1.0,0.57,0.127);
const blue=vec3f(0.21,0.49,1.0);
const red=vec3f(0.71,0.063,0.111);

fn drum(p:vec3f,t:f32)->vec2f {
    let r=length(p.xy);
    let z=abs(p.z);
    let rim=length(vec2f(r-0.199,z-0.098))-0.012;
    let q=fxFold(p.xy,17.0);
    let stud=length(vec3f(q.x-0.184,q.y,z-0.107))-0.009;
    let frame=max(max(r-0.215+1.13*p.z*p.z,z-0.096),0.163-r);
    let beat=cos(t*8.41-26.1*r);
    let skin=max(abs(z-0.102-0.017*beat*max(0.0,1.0-r*5.3))-0.004,r-0.197);
    let cord=length(vec2f(abs(q.y)-0.014-0.16*p.z,r-0.218+1.13*p.z*p.z))-0.0047;
    var hit=vec2f(min(rim,min(stud,max(cord,z-0.099))),1);
    if frame<hit.x {hit=vec2f(frame,2);}
    if skin<hit.x {hit=vec2f(skin,3);}
    return hit;
}

fn thunder(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.55+0.284*sin(2.71*t));
    let tilt=fxRotate(0.391+0.113*cos(t*3.27));
    let x=turn*ro.xz;
    let y=turn*rd.xz;
    let o=vec3f(x.x,tilt*vec2f(ro.y-0.321-0.023*sin(t*4.21),x.y));
    let d=vec3f(y.x,tilt*vec2f(rd.y,y.y));
    let span=boxRange(o,d,vec3f(-0.237,-0.237,-0.131),vec3f(0.237,0.237,0.131));
    var z=span.x;
    var depth=10.0;
    var col=fxFloor(ro,rd,vec3f(0.141,0.066,0.123),0.32);
    for(var j=0;j<91 && z<span.y;j++){
        let p=o+d*z;
        let hit=drum(p,t);
        if hit.x<0.00038 {
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*drum(p+e.xyy,t).x+e.yyx*drum(p+e.yyx,t).x
                           +e.yxy*drum(p+e.yxy,t).x+e.xxx*drum(p+e.xxx,t).x);
            col=fxBrass(n,d,gold)+gold*0.16;
            if hit.y==2.0 {col=fxBrass(n,d,red)+red*0.41;}
            if hit.y==3.0 {
                let q=fxFold(p.xy,9.0);
                let mark=abs(q.y)+0.31*abs(q.x-0.092)-0.019;
                let ring=abs(length(p.xy)-0.165);
                let tint=mix(vec3f(0.684,0.44,0.266),red,1.0-smoothstep(-0.002,0.002,mark));
                col=tint*(0.64+0.17*n.y+0.26*noise3(p*172.0));
                col+=gold*(fxGlow(mark,0.0021)+fxGlow(ring,0.0023));
            }
            depth=z;
            break;
        }
        z+=hit.x*0.72;
    }
    for(var j=0;j<4;j++){
        let k=f32(j);
        let side=select(-1.0,1.0,j%2==0);
        let h=fract(0.67*t+floor(k*0.5)*0.5);
        let pz=side*(0.125+0.131*h);
        var prior=vec3f(0);
        var dist=1.0;
        for(var m=0;m<=82;m++){
            let u=f32(m)/82.0;
            let q=fxPolar(u*fxTau);
            let jitter=noise3(vec3f(q*24.0,t*7.51))-0.5;
            let r=0.042+0.24*h+0.042*jitter;
            let p=vec3f(q*r,pz+0.027*jitter);
            if m>0 {
                let s=fxTrail(o,d,prior,p);
                if s.z<depth {dist=min(dist,s.x);}
            }
            prior=p;
        }
        col+=sin(h*3.14159)*(blue*fxGlow(dist,0.0061)*0.79+vec3f(0.52,0.73,1)*fxGlow(dist,0.0021)*0.71);
    }
    for(var i=0;i<2;i++) {
        let k=2.0*f32(i)-1.0;
        let q=vec3f(0,0,k*0.126);
        if dot(q-o,d)<depth+0.019 {col+=gold*fxStar(q-o,d,0.013+0.005*cos(t*8.41));}
    }
    for(var j=0;j<52;j++){
        let k=f32(j);
        let h=fract(1.34*t+hash21(vec2f(k,0.71)));
        let q=fxPolar(k*2.41+0.39*h)*(0.207+0.103*h);
        let p=vec3f(q,0.131*cos(k));
        if dot(p-o,d)<depth {col+=gold*fxStar(p-o,d,0.0022)*sin(h*3.14159);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(thunder(ro,normalize(rd+r),time)+thunder(ro,normalize(rd-r),time));
}
