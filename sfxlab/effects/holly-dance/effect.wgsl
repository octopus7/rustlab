fn holly(p:vec3f,t:f32)->vec3f {
    let stalk=fxRod(p,vec3f(0,-0.181,0),vec3f(0,0.173,0))-0.013;
    var m=vec3f(stalk,1,0);
    for(var j=0;j<5;j++){
        let f=f32(j);
        let angle=1.27*f+0.23;
        let q=fxRotate(-angle)*p.xz;
        let root=vec3f(q.x,p.y-0.026+0.037*f,q.y);
        let tilt=fxRotate(-0.421+0.174*f+0.171*sin(t*2.54+f));
        let s=vec3f(tilt*root.xy,root.z);
        let u=clamp(s.x/0.281,0.0,1.0);
        let crease=pow(abs(cos(u*12.57)),7.0);
        let w=sin(3.14159*u)*(0.061+0.049*crease);
        let h=0.052*sin(3.6*u)-0.31*abs(s.z);
        let leaf=max(max(-s.x,s.x-0.281),max(abs(s.z)-w,abs(s.y-h)-0.0057));
        if leaf<m.x {m=vec3f(leaf,2,s.z);}
    }
    for(var j=0;j<3;j++){
        let f=f32(j);
        let a=2.0944*f+t*2.37+1.83;
        let u=fxPolar(a)*0.141;
        let center=vec3f(u,0.165+0.083*sin(2.19*t+f*2.1+3.29)).xzy;
        let radius=0.061+0.009*sin(4.11*t+f);
        let stalk2=fxRod(p,vec3f(0,0.122,0),center)-0.005;
        if stalk2<m.x {m=vec3f(stalk2,1,0);}
        let berry=length(p-center)-radius;
        if berry<m.x {m=vec3f(berry,3,f);}
        let crown=length(p-center-vec3f(0,radius,0))-0.013;
        if crown<m.x {m=vec3f(crown,4,0);}
    }
    return m;
}
fn dance(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.697,0.173);
    let red=vec3f(0.961,0.042,0.077);
    let snow=vec3f(0.713,0.881,1);
    let green=vec3f(0.079,0.57,0.257);
    let pivot=vec3f(0,0.297+0.024*sin(2.19*t),0);
    let tilt=fxRotate(0.29*cos(1.74*t));
    let yaw=fxRotate(-0.64*t);
    let p=vec3f(yaw*(ro-pivot).xz,ro.y-pivot.y).xzy;
    let v=vec3f(yaw*rd.xz,rd.y).xzy;
    let org=vec3f(tilt*p.xy,p.z);
    let ray=vec3f(tilt*v.xy,v.z);
    let bounds=fxBall(org,ray,0.409);
    var col=fxFloor(ro,rd,green*0.129,0.311);
    var z=bounds.x;
    var stop=4.0;
    for(var i=0;i<153 && z<bounds.y;i++){
        let q=org+ray*z;
        let m=holly(q,t);
        if m.x<0.00056 {
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*holly(q+e.xyy,t).x+e.yyx*holly(q+e.yyx,t).x+
                            e.yxy*holly(q+e.yxy,t).x+e.xxx*holly(q+e.xxx,t).x);
            let light=0.39+0.69*max(0.0,dot(n,normalize(vec3f(-0.61,0.79,0.53))));
            let edge=pow(clamp(1.0+dot(n,ray),0.0,1.0),2.11);
            col=vec3f(0.371,0.239,0.061)*light;
            if m.y==2.0 {
                let veins=pow(abs(cos(67.0*length(q.xz)-61.1*abs(m.z))),11.0);
                col=green*(0.63+0.43*noise3(q*87.1))*light;
                col+=gold*(0.51*fxGlow(m.z,0.0017)+0.19*veins)+snow*edge*0.34;
            }
            if m.y==3.0 {
                col=red*(0.29+0.39*light)+0.83*fxBrass(n,ray,red);
                col+=gold*0.163*edge+snow*0.31*smoothstep(0.74,0.94,n.y);
            }
            if m.y==4.0 {col=gold*light;}
            stop=z;
            break;
        }
        z+=m.x*0.42;
    }
    for(var j=0;j<126;j++){
        let f=f32(j);
        let age=fract(t*0.427+0.618034*f);
        let a=t*0.79+f*1.73+3.41*age;
        let r=0.116+0.206*hash21(vec2f(f,4.04));
        let d=vec3f(r*cos(a),0.657-0.603*age,r*sin(a))-ro;
        if dot(d,rd)>stop {continue;}
        col+=snow*0.87*fxGlow(fxRay(d,rd),0.0039)*sin(3.14159*age);
        if j%11==0 {col+=gold*0.63*fxStar(d,rd,0.0046)*sin(3.14159*age);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(dance(ro,normalize(rd+dx),t)+dance(ro,normalize(rd-dx),t));
}
