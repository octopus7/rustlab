const vertices=array<vec3f,4>(
    vec3f(1,1,1),vec3f(-1,-1,1),vec3f(-1,1,-1),vec3f(1,-1,-1)
);

fn faceLines(bary:vec3f,time:f32)->vec3f{
    var uvw=bary;
    var ink=vec3f(0);
    for(var j=0;j<4;j++){
        let f=f32(j);
        let cut=max(uvw.x,max(uvw.y,uvw.z));
        let edge=abs(cut-0.5);
        let wave=cos(7.32*time-13.0*bary.x-4.3*bary.z-1.71*f);
        let beam=fxGlow(edge,0.0065+0.0019*f)*(0.82-0.124*f);
        ink+=mix(vec3f(1,0.118,0.019),vec3f(1,0.881,0.313),0.5+0.5*wave)*beam;
        if cut<0.5 {break;}
        uvw=2.0*uvw-step(vec3f(0.5),uvw);
    }
    return ink;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let yaw=fxRotate(time*0.827-0.41);
    let pitch=fxRotate(0.713+0.39*sin(2.17*time));
    let p=yaw*ro.xz;
    let q=yaw*rd.xz;
    let center=vec3f(0,0.331+0.027*sin(time*1.98),0);
    let o=vec3f(p.x,pitch*vec2f(ro.y-center.y,p.y));
    let d=vec3f(q.x,pitch*vec2f(rd.y,q.y));
    let scale=0.193+0.017*sin(2.64*time);
    let flare=0.5+0.5*sin(4.2*time);
    let fire=vec3f(1.0,0.161,0.014);
    let gold=vec3f(1.0,0.651,0.168);
    var col=fxFloor(ro,rd,fire*(0.179+0.156*flare),0.281);
    let centerGlow=fxRay(-o,d);
    col+=fire*0.41*exp(-centerGlow*centerGlow*84.0);
    col+=gold*fxStar(-o,d,0.014+0.012*flare);
    var depth=10.0;
    var reflection=vec3f(0);
    for(var j=0;j<4;j++){
        let n=vertices[j];
        let h=fxPlane(o,d,n,-scale);
        let point=o+d*h;
        let a=(dot(point,vertices[(j+1)%4])/scale+1.0)*0.25;
        let b=(dot(point,vertices[(j+2)%4])/scale+1.0)*0.25;
        let c=1.0-a-b;
        if h>0.0 && min(a,min(b,c))>0.0 {
            let front=dot(d,n)>0.0;
            let mask=select(0.23,0.83,front);
            let ink=faceLines(vec3f(a,b,c),time+0.47*f32(j));
            let wave=fxGlow(fract(a+0.41*b-time*0.42)-0.5,0.033);
            col+=(ink+fire*0.061+gold*0.074*wave)*mask;
        }
    }
    for(var i=0;i<4;i++){
        let a=scale*vertices[i];
        for(var j=i+1;j<4;j++){
            let b=scale*vertices[j];
            let edge=fxTrail(o,d,a,b);
            let age=fract(time*0.77+f32(i*4+j)*0.364);
            if edge.x<0.126 {
                let distance=edge.x;
                let fade=1.0-smoothstep(0.084,0.126,distance);
                let thread=fxGlow(distance,0.0035);
                let band=fxGlow(distance-0.011,0.0017);
                let blaze=fxGlow(edge.y-age,0.043);
                reflection+=fade*(gold*thread*(0.72+0.37*blaze)+fire*band*0.59);
                reflection+=fade*gold*blaze*fxGlow(distance,0.016)*0.54;
            }
        }
        let hit=fxBall(o-a,d,0.024);
        if hit.x<hit.y && hit.x<depth {
            depth=hit.x;
            let n=normalize(o+depth*d-a);
            col=fxBrass(n,d,gold)+fire*0.44;
        }
        col+=gold*0.24*fxStar(a-o,d,0.0051);
    }
    col+=reflection;
    for(var i=0;i<108;i++){
        let f=f32(i);
        let age=fract(time*0.84+f*0.61803);
        let v=vertices[i%4];
        let direction=normalize(vec3f(sin(f*8.9),cos(f*13.7),cos(f*1.9)));
        let pos=v*(scale+age*0.039)+direction*0.095*age;
        let dot0=pos-o;
        col+=mix(gold,fire,age)*fxGlow(fxRay(dot0,d),0.0016+0.0012*abs(direction.x))*sin(3.14159*age);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
