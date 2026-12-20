fn husk(p:vec3f,t:f32)->vec3f {
    let r=length(p);
    let h=atan2(length(p.xz),-p.y)/3.14159;
    let turn=0.36*t+0.83*h;
    var m=vec3f(r-0.096-0.014*cos(4.71*t),1,0);
    for(var i=0;i<2;i++){
        let f=f32(i);
        let fold=fxFold(fxRotate(turn+0.393*f)*p.xz,8.0);
        let open=0.5+0.5*sin(t*2.14+0.47*sin(fold.z*2.37));
        let maxH=0.973-0.352*open-0.11*f;
        let u=clamp(h/maxH,0.0,1.0);
        let width=0.084*sin(3.14159*u);
        let radius=0.233+0.026*f+0.082*open*u*u-0.27*abs(fold.y);
        let shell=max(max(abs(r-radius)-0.006,abs(fold.y)-width),(h-maxH)*0.48);
        if shell<m.x {m=vec3f(shell,2.0+f,fold.y);}
    }
    let band=length(vec2f(length(p.xz)-0.118,p.y+0.236))-0.014;
    if band<m.x {m=vec3f(band,4,0);}
    return m;
}
fn nest(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let mint=vec3f(0.173,0.984,0.714);
    let gold=vec3f(1,0.691,0.169);
    let jade=vec3f(0.061,0.437,0.271);
    let center=vec3f(0,0.316+0.023*sin(3.1*t),0);
    var col=fxFloor(ro,rd,mint*0.119,0.321);
    let span=fxBall(ro-center,rd,0.384);
    var z=span.x;
    var stop=5.0;
    for(var j=0;j<132 && z<span.y;j++){
        let p=ro+rd*z-center;
        let m=husk(p,t);
        if m.x<0.00049 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*husk(p+e.xyy,t).x+e.yyx*husk(p+e.yyx,t).x+
                            e.yxy*husk(p+e.yxy,t).x+e.xxx*husk(p+e.xxx,t).x);
            let light=0.31+0.78*max(0.0,dot(n,normalize(vec3f(-0.47,0.86,0.54))));
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.37);
            let grain=fbm3(p*vec3f(99,49,117));
            col=jade*light*(0.61+0.86*grain)+mint*0.29*rim;
            if m.y==1.0 {col=gold*(0.83+grain)+0.53*fxBrass(n,rd,gold);}
            if m.y==2.0 || m.y==3.0 {
                let h=atan2(length(p.xz),-p.y)/3.14159;
                let vein=pow(max(0.0,cos(79.3*h-67.1*abs(m.z))),14.0);
                col+=gold*0.59*fxGlow(m.z,0.0023)+mint*0.23*vein;
                col+=mint*0.79*fxGlow(h-fract(t*0.681),0.019);
            }
            if m.y==4.0 {col=fxBrass(n,rd,gold)+gold*0.22;}
            stop=z;
            break;
        }
        z+=0.481*m.x;
    }
    for(var i=0;i<122;i++){
        let f=f32(i);
        let age=fract(0.491*t+0.618034*f);
        let h=age*0.571-0.286;
        let r=sqrt(max(0.0,0.119-h*h));
        let a=age*6.28+1.78*f+t*1.14;
        let d=center+vec3f(r*cos(a),h,r*sin(a))-ro;
        if dot(d,rd)<stop {
            col+=mix(mint,gold,age)*sin(3.14*age)*fxGlow(fxRay(d,rd),0.0033);
            if i%11==0 {col+=mint*0.51*fxStar(d,rd,0.0037)*sin(3.14*age);}
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(nest(ro,normalize(rd+dx),t)+nest(ro,normalize(rd-dx),t));
}
