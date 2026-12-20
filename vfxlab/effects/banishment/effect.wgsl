const holy=vec3f(0.96,0.84,0.51);
const aura=vec3f(0.20,0.71,1.0);
const bruise=vec3f(0.49,0.019,0.59);

fn banish(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=fract(t/4.82);
    let gather=smoothstep(0.17,0.53,phase);
    let shatter=smoothstep(0.514,0.912,phase);
    let lapse=1.0-smoothstep(0.76,0.976,phase);
    let rune=smoothstep(0.03,0.24,phase)*lapse;
    let flare=exp(-pow(abs(phase-0.544)*18.0,2.0));
    let center=fxCenter+vec3f(0,0.029*sin(t*2.72),0);
    let o=ro-center;
    var col=fxFloor(ro,rd,mix(bruise,aura,gather*lapse)*(0.18+0.4*flare),0.323);
    let bounds=fxBall(o,rd,0.329);
    let radius=0.149*(1.0-0.53*gather)*(1.0-shatter)+0.148*smoothstep(0.821,1.0,phase);
    var absorption=1.0;
    var light=vec3f(0);
    let lengthStep=(bounds.y-bounds.x)/54.0;
    var first=8.0;
    for(var j=0;j<54 && bounds.x<bounds.y;j++){
        let k=bounds.x+(f32(j)+0.5)*lengthStep;
        let p=o+rd*k;
        let twist=fxRotate(4.61*p.y+1.97*t);
        let q=twist*p.xz;
        let v=vec3f(q.x,p.y,q.y);
        let flow=noise3(v*17.0-vec3f(0,t*1.93,0));
        let edge=noise3(v*39.0+vec3f(2.4*t,0.83*t,0));
        let l=length(v);
        let veil=radius*(1.16+0.79*(flow-0.5)+0.23*(edge-0.5));
        let shell=exp(-170.0*abs(l-veil));
        let fog=1.0-smoothstep(veil-0.012,veil+0.035,l);
        let density=1.0-exp(-44.0*fog*lengthStep);
        let wave=pow(0.5+0.5*sin(71.0*v.y+18.0*flow+1.94*t),6.0);
        let color=bruise*(0.064+0.26*wave+2.1*shell);
        light+=absorption*mix(color,holy,flare*0.81)*density;
        absorption*=1.0-density;
        if absorption<0.51 && first>k {first=k;}
        if absorption<0.003 {break;}
    }
    col=col*absorption+light;
    let v=fxRotate(t*0.63-1.17);
    let theta=fxRotate(0.47+0.10*sin(2.1*t));
    let front=vec3f(v[0].x,0,v[0].y);
    let side=vec3f(v[1].x,0,v[1].y);
    let axis=vec3f(0,1,0);
    let up=axis*theta[0].x+side*theta[0].y;
    let z=normalize(cross(front,up));
    for(var j=0;j<4;j++){
        let f=f32(j);
        let a=fxPolar(1.570796*f+0.71+0.13*cos(t));
        let radius=0.336-0.182*gather+0.179*shatter;
        let radial=front*a.x+up*a.y;
        let tangent=front*a.y-up*a.x;
        let tip=radial*radius;
        let tail=radial*(radius+0.047);
        let start=tip*0.36;
        let cut=fxTrail(o,rd,tip,start);
        if cut.z<first {
            col+=aura*fxGlow(cut.x,0.0057)*(0.72+0.31*gather)*(1.0-cut.y*0.75)*rune;
        }
        if dot(tip-o,rd)<first {col+=holy*fxStar(tip-o,rd,0.0036+0.0017*gather)*rune;}
        let bar=fxTrail(o,rd,tip-0.044*tangent,tip+0.044*tangent);
        if bar.z<first {col+=holy*fxGlow(bar.x,0.0031)*rune;}
        for(var i=0;i<2;i++){
            let corner=tip+tangent*select(0.05,-0.05,i==0);
            let near=fxTrail(o,rd,tail,corner);
            let far=fxTrail(o,rd,corner,tip-radial*0.049);
            if near.z<first {col+=holy*fxGlow(near.x,0.0026)*rune;}
            if far.z<first {col+=aura*fxGlow(far.x,0.0026)*rune;}
        }
        var prev=tip;
        for(var i=1;i<=18;i++){
            let u=f32(i)/18.0;
            let x=fxPolar(u*1.570796);
            let p=(radial*x.x+tangent*x.y)*radius+z*(0.042*sin(u*6.283185)*cos(t*1.7));
            let arc=fxTrail(o,rd,prev,p);
            if arc.z<first {col+=aura*fxGlow(arc.x,0.0019)*rune*0.42;}
            prev=p;
        }
    }
    for(var j=0;j<6;j++){
        let f=f32(j);
        let v=fxPolar(f*1.0471976+t*1.4);
        let base=vec3f(v.x,0,v.y);
        var p=base*radius;
        for(var i=1;i<=14;i++){
            let u=f32(i)/14.0;
            let a=fxPolar(f*1.0471976+t*1.4+2.6*u);
            let h=radius*(1.0+u*0.81);
            let q=vec3f(a.x*h,sin(f*4.8+t+u*3.2)*u*radius,a.y*h);
            let tendril=fxTrail(o,rd,p,q);
            if tendril.z<first {col+=bruise*fxGlow(tendril.x,0.0041)*(1.0-u)*0.5;}
            p=q;
        }
    }
    let floor=fxPlane(ro,rd,vec3f(0,1,0),0.011);
    if floor>0.0 && floor<first {
        let q=(ro+rd*floor).xz;
        let f=fxFold(fxRotate(-0.414*t)*q,8.0);
        let seal=abs(abs(f.x-0.188)*0.38+abs(f.y)-0.031);
        let ring=abs(length(q)-0.271);
        col+=mix(bruise,aura,rune)*fxGlow(min(ring,seal),0.0021)*0.45;
    }
    let burst=smoothstep(0.516,0.877,phase);
    for(var j=0;j<85;j++){
        let f=f32(j);
        let u=f*0.618034;
        let y=1.0-2.0*(f+0.5)/85.0;
        let r=sqrt(1.0-y*y);
        let v=fxPolar(u*fxTau+t*0.27);
        let start=vec3f(r*v.x,0.89*y,r*v.y);
        let h=fract(0.41*f);
        let p=start*(0.084+burst*(0.19+0.133*h));
        let tail=fxTrail(o,rd,p,p*(0.56+h*0.39));
        if tail.z<first {
            col+=mix(aura,holy,h)*fxGlow(tail.x,0.0031)*sin(burst*3.14159)*(1.0-tail.y);
        }
    }
    col+=holy*flare*fxStar(-o,rd,0.019);
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(banish(ro,normalize(rd+v),time)+banish(ro,normalize(rd-v),time));
}
