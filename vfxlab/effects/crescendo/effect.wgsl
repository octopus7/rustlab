// Sweeping pressure fronts. The front is a spherical cap around the source,
// clipped to a widening cone. Its centre line, skirts and streamers all share
// the same local X axis, including when the camera looks down the cone.
fn ripple(p: vec3f, radius: f32, t: f32, age: f32) -> vec3f {
    if p.x<=0.0 {return vec3f(0);}
    let x=length(p.yz)/radius;
    let a=atan2(p.z,p.y);
    let lip=0.545+0.024*sin(6.0*a+7.0*t-radius*21.0)
            +0.017*sin(13.0*a-16.0*t);
    let f=lip-x;
    if f< -0.12 {return vec3f(0);}
    let contour=0.0043/radius;
    let flare=fxGlow(f,contour)+0.42*fxGlow(f-0.046,contour*0.56);
    let lobe=pow(0.5+0.5*sin(12.0*a+16.0*f+3.0*t),5.0);
    let film=(1.0-smoothstep(0.0,lip,x))*exp(-27.0*abs(f));
    let texture=fbm3(vec3f(p.yz*13.0,radius*10.0-t*4.0));
    let hue=mix(vec3f(0.036,0.69,0.92),vec3f(0.84,0.099,0.67),age);
    let rim=0.31+0.34*texture+0.36*lobe;
    let arcs=smoothstep(0.76,1.0,cos(a*9.0+age*4.0))*exp(-abs(f-0.12)*16.0);
    let mist=exp(-abs(f)*17.0)*(0.32+pow(texture,2.0));
    let fade=smoothstep(-0.12,-0.03,f)*smoothstep(0.0,0.13,age)*(1.0-smoothstep(0.76,1.0,age));
    return (hue*(flare*rim+film+mist*0.44+arcs*0.92)+vec3f(0.23,0.37,0.35)*flare*lobe)*fade;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let pivot=ro-fxCenter;
    let turn=fxRotate(-0.41+0.11*sin(time*1.73));
    let bend=fxRotate(-0.16);
    let u=turn*pivot.xz;
    let v=turn*rd.xz;
    let o=vec3f(bend*vec2f(u.x,pivot.y),u.y)+vec3f(0.316,0,0);
    let d=vec3f(bend*vec2f(v.x,rd.y),v.y);
    let cycle=time*1.87;
    let pulse=pow(0.5+0.5*cos(fxTau*cycle),5.0);
    var col=fxFloor(ro,rd,vec3f(0.092,0.051,0.18)*(0.75+pulse*0.35),0.42);
    let core=fxRay(-o,d);
    col+=vec3f(0.17,0.75,1.0)*(0.74+pulse*0.42)*fxGlow(core,0.043);
    col+=vec3f(0.94,0.76,0.59)*fxStar(-o,d,0.016+0.007*pulse);
    for(var i=0;i<5;i++) {
        let age=fract((cycle+f32(i))*0.2);
        let radius=0.056+0.617*age;
        let interval=fxBall(o,d,radius);
        if interval.x>interval.y {continue;}
        col+=ripple(o+d*interval.x,radius,time,age);
        col+=ripple(o+d*interval.y,radius,time,age);
    }
    for(var k=0; k<44;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,8.71));
        let a=2.37*f+time*0.67;
        let age=fract(time*(0.47+0.42*seed)+f*0.618034);
        let tangent=fxPolar(a)*(0.11+0.41*hash21(vec2f(2.84,f)));
        let dir=vec3f(1,tangent);
        let end=dir*(age*0.69);
        let start=end-dir*min(0.14*seed,0.69*age);
        let seg=fxTrail(o,d,start,end);
        let tone=mix(vec3f(0.23,0.81,0.94),vec3f(0.92,0.10,0.56),age);
        col+=tone*sin(3.14159*age)*(0.22+0.81*seg.y)*fxGlow(seg.x,0.0017);
    }
    // Pinpoint highlights at the strongest antinodes on the leading edge.
    for (var j=0;j<30;j++) {
        let k=f32(j);
        let h=fract(0.20*cycle+floor(k/6.0)*0.20);
        let r=0.056+h*0.617;
        let theta=k*fxTau/6.0-time*1.14;
        let edge=0.545+0.024*sin(6.0*theta+7.0*time-r*21.0)+0.017*sin(13.0*theta-16.0*time);
        let s=fxPolar(theta)*r*edge;
        let hit=vec3f(r*sqrt(1.0-edge*edge),s)-o;
        let spark=fxStar(hit,d,0.0036);
        col+=vec3f(1.0,0.79,0.48)*sin(3.14159*h)*0.67*spark;
    }
    return col;
}
