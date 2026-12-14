fn path(u:f32,side:f32,t:f32)->vec3f {
    let a=u*8.6+t*1.42+side*3.14159;
    let r=0.187+0.058*sin(4.7*u+0.563*t);
    return vec3f(r*cos(a),0.036+0.589*u,r*sin(a));
}
fn current(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let cobalt=vec3f(0.139,0.249,0.941);
    let blue=vec3f(0.219,0.683,1);
    let sky=vec3f(0.752,0.934,1.0);
    let gold=vec3f(1,0.749,0.163);
    var col=fxFloor(ro,rd,cobalt*0.159,0.281);
    var stop=4.0;
    for(var j=0;j<71;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,4.19));
        let side=f32(j%2);
        let age=fract(0.263*t+0.618034*f);
        let drift=fxPolar(f*1.716+t*1.26);
        let center=path(age,side,t)+vec3f(drift*0.074,0.011*sin(f)).xzy;
        let size=(0.026+0.042*seed)*smoothstep(0.0,0.14,min(age,1.0-age));
        if size<0.0001 || fxRay(center-ro,rd)>size*1.27 {continue;}
        let n=normalize(vec3f(drift.x,0.61*sin(f*3.73+t),drift.y));
        let across=normalize(cross(n,vec3f(0,1,0)));
        let up=cross(n,across);
        let z=fxPlane(ro-center,rd,n,0.0);
        if z<0.0 || z>stop {continue;}
        let p=ro+rd*z-center;
        let q=fxRotate(f+t*2.47)*vec2f(dot(p,across),dot(p,up))/size;
        let petal=fxFold(q,5.0);
        let d=length((petal.xy-vec2f(0.47,0))*vec2f(1.91,2.82));
        if d>1.0 {continue;}
        let light=0.59+0.417*abs(dot(n,normalize(vec3f(-0.61,0.79,0.45))));
        let vein=pow(abs(cos(17.7*petal.y)),13.0);
        col=mix(mix(cobalt,blue,seed),sky,0.43*petal.x+0.19*d)*light;
        col+=sky*(0.193*vein+0.21*fxGlow(1.0-d,0.041));
        if length(q)<0.194 {col=gold*1.18;}
        stop=z;
    }
    for(var j=0;j<2;j++){
        let side=f32(j);
        var prev=path(0.0,side,t);
        var trail=0.0;
        for(var k=1;k<=54;k++){
            let u=f32(k)/54.0;
            let p=path(u,side,t);
            let d=fxTrail(ro,rd,prev,p);
            if d.z<stop {
                trail=max(trail,sin(3.14*u)*fxGlow(d.x,0.0027));
            }
            prev=p;
        }
        col+=blue*trail;
    }
    for(var j=0;j<118;j++){
        let f=f32(j);
        let age=fract(f*0.618034+0.449*t);
        let axis=fxPolar(f*2.158+age*5.29);
        let p=path(age,f32(j%2),t)+vec3f(axis*(0.064+0.061*sin(3.14*age)),0).xzy;
        let d=p-ro;
        if dot(d,rd)<stop {
            col+=gold*sin(3.14*age)*fxGlow(fxRay(d,rd),0.0029);
            if j%14==0 {col+=gold*0.61*fxStar(d,rd,0.0034)*sin(3.14*age);}
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(current(ro,normalize(rd+dx),t)+current(ro,normalize(rd-dx),t));
}
