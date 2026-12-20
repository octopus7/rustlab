fn bite(p: vec2f) -> f32 {
    let q=vec2f(abs(p.x),p.y);
    let u=clamp((0.081-q.y)*5.76,0.0,1.0);
    let x=0.077+0.021*sin(3.14159*u)-0.055*u*u;
    let tooth=length(vec2f(q.x-x,max(0.0,abs(q.y+0.006)-0.087)))-(0.034*(1.0-u)+0.003);
    let lip=length(vec2f(q.x-0.077,q.y-0.078))-0.039;
    let gum=max(abs(length(p-vec2f(0,-0.055))-0.174)-0.008,q.x-0.102);
    let brow=max(gum,-q.y);
    let drop=max(length(vec2f(q.x,(q.y+0.114)*0.795))-0.023,q.x+(q.y+0.111)*0.44-0.016);
    return min(min(tooth,lip),min(brow,drop));
}

fn charm(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let green=vec3f(0.34,0.98,0.046);
    let mint=vec3f(0.099,0.94,0.61);
    let chartreuse=vec3f(0.916,1.0,0.18);
    let violet=vec3f(0.44,0.089,0.93);
    let pulse=0.5+0.5*sin(3.5*t+0.61);
    var c=fxFloor(ro,rd,green*0.094,0.39);
    let spin=fxRotate(0.37*sin(t*1.16));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let tilt=fxRotate(0.29+0.091*sin(1.89*t));
    let o=vec3f(a.x,tilt*vec2f(ro.y-0.336-0.012*sin(2.21*t),a.y));
    let d=vec3f(b.x,tilt*vec2f(rd.y,b.y));
    for(var i=0;i<3;i++){
        let f=f32(i);
        let h=fxPlane(o,d,vec3f(0,0,1),0.051*(f-1.0));
        if h<0.0 {continue;}
        let q=o.xy+d.xy*h;
        let r=length(q);
        if i==2 {
            let signD=bite(q*1.04);
            let k=0.5+0.5*sin(q.y*26.0+4.3*t);
            c+=mix(green,chartreuse,k)*((1.0-smoothstep(-0.001,0.001,signD))*0.73+fxGlow(signD,0.0031)*0.76);
            c+=green*fxGlow(signD,0.022)*0.29;
        } else if i==1 {
            let angle=atan2(q.y,q.x)+0.86*t;
            let v=fxFold(fxRotate(-0.69*t)*q,6.0);
            let hex=abs(v.x-0.169);
            let rad=abs(r-0.205);
            let orbit=length(v.xy-vec2f(0.196,0.0))-0.012;
            let u=fxFold(fxRotate(0.29*t)*q,24.0);
            let symbol=abs(u.x-0.224)+abs(u.y)*0.78-0.009;
            c+=green*(fxGlow(hex,0.0016)+fxGlow(rad,0.0016)*0.75);
            c+=mint*(fxGlow(orbit,0.00161)+fxGlow(symbol,0.0013)*0.96);
            c+=green*fxGlow(r-0.231,0.021)*0.22*pow(abs(sin(6.0*angle)),4.0);
        } else {
            let v=fxFold(fxRotate(t*0.47)*q,3.0);
            let wide=abs(v.x-0.161);
            let point=length(v.xy-vec2f(0.283,0.0));
            let crest=abs(point-0.027);
            let rim=fxGlow(r-0.272,0.0025)+fxGlow(r-0.281,0.0014);
            let mask=1.0-smoothstep(0.266,0.27,r);
            c+=violet*(fxGlow(wide,0.0028)*mask+fxGlow(crest,0.0022)+rim*(0.67+pulse*0.4));
            c+=chartreuse*fxGlow(point,0.0088);
            c+=green*0.051*mask;
        }
    }
    for(var j=0;j<3;j++){
        let theta=f32(j)*fxTau/3.0-t*0.47;
        let v=fxPolar(theta);
        let u0=vec3f(v*0.283,-0.051);
        let u1=vec3f(fxRotate(0.12)*v*0.248,0.0);
        let u2=vec3f(fxRotate(0.33)*v*0.223,0.051);
        let z=min(fxTrail(o,d,u0,u1).x,fxTrail(o,d,u1,u2).x);
        c+=violet*fxGlow(z,0.0021)*0.94;
        c+=mint*fxStar(u2-o,d,0.0038);
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.014);
    if plane>0.0 {
        let q=ro.xz+plane*rd.xz;
        let r=length(q);
        let a0=atan2(q.y,q.x);
        c+=green*(fxGlow(r-0.313,0.0027)+fxGlow(r-0.296,0.0049))*(0.35+0.22*cos(14.0*a0+4.6*t));
    }
    for(var j=0;j<48;j++){
        let f=f32(j);
        let seed=hash21(vec2f(16.7*f,1.3));
        let age=fract(t*0.45+f*0.614);
        let side=fxPolar(f*2.39997+t*0.42+age*0.45)*(0.284+0.096*seed);
        let q=vec3f(side.x,0.014+age*0.637,side.y);
        let delta=q-ro;
        let clearance=smoothstep(0.089,0.167,fxRay(delta,rd));
        let fade=sin(age*3.14159)*clearance;
        let n=normalize(vec3f(0.55*cos(f+1.3*t),0.51*sin(0.79*t+f),0.73));
        let axis=normalize(cross(n,vec3f(0,1,0)));
        let h=fxPlane(-delta,rd,n,0.0);
        let b0=h*rd-delta;
        let uv=fxRotate(f+t)*vec2f(dot(b0,axis),dot(b0,cross(n,axis)));
        let edge=fxFold(uv,6.0).x-0.016*seed;
        c+=mix(mint,green,seed)*fxGlow(edge,0.0015)*fade*0.71;
        if j%4==0 {c+=chartreuse*fxStar(delta,rd,0.0025)*fade;}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(charm(ro,normalize(rd+delta),time)+charm(ro,normalize(rd-delta),time));
}
