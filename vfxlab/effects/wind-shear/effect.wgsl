// Orthonormal frames for three distinct courses around a sphere.
fn course(index: f32, time: f32) -> mat3x3f {
    let angle = 2.094395*index + time*0.30;
    let yaw = fxPolar(angle);
    let pitch = 0.81 + 0.21*cos(time*1.25+index);
    let u=vec3f(yaw.x,0,yaw.y);
    let v=vec3f(-yaw.y*cos(pitch),sin(pitch),yaw.x*cos(pitch));
    return mat3x3f(u,v,cross(u,v));
}

fn razor(ro: vec3f, rd: vec3f, i: f32, time: f32) -> vec3f {
    let phase = time*(3.72-0.41*i)-0.12*i+1.4*cos(2.1*i);
    let tint = mix(vec3f(0.08,0.93,0.69),vec3f(0.14,0.48,0.96),i*0.5);
    let radius = 0.298 + 0.03*sin(phase*1.13) + i*0.019;
    var col=vec3f(0);
    let start=vec3f(fxPolar(phase)*radius,0);
    col+=vec3f(0.65,1.0,0.98)*fxStar(start-ro,rd,0.005);
    if abs(rd.z)>1e-5 {
        for(var j=0; j<5; j++){
            let k=f32(j);
            let z=(k-2.0)*0.007;
            let depth=(z-ro.z)/rd.z;
            let p=ro.xy+rd.xy*depth;
            let angle=atan2(p.y,p.x);
            let age=fract((phase-angle)/fxTau);
            let u = clamp(age/0.62,0.0,1.0);
            let swell=pow(max(0.0,sin(u*3.141593)),0.72);
            if age>0.625 || abs(length(p)-radius)>0.16 || depth<0.0 {continue;}
            let halfWidth=swell*(0.034+0.004*i);
            let edge=length(p)-radius+0.036*u*u+abs(z)*1.35;
            let pixel=clamp(0.00085/abs(rd.z),0.0020,0.0090);
            let rough=fbm3(vec3f(fxPolar(angle)*2.5+vec2f(time,-time),edge*135.0)+vec3f(i*8.0+k));
            let energy=swell*(0.98-0.83*u)*(0.41+rough);
            let flank=1.0-smoothstep(-0.003,0.004,abs(edge-halfWidth*0.31)-halfWidth*0.69);
            let wire=fxGlow(edge-halfWidth,pixel)*sqrt(0.002/pixel);
            let sheen=exp(-abs(edge-0.6*halfWidth)*114.0);
            let strand=fxGlow(edge+0.009+0.022*sin(k*3.5+2.1*u),0.85*pixel)*sqrt(0.002/pixel);
            col+=tint*energy*(flank*(rough*0.21+0.07)+sheen*0.19+strand*0.41);
            col+=vec3f(0.55,0.99,0.85)*wire*energy*0.71;
        }
    }
    // A thin current around each cut carries tumbling, slit-backed leaves.
    for(var j=0;j<15;j++){
        let k=f32(j)+17.0*i;
        let f=hash21(vec2f(k,7));
        let angle=phase*0.71+k*2.4;
        let radial=fxPolar(angle);
        let origin=vec3f(radial*(0.235+0.168*f),0.10*sin(k+time*2.0));
        let q=origin-ro;
        if fxRay(q,rd)>0.032 {continue;}
        let a=vec3f(-radial.y,radial.x,0.0);
        let roll=3.81*time+17.0*k;
        let b=vec3f(radial*cos(roll),sin(roll));
        let n=cross(a,b);
        let den=dot(n,rd);
        if abs(den)<0.001 {continue;}
        let p=rd*dot(q,n)/den-q;
        let uv=vec2f(dot(a,p),dot(b,p))/(0.009+0.013*f);
        let w=0.39*(1.0-uv.x*uv.x);
        if abs(uv.y)<w {
            let vein=exp(-abs(uv.y)*47.0);
            let lambert=0.49+0.48*abs(dot(n,normalize(vec3f(1,2,2))));
            col+=mix(vec3f(0.86,0.34,0.044),vec3f(1,0.83,0.32),0.61*f+0.43*vein)*lambert;
        }
    }
    return col;
}

fn currents(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    var col=fxFloor(ro,rd,vec3f(0.038,0.181,0.155),0.3);
    let eye=ro-fxCenter;
    for(var n=0;n<3;n++){
        let m=transpose(course(f32(n),time));
        col+=razor(m*eye,m*rd,f32(n),time);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let pitch=0.238*(dpdx(rd)-dpdy(rd));
    return 0.5*(currents(ro,normalize(rd+pitch),time)+currents(ro,normalize(rd-pitch),time));
}
