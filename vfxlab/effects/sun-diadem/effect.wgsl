const metal=vec3f(1.0,0.51,0.078);
const velvet=vec3f(0.42,0.021,0.23);
const gem=vec3f(0.034,0.78,0.61);
const ray=vec3f(1.0,0.89,0.43);

fn circlet(p:vec3f,open:f32)->vec3f {
    let radius=length(p.xz);
    let f=fxFold(p.xz,8.0);
    let h=length(vec2f(radius-0.218,abs(p.y+0.079)-0.037))-0.011;
    let ring=max(abs(p.y+0.079)-0.037,abs(radius-0.218)-0.009);
    var hit=vec3f(h,1,0);
    if ring<hit.x {hit=vec3f(ring,2,0);}
    let pin=length(vec3f(f.x-0.228,p.y+0.078,f.y))-0.028;
    let band=length(vec2f(length(vec2f(f.y,p.y+0.078))-0.029,f.x-0.231))-0.004;
    if pin<hit.x {hit=vec3f(pin,3,f.z);}
    if band<hit.x {hit=vec3f(band,1,f.z);}
    let angle=-0.42+0.83*open;
    let fold=fxRotate(angle)*vec2f(f.x-0.217,p.y+0.04);
    let x=abs(f.y);
    let y=fold.y;
    let tip=max(abs(fold.x)-0.009,abs(0.87*x+0.41*abs(y-0.094)-0.042)-0.008);
    let arch=max(abs(fold.x)-0.011,abs(length(vec2f(x-0.076,y-0.078))-0.068)-0.008);
    let base=max(abs(fold.x)-0.006,max(abs(y-0.046)-0.047,0.016*pow(max(y*12.0,0.0),2.0)+x-0.073));
    let crest=max(max(-y,y-0.201),min(tip,arch));
    if crest<hit.x {hit=vec3f(crest,1,f.z);}
    if base<hit.x {hit=vec3f(base,2,f.z);}
    let opal=length(vec3f(fold.x,y-0.196,f.y))-0.022;
    if opal<hit.x {hit=vec3f(opal,4,f.z);}
    return vec3f(hit.x*0.68,hit.yz);
}

fn crown(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(-0.69*t);
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.298-0.037*cos(2.31*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let open=0.5-0.5*cos(1.86*t);
    let zone=boxRange(o,d,vec3f(-0.339,-0.137,-0.339),vec3f(0.339,0.189,0.339));
    var k=zone.x;
    var depth=7.0;
    var col=fxFloor(ro,rd,metal*0.11,0.33);
    for(var j=0;j<112 && k<zone.y;j++){
        let p=o+d*k;
        let h=circlet(p,open);
        if h.x<0.00038 {
            depth=k;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*circlet(p+e.xyy,open).x+e.yyx*circlet(p+e.yyx,open).x
                          +e.yxy*circlet(p+e.yxy,open).x+e.xxx*circlet(p+e.xxx,open).x);
            let theta=atan2(p.z,p.x);
            let fire=pow(0.5+0.5*cos(theta-2.14*t),5.0);
            col=fxBrass(n,d,metal)+metal*0.14;
            if h.y>1.5 {
                let stripe=abs(p.y+0.079+0.021*sin(theta*16.0));
                col=fxBrass(n,d,velvet)+velvet*0.16;
                if stripe<0.003 {col=metal;}
            }
            if h.y>2.5 {col=fxBrass(n,d,gem)+gem*(0.41+1.07*fire);}
            if h.y>3.5 {col=fxBrass(n,d,ray)+ray*0.26;}
            col+=metal*fire*0.41;
            break;
        }
        k+=0.8*h.x;
    }
    let angle=-0.42+0.83*open;
    let rim=vec2f(0.217,-0.04)+fxRotate(-angle)*vec2f(0,0.196);
    for(var j=0;j<8;j++){
        let f=f32(j);
        let v=fxPolar(f*0.785398);
        let p=vec3f(v.x*rim.x,rim.y,v.y*rim.x);
        let h=0.081+0.087*open;
        let tip=p+vec3f(0.039*v.x,h,0.039*v.y);
        let line=fxTrail(o,d,p,tip);
        if line.z<depth+0.024 {
            col+=ray*fxGlow(line.x,0.0037)*(1.0-line.y)*open;
            col+=metal*fxStar(p-o,d,0.0041+0.0017*open);
        }
        for(var i=0;i<6;i++){
            let h=f32(i);
            let u=fract(f*0.37+h*0.618+t*0.47);
            let v=fxPolar(f*0.785398+0.69*u);
            let p=vec3f(v.x*0.249,0.293-0.496*u,v.y*0.249);
            if dot(p-o,d)<depth {
                col+=mix(metal,gem,u)*fxGlow(fxRay(p-o,d),0.0028)*sin(3.14159*u);
            }
        }
    }
    let shaft=boxRange(o,d,vec3f(-0.18,-0.259,-0.18),vec3f(0.18,0.365,0.18));
    let lengthStep=(min(depth,shaft.y)-shaft.x)/21.0;
    for(var j=0;j<21 && lengthStep>0.0;j++){
        let p=o+d*(shaft.x+lengthStep*(f32(j)+0.5));
        let r=length(p.xz);
        let veil=exp(-178.0*r*r)*smoothstep(-0.259,-0.145,p.y)*(1.0-smoothstep(0.218,0.365,p.y));
        let streak=0.47+noise3(vec3f(p.xz*27.0,0.61*t));
        col+=ray*lengthStep*veil*streak*(0.31+0.87*open);
    }
    let floor=fxPlane(ro,rd,vec3f(0,1,0),0.016);
    if floor>0.0 && floor<depth {
        let q=(ro+rd*floor).xz;
        let f=fxFold(fxRotate(0.47*t)*q,16.0);
        let mark=abs(abs(f.x-0.158)*0.37+abs(f.y)-0.019);
        col+=metal*fxGlow(mark,0.0018)*0.59;
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(crown(ro,normalize(rd+v),time)+crown(ro,normalize(rd-v),time));
}
