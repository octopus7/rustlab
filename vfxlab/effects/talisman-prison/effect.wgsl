const ink=vec3f(0.074,0.018,0.121);
const violet=vec3f(0.55,0.083,0.94);
const paper=vec3f(1.0,0.77,0.39);
const seal=vec3f(0.87,0.041,0.016);

fn shade(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let r=length(vec3f(p.x,p.y*0.96,p.z))-0.107;
    let a=clamp((p.y-0.043)/0.165,0.0,1.0);
    let x=0.072+0.079*a-0.047*a*a;
    let horn=max(length(vec2f(q.x-x,p.z+0.033*a*a))-0.029*(1.0-a),max(0.044-p.y,p.y-0.208));
    let flow=0.017*sin(21.0*p.y+t*3.1);
    let tail=max(length(vec2f(p.x+flow,p.z))-0.089-0.39*p.y,max(-0.215-p.y,p.y+0.06));
    let eye=length(vec3f(q.x-0.046,1.71*(q.y-0.27*q.x),q.z-0.088))-0.024;
    let body=min(min(r,horn),tail);
    return vec2f(min(body,eye)*0.53,select(1.0,2.0,eye<body));
}

fn paperRune(p:vec2f,seed:f32)->f32 {
    let x=abs(p.x);
    let edge=min(abs(x-0.034),abs(abs(p.y)-0.117));
    let signet=abs(length(vec2f(p.x,p.y-0.082))-0.021);
    let foot=abs(max(x,abs(p.y+0.083))-0.018);
    let glyph=abs(x+0.53*abs(p.y-0.082)-0.009);
    let line=abs(p.x-0.007*sin(62.0*p.y+seed));
    let slant=abs(p.y+0.013+p.x*(0.4+0.31*cos(seed)));
    let arch=abs(p.y-0.031+abs(p.x)*0.64);
    let fork=abs(p.y+0.029-x*0.61);
    let title=max(min(min(line,fork),min(slant,arch)),max(x-0.025,abs(p.y)-0.051));
    return min(min(edge,signet),min(min(foot,glyph),title));
}

fn contain(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let tight=0.5-0.5*cos(1.63*t);
    let center=vec3f(0,0.311+0.029*sin(t*2.49),0);
    let theta=fxRotate(-0.36*cos(t*1.11));
    let a=theta*ro.xz;
    let b=theta*rd.xz;
    let o=vec3f(a.x,ro.y-center.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,violet*0.17,0.31);
    var depth=8.0;
    let range=boxRange(o,d,vec3f(-0.15,-0.23,-0.115),vec3f(0.15,0.218,0.115));
    var k=range.x;
    for(var j=0;j<97 && k<range.y;j++){
        let p=o+d*k;
        let h=shade(p,t);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*shade(p+e.xyy,t).x+e.yyx*shade(p+e.yyx,t).x
                           +e.yxy*shade(p+e.yxy,t).x+e.xxx*shade(p+e.xxx,t).x);
            let rim=pow(1.0-abs(dot(d,n)),2.0);
            let smoke=fbm3(33.0*p-vec3f(0,1.33*t,0));
            col=ink*(0.54+0.63*smoke)+violet*(rim+0.111*smoke);
            if h.y>1.5 {col=vec3f(1.76,0.25,0.41);}
            break;
        }
        k+=0.91*h.x;
    }
    let radius=0.282-0.059*tight;
    for(var i=0;i<6;i++){
        let f=f32(i);
        let angle=f*1.047198+0.92*t+0.468;
        let v=fxPolar(angle);
        let y=0.075*cos(f*2.356+t*2.73);
        let axis=vec3f(v.x,0,v.y);
        let up=vec3f(0,1,0);
        let flank=cross(up,axis);
        let base=vec3f(radius*v.x,0.103+y,radius*v.y);
        let pulse=pow(0.5+0.5*cos(angle+2.7*t),7.0);
        var edge=base;
        for(var j=0;j<7;j++){
            let u=f32(j)/7.0;
            let phi=0.49*sin(u*6.32-4.1*t+f);
            let dir=-up*cos(phi)+axis*sin(phi);
            let n=cross(dir,flank);
            let h=fxPlane(o-edge,d,n,0.0);
            if h>0.0 && h<depth {
                let q=o+d*h-edge;
                let x=dot(flank,q);
                let s=dot(dir,q);
                if abs(x)<0.042 && s>0.0 && s<0.037 {
                    depth=h;
                    let p=vec2f(x,0.129-0.037*f32(j)-s);
                    let mark=paperRune(p,f*1.71);
                    let shade=0.64+0.21*n.y+0.081*noise3(q*171.0);
                    col=paper*shade+paper*pulse*0.22;
                    if mark<0.0019 {col=seal+paper*pulse*0.37;}
                    if abs(p.y+0.083)<0.013 && abs(x)<0.012 {col=seal;}
                }
            }
            edge+=dir*0.037;
        }
        let tip=vec3f(base.x,0.241,base.z);
        let line=fxTrail(o,d,base,tip);
        if line.z<depth {
            col+=seal*fxGlow(line.x,0.0021)*(0.51+0.41*tight);
            col+=paper*fxStar(base-o,d,0.0029+0.0032*pulse);
        }
    }
    for(var i=0;i<2;i++){
        let y=select(0.241,-0.241,i==0);
        let plane=fxPlane(o,d,vec3f(0,1,0),y);
        if plane>0.0 && plane<depth {
            let q=(o+d*plane).xz;
            let f=fxFold(fxRotate(-0.92*t-0.468)*q,6.0);
            let band=abs(abs(length(q)-radius)-0.014);
            let glyph=abs(abs(f.x-radius)*0.36+abs(f.y)-0.017);
            col+=seal*fxGlow(band,0.0028)+paper*fxGlow(glyph,0.0019);
        }
    }
    for(var i=0;i<2;i++){
        let eye=vec3f(select(-0.046,0.046,i==1),0.013,0.108);
        if dot(eye-o,d)<depth+0.016 {col+=seal*fxStar(eye-o,d,0.0044);}
    }
    for(var j=0;j<37;j++){
        let f=f32(j);
        let h=fract(0.41*t+f*0.618034);
        let v=fxPolar(2.29*f+1.94*h)*(radius+0.047*sin(4.3*f));
        let p=vec3f(v.x,0.49*h-0.249,v.y);
        if dot(p-o,d)<depth {col+=paper*fxGlow(fxRay(p-o,d),0.0023)*sin(3.14159*h);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(contain(ro,normalize(rd+v),time)+contain(ro,normalize(rd-v),time));
}
