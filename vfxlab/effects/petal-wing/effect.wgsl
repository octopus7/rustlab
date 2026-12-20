fn heart(t:f32)->vec3f {
    return vec3f(0.043*cos(2.31*t),0.332+0.048*sin(3.47*t),0.063*cos(t*2.57));
}
fn wing(t:f32,s:f32,a:f32)->vec3f {
    let spread=0.42+0.66*sin(t*7.11+3.24-0.48*a);
    return vec3f(s*cos(a)*cos(spread),sin(a),cos(a)*sin(spread));
}
fn bloom(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let pale=vec3f(1.0,0.84,0.91);
    let pink=vec3f(0.981,0.189,0.544);
    let purple=vec3f(0.431,0.113,0.729);
    let gold=vec3f(1.0,0.691,0.194);
    let pivot=heart(t);
    var col=fxFloor(ro,rd,pink*0.131,0.321);
    var stop=4.0;
    for(var k=0;k<7;k++){
        let f=f32(k);
        let pos=pivot+vec3f(0,0.095-0.035*f,0.017*cos(f*0.71+t*3.14));
        let ball=fxBall(ro-pos,rd,0.029-0.002*f);
        if ball.x<ball.y && ball.x<stop {
            let n=normalize(ro+rd*ball.x-pos);
            col=fxBrass(n,rd,gold)+gold*0.29;
            stop=ball.x;
        }
    }
    for(var i=0;i<2;i++){
        let s=f32(i)*2.0-1.0;
        let tip=pivot+vec3f(0.073*s,0.191+0.018*sin(t*4.61),0.058);
        let stalk=fxTrail(ro,rd,pivot+vec3f(0,0.083,0),tip);
        if stalk.z<stop && stalk.x<0.0039 {col=gold;stop=stalk.z;}
        for(var k=0;k<15;k++){
            let f=f32(k);
            let a=select(0.061+0.111*f,-0.098-0.149*(f-8.0),k>=8);
            let dir=wing(t,s,a);
            let across=normalize(wing(t,s,a+0.01)-dir);
            let n=normalize(cross(across,dir));
            let anchor=pivot+vec3f(0,select(0.029,-0.026,k>=8),0);
            let z=fxPlane(ro-anchor,rd,n,0.0);
            if z<0.0 || z>stop {continue;}
            let p=ro+rd*z-anchor;
            let len=select(0.211+0.114*sin(2.83*a),0.196-0.054*sin(3.41*a),k>=8);
            let u=dot(p,dir)/len;
            let v=dot(p,across);
            if u<0.0 || u>1.0 {continue;}
            let w=0.048*sqrt(max(0.0,sin(u*3.14159)))*(0.27+u);
            if abs(v)>w {continue;}
            let edge=smoothstep(0.69,1.0,abs(v)/max(0.001,w));
            let light=0.67+0.31*abs(dot(n,normalize(vec3f(-0.49,0.76,0.51))));
            let tone=mix(purple,pink,0.53+0.44*sin(3.19*a+0.37*t));
            col=mix(tone,pale,0.49*u*u+0.31*edge)*light;
            col+=gold*(0.43*fxGlow(v,0.0019)+0.37*fxGlow(u-0.891,0.011));
            col+=pink*0.41*fxGlow(u-fract(0.63*t),0.051);
            stop=z;
        }
        col+=gold*0.61*fxStar(tip-ro,rd,0.0046);
        for(var j=0;j<43;j++){
            let f=f32(j);
            let seed=hash21(vec2f(f,19.23));
            let age=fract(0.64*t+0.618034*f);
            let born=t-age/0.64;
            let a=0.78*seed+0.051;
            let pos=heart(born)+wing(born,s,a)*(0.207+0.091*seed);
            let d=pos+vec3f(0.041*sin(f*2.39+age*5.19),-0.371*age,-0.112*age)-ro;
            if dot(d,rd)>stop {continue;}
            col+=mix(pink,pale,seed)*sin(3.14159*age)*fxGlow(fxRay(d,rd),0.0031);
        }
    }
    return col+pink*0.13*fxGlow(fxRay(pivot-ro,rd),0.17);
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.237*(dpdx(rd)-dpdy(rd));
    return 0.5*(bloom(ro,normalize(rd+dx),t)+bloom(ro,normalize(rd-dx),t));
}
