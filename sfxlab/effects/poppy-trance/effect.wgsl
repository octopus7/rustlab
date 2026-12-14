fn poppy(f:f32,t:f32)->vec3f {
    let r=select(0.213,0.0,f==0.0);
    let a=f*fxTau/7.0;
    let base=vec3f(r*cos(a),0.394+0.081*sin(3.17*f+1.32)+0.069*cos(a),r*sin(a));
    return base+vec3f(0.051*sin(2.73*t+a),0.023*cos(3.46*t+a),0.019*sin(t+f));
}
fn flowers(p:vec3f,t:f32)->vec3f {
    var m=vec3f(5,0,0);
    for(var j=0;j<8;j++){
        let f=f32(j);
        let head=poppy(f,t);
        let h=clamp(p.y/head.y,0.0,1.0);
        let knot=mix(0.41*head.xz,head.xz,h)+0.041*fxPolar(3.14*f)*sin(3.14159*h);
        let stem=max(length(p.xz-knot)-0.0065,max(-p.y,p.y-head.y));
        if stem<m.x {m=vec3f(stem,1,0);}
        let delta=p-head;
        let angle=fxRotate(-0.51-0.28*cos(f+t*2.71));
        let q=vec3f(delta.x,angle*delta.yz);
        let a=atan2(q.z,q.x)+f;
        let r=length(q.xz);
        let w=0.091+0.012*cos(a*5.0)+0.006*cos(a*11.0);
        let y=0.011+6.67*r*r+0.147*r*sin(5.0*a+2.173*t+f);
        let sheet=max(r-w,abs(q.y-y)-0.0046);
        if sheet<m.x {m=vec3f(sheet,2,r);}
        let seed=length(q-vec3f(0,0.026,0))-0.031;
        if seed<m.x {m=vec3f(seed,3,r);}
    }
    let fan=fxFold(p.xz,12.0);
    let u=clamp(fan.x/0.206,0.0,1.0);
    let y=0.018+0.102*sin(2.51*u)+0.029*u*sin(2.99*t+fan.z);
    let leaf=max(max(-fan.x,fan.x-0.206),max(abs(fan.y)-0.031*sin(3.14*u),abs(p.y-y)-0.005));
    if leaf<m.x {m=vec3f(leaf,4,fan.y);}
    return m;
}
fn meadow(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let blue=vec3f(0.413,0.671,1.0);
    let crimson=vec3f(0.97,0.073,0.091);
    let gold=vec3f(1.0,0.73,0.203);
    var col=fxFloor(ro,rd,blue*0.097,0.311);
    let region=boxRange(ro,rd,vec3f(-0.422,0,-0.381),vec3f(0.422,0.697,0.391));
    var z=region.x;
    var stop=4.0;
    for(var i=0;i<154 && z<region.y;i++){
        let p=ro+z*rd;
        let m=flowers(p,t);
        if m.x<0.00052 {
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*flowers(p+e.xyy,t).x+e.yyx*flowers(p+e.yyx,t).x+
                            e.yxy*flowers(p+e.yxy,t).x+e.xxx*flowers(p+e.xxx,t).x);
            let light=0.38+0.68*abs(dot(n,normalize(vec3f(-0.61,0.81,0.45))));
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.44);
            let grain=fbm3(p*183.0);
            col=vec3f(0.137,0.549,0.207)*light;
            if m.y==4.0 {col+=gold*0.25*fxGlow(m.z,0.0017);}
            if m.y==2.0 {
                col=mix(vec3f(0.229,0.028,0.116),crimson,smoothstep(0.019,0.049,m.z))*light;
                col+=crimson*0.27*grain+gold*0.21*rim;
            }
            if m.y==3.0 {col=vec3f(0.127,0.083,0.176)*light+gold*0.74*fxGlow(m.z-0.026,0.004);}
            stop=z;
            break;
        }
        z+=0.482*m.x;
    }
    for(var j=0;j<96;j++){
        let f=f32(j);
        let u=fract(t*0.48+f*0.618034);
        let base=poppy(f32(j%8),t-u/0.48);
        let a=2.39996*f+t*0.83;
        let goal=vec3f(0.246*cos(a),0.584+0.037*sin(3.0*a+t),0.246*sin(a));
        let d=mix(base,goal,smoothstep(0.0,0.681,u))-ro;
        if dot(d,rd)<stop {
            let power=sin(3.14159*u);
            col+=blue*power*fxGlow(fxRay(d,rd),0.0037);
            if j%9==0 {col+=blue*power*fxStar(d,rd,0.0042);}
        }
    }
    for(var i=0;i<3;i++){
        let age=fract(t*0.49+f32(i)/3.0);
        let depth=fxPlane(ro,rd,vec3f(0,1,0),0.037+0.419*age);
        if depth>0.0 && depth<stop {
            let r=length((ro+rd*depth).xz);
            col+=blue*0.53*sin(3.14159*age)*fxGlow(r-0.294-0.041*cos(6.28*age),0.0029);
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let delta=0.241*(dpdx(rd)+dpdy(rd));
    return 0.5*(meadow(ro,normalize(rd+delta),t)+meadow(ro,normalize(rd-delta),t));
}
