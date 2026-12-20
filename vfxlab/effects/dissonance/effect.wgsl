// Two notes travel in opposite directions with an incompatible phase.
// Their meeting plane is a rippling three-dimensional pressure sheet.
fn discord(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let age=fract(time*0.422+0.61);
    let clash=smoothstep(0.18,0.394,age)*(1.0-smoothstep(0.49,0.88,age));
    let t=age*fxTau;
    let spin=fxRotate(0.44+0.19*sin(time*1.47));
    let tilt=fxRotate(0.21*cos(time*1.54));
    let c=ro-fxCenter;
    let a=tilt*c.xy;
    let b=tilt*rd.xy;
    let u=spin*vec2f(a.x,c.z);
    let v=spin*vec2f(b.x,rd.z);
    let o=vec3f(u.x,a.y,u.y);
    let d=vec3f(v.x,b.y,v.y);
    let blue=vec3f(0.038,0.44,1.0);
    let red=vec3f(1.0,0.064,0.055);
    let iris=vec3f(0.87,0.38,1.0);
    var col=fxFloor(ro,rd,vec3f(0.12,0.035,0.19)*(0.57+clash),0.42);
    let offsetX=0.302-0.113*clash+0.023*sin(t*2.0);
    for(var j=0;j<2;j++){
        let signX=select(-1.0,1.0,j==1);
        let ink=select(red,blue,j==1);
        let core=vec3f(signX*offsetX,0,0);
        let rel=core-o;
        let r=fxRay(rel,d);
        col+=ink*(0.63*fxGlow(r,0.042)+0.19*fxGlow(r,0.094));
        let orb=fxBall(-rel,d,0.041+0.004*sin(t*6.0));
        if orb.x<orb.y {
            let n=normalize(o+orb.x*d-core);
            let plasma=fbm3(n*2.4+vec3f(-time*2.26,0,0));
            col+=mix(ink,vec3f(1.0),smoothstep(0.22,0.73,plasma));
        }
        let bank=fxPlane(o,d,vec3f(1,0,0),signX*(offsetX+0.044));
        if bank>0.0 {
            let q=(o+bank*d).yz;
            let phi=atan2(q.y,q.x);
            let radius=length(q);
            let ring=0.084+0.013*sin(phi*5.0+signX*4.0*t);
            col+=ink*fxGlow(radius-ring,0.0038)*(0.43+0.42*sin(phi*3.0+4.0*t));
            col+=ink*fxGlow(radius-0.106,0.0018)*0.46;
        }
        for(var k=0;k<5;k++){
            var last=core;
            var value=0.0;
            var shine=0.0;
            let fi=f32(k);
            for(var i=1;i<=24;i++){
                let h=f32(i)/24.0;
                let axis=fxPolar(2.0*fi+signX*(h*4.43-t*2.0));
                let amplitude=sin(h*3.14159)*(0.029+0.036*hash21(vec2f(fi,1.67)));
                let wave=axis*amplitude*(1.0+0.43*sin(18.0*h+fi*3.7-t*5.0));
                let pos=vec3f(signX*offsetX*(1.0-h),wave);
                let section=fxTrail(o,d,last,pos);
                let flux=pow(0.5+0.5*sin(h*9.7-6.0*t),4.0);
                value=max(value,fxGlow(section.x,0.0025)*(0.36+flux));
                shine=max(shine,fxGlow(section.x,0.0068)*flux);
                last=pos;
            }
            col+=ink*value*(0.53+0.23*clash)+vec3f(0.15,0.09,0.14)*shine;
        }
    }
    let slab=boxRange(o,d,vec3f(-0.068,-0.379,-0.379),vec3f(0.068,0.379,0.379));
    if slab.x<slab.y {
        let count=clamp(ceil((slab.y-slab.x)*277.0),52.0,162.0);
        let ds=(slab.y-slab.x)/count;
        let jitter=0.16+0.68*hash21(floor(rd.xy*frame.size*2.1));
        for(var i=0;i<i32(count);i++){
            let p=o+d*(slab.x+(f32(i)+jitter)*ds);
            let r=length(p.yz);
            if r>0.355 {continue;}
            let phi=atan2(p.z,p.y);
            let turbulence=noise3(vec3f(p.yz*26.0,time*2.0));
            let ripple=sin(75.0*r-9.0*t+2.4*turbulence);
            let wave=0.046*sin(phi*8.0+17.0*r+t)+0.023*sin(phi*19.0-3.0*t);
            let x=p.x-wave*ripple*smoothstep(0.0,0.23,r);
            let envelope=1.0-smoothstep(0.059+0.19*clash,0.17+0.18*clash,r);
            let shape=exp(-abs(x)*282.0)*envelope*(0.39+0.89*turbulence);
            let rim=pow(max(0.0,ripple),5.0);
            col+=mix(red,blue,smoothstep(-0.011,0.011,p.x))*shape*(25.0+92.0*rim)*ds;
        }
    }
    col+=iris*fxGlow(fxRay(o,d),0.028)*(0.38+0.46*clash);
    for(var i=0;i<46;i++){
        let f=f32(i);
        let h=fract(f*0.618+age*2.0);
        let offset=vec3f(0.29*sin(8.7*f),fxPolar(f*2.41));
        let point=offset*(0.044+0.315*h);
        let streak=fxTrail(o,d,point,point-offset*0.043);
        col+=mix(red,blue,step(0.0,point.x))*fxGlow(streak.x,0.0023)*(1.0-streak.y)*sin(3.14159*h)*clash;
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(discord(ro,normalize(rd+0.23*(du+dv)),time)
             + discord(ro,normalize(rd-0.23*(du+dv)),time));
}
