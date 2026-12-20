fn shard(o:vec3f,d:vec3f,r:f32)->vec4f{
    var near=-5.0;
    var far=7.0;
    var n=vec3f(0,1,0);
    for(var i=0;i<5;i++){
        let axis=fxPolar(f32(i)*fxTau/5.0);
        let plane=vec3f(axis.x,0.43,axis.y);
        let slope=dot(plane,d);
        let t=(0.46*r-dot(plane,o))/select(slope,0.00001,abs(slope)<0.00001);
        if slope<0.0 {
            if t>near {near=t;n=plane;}
        }else{far=min(far,t);}
    }
    let floorZ=(-0.46*r-o.y)/select(d.y,0.00001,abs(d.y)<0.00001);
    if d.y>0.0 {
        if floorZ>near {near=floorZ;n=vec3f(0,-1,0);}
    }else{far=min(far,floorZ);}
    return vec4f(normalize(n),select(8.0,near,near<far && near>0.0));
}

fn ballistic(k:f32,f:f32)->vec3f{
    let a=fxPolar(2.39996*k);
    let seed=hash21(vec2f(47,k));
    let xz=a*(0.021+pow(f,0.77)*(0.199+0.197*seed));
    let h=0.042+4.0*f*(1.0-f)*(0.59-0.37*seed);
    return vec3f(xz.x,h,xz.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    var col=studio(rd);
    let pulse=fract(time*0.566+0.132);
    let lime=vec3f(0.67,1.0,0.172);
    let jade=vec3f(0.067,0.89,0.48);
    let light=normalize(vec3f(-0.46,0.79,0.56));
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var depth=6.0;
    if g>0.0 {
        depth=min(6.0,g);
        let p=ro+rd*g;
        let r=length(p.xz);
        let ring=0.08+0.44*sqrt(pulse);
        let fill=1.0-smoothstep(0.09,0.49,r);
        let smoke=fbm3(p*vec3f(19,1,24));
        let theta=atan2(p.z,p.x);
        let crack=abs(sin(theta*7.0+smoke*3.8+cos(11.0*theta)));
        let fracture=fxGlow(crack*r,0.0054)*smoothstep(0.13,0.2,smoke);
        let shock=fxGlow(r-ring+0.038*(smoke-0.5),0.0051);
        col+=vec3f(0.21,0.23,0.27)*fill*smoke;
        col+=mix(lime,jade,smoke)*(fracture*fill+shock*(1.0-pulse));
    }
    var lightFog=vec3f(0);
    for(var i=0;i<134;i++){
        let k=f32(i);
        let seed=hash21(vec2f(21,k));
        let f=fract(pulse-seed*0.22);
        let at=ballistic(k,f);
        let size=(0.014+0.052*pow(seed,4.0))*smoothstep(0.0,0.058,f)*(1.0-smoothstep(0.73,1.0,f));
        let delta=ro-at;
        let test=fxBall(delta,rd,size*1.2);
        if test.x<test.y && test.x<depth && size>0.0007 {
            let spin=fxRotate(11.0*f+2.78*k);
            let roll=fxRotate(9.49*k-7.23*f);
            let q=vec3f(spin*delta.xy,delta.z);
            let v=vec3f(spin*rd.xy,rd.z);
            let u=vec3f(q.x,roll*q.yz);
            let d=vec3f(v.x,roll*v.yz);
            let hit=shard(u,d,size);
            if hit.w<depth {
                depth=hit.w;
                let m=vec3f(hit.x,transpose(roll)*hit.yz);
                let n=vec3f(transpose(spin)*m.xy,m.z);
                let p=u+d*depth;
                let rough=fbm3(p*129.0);
                let vein=abs(p.y+0.31*p.x-0.011*rough);
                let edge=pow(1.0-abs(dot(n,rd)),3.0);
                let sun=0.46+0.59*max(dot(n,light),0.0);
                col=mix(vec3f(0.14,0.13,0.21),vec3f(0.38,0.52,0.49),rough)*sun;
                col+=jade*edge*0.75+lime*fxGlow(vein,0.0018);
                col+=jade*max(0.0,-n.y)*0.43;
            }
        }
    }
    for(var j=0;j<134;j++){
        let k=f32(j);
        let seed=hash21(vec2f(21,k));
        let f=fract(pulse-seed*0.22);
        let at=ballistic(k,f);
        let prev=ballistic(k,max(0.0,f-0.126));
        let trail=fxTrail(ro,rd,prev,at);
        if trail.z<depth {
            let flash=smoothstep(0.0,0.067,f)*(1.0-smoothstep(0.48,1.0,f))*(1.0-0.59*seed);
            let plume=exp(-trail.x*94.0)*flash*(0.31+0.69*trail.y);
            let spray=fxGlow(trail.x,0.0021)*flash*trail.y;
            lightFog+=mix(lime,jade,seed)*(spray*0.81+plume*0.072);
        }
    }
    let core=vec3f(0,0.048,0);
    if dot(core-ro,rd)<depth+0.08 {
        let r=fxRay(core-ro,rd);
        let charge=0.5+0.5*cos(fxTau*(pulse-0.076));
        col+=lime*fxStar(core-ro,rd,0.039)*charge;
        col+=jade*exp(-7.4*r)*0.57;
    }
    for(var i=0;i<56;i++){
        let k=f32(i);
        let f=fract(pulse+0.0197*k);
        let xz=fxPolar(2.4*k+1.67*f)*(0.16+0.25*f);
        let p=vec3f(xz.x,0.019+0.121*f*(1.0-f),xz.y);
        if dot(p-ro,rd)<depth {
            let dust=fxRay(p-ro,rd);
            lightFog+=mix(jade,lime,f)*exp(-dust*27.0)*0.13*sin(f*3.14159);
        }
    }
    return col+lightFog;
}
