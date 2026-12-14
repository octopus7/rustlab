const gold=vec3f(0.99,0.59,0.11);
const azure=vec3f(0.10,0.58,0.91);
const dark=vec3f(0.038,0.073,0.23);
const cream=vec3f(0.99,0.91,0.62);

fn crook(p:vec3f,t:f32)->vec2f {
    let x=p.x+0.114;
    let r=length(vec2f(x,p.z));
    let rod=max(abs(p.y+0.074)-0.213,r-0.014);
    let foot=length(vec2f(r,p.y+0.283))-0.022;
    let grip=max(abs(p.y+0.057)-0.070,r-0.021);
    let coil=length(vec2f(r-0.024,abs(p.y+0.057)-0.069))-0.004;
    let head=length(vec2f(r,(p.y-0.126)*0.74))-0.036;
    let collar=length(vec2f(r-0.033,abs(p.y-0.124)-0.027))-0.005;
    let q=p.xy-vec2f(0,0.178);
    let a=atan2(q.y,q.x);
    let bend=3.14159-a;
    let radius=0.115-0.00155*bend*bend;
    let arc=length(vec2f(length(q)-radius,p.z))-0.014;
    let seam=length(vec3f(x,max(0.0,abs(p.y-0.156)-0.024),p.z))-0.014;
    let spiral=arc;
    let jewel=length(vec3f(p.x+0.051,p.y-0.167,p.z))-0.028;
    let staff=min(min(foot,head),min(collar,coil));
    var hit=vec2f(min(grip,rod),1);
    let metal=min(staff,min(seam,spiral));
    if metal<hit.x {hit=vec2f(metal,2);}
    if jewel<hit.x {hit=vec2f(jewel,3);}
    for(var j=0;j<3;j++){
        let f=f32(j);
        let u=0.017+0.041*f;
        let v=0.106+0.021*f;
        let pos=vec2f(u,v);
        let w=fxRotate(0.43*sin(t*4.3-f*0.47))*(p.xy-pos);
        let rad=length(vec2f(w.x,p.z));
        let thread=max(rad-0.002,max(w.y,-0.103-w.y));
        let bell=max(rad-0.018+0.39*(w.y+0.097),abs(w.y+0.089)-0.017);
        let chime=length(vec2f(rad,w.y+0.109))-0.007;
        let d=min(thread,min(bell,chime));
        if d<hit.x {hit=vec2f(d,2);}
    }
    return vec2f(hit.x*0.65,hit.y);
}

fn prayer(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.56*sin(t*1.36));
    let swing=fxRotate(0.24+0.51*cos(t*1.62));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(swing*vec2f(a.x,ro.y-0.339-0.014*sin(3.24*t)),a.y);
    let d=vec3f(swing*vec2f(b.x,rd.y),b.y);
    let zone=boxRange(o,d,vec3f(-0.164,-0.319,-0.055),vec3f(0.17,0.319,0.055));
    var col=fxFloor(ro,rd,azure*0.154,0.29);
    var depth=7.0;
    var k=zone.x;
    let wave=fract(t*0.61);
    for(var j=0;j<114 && k<zone.y;j++){
        let p=o+d*k;
        let h=crook(p,t);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*crook(p+e.xyy,t).x+e.yyx*crook(p+e.yyx,t).x
                           +e.yxy*crook(p+e.yxy,t).x+e.xxx*crook(p+e.xxx,t).x);
            let band=0.57+0.43*cos(p.y*243.0+3.0*atan2(p.z,p.x+0.114));
            col=fxBrass(n,d,dark)+azure*0.36*band;
            if h.y>1.5 {col=fxBrass(n,d,gold)+gold*0.16;}
            if h.y>2.5 {col=fxBrass(n,d,azure)+azure*0.54;}
            col+=cream*fxGlow(p.y+0.286-wave*0.602,0.029)*0.68;
            break;
        }
        k+=0.82*h.x;
    }
    for(var j=0;j<2;j++){
        var last=vec3f(-0.114,-0.281,0);
        for(var i=1;i<=51;i++){
            let u=f32(i)/51.0;
            let v=fxPolar(u*18.85+f32(j)*3.14159+t*2.84);
            let r=0.148*sin(3.14159*u);
            let p=vec3f(-0.114+v.x*r,-0.281+0.414*u,v.y*r);
            let line=fxTrail(o,d,last,p);
            let shine=exp(-10.0*abs(u-wave));
            if line.z<depth {col+=select(azure,gold,j==1)*fxGlow(line.x,0.0019)*(0.17+0.58*shine);}
            if dot(p-o,d)<depth && i%7==0 {col+=cream*fxStar(p-o,d,0.0028)*shine;}
            last=p;
        }
    }
    let gem=vec3f(-0.051,0.167,0);
    if dot(gem-o,d)<depth+0.031 {col+=azure*fxStar(gem-o,d,0.0072);}
    for(var j=0;j<27;j++){
        let f=f32(j);
        let u=fract(0.51*t+f*0.6177);
        let dir=fxPolar(2.31*f+0.92*u);
        let q=vec3f(dir.x,0,dir.y)*(0.066+0.179*u)+vec3f(0,0.149-0.33*u,0);
        if dot(q-o,d)<depth {col+=mix(gold,azure,u)*fxGlow(fxRay(q-o,d),0.0022)*sin(3.14159*u);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(prayer(ro,normalize(rd+v),time)+prayer(ro,normalize(rd-v),time));
}
