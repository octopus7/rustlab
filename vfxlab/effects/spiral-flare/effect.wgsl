// The jets are emitted from a spinning source. Their paths are ballistic
// after release, preserving angular momentum as the centre revolves.
fn plumeAt(age: f32, t: f32, arm: f32, spread: vec3f) -> vec3f {
    let a=arm*fxTau/5.0+2.54*(t-age);
    let radial=fxPolar(a);
    let tangent=vec2f(-radial.y,radial.x);
    let velocity=0.43*radial-0.10*tangent;
    let q=radial*0.034+velocity*age+spread.xy*age;
    let z=age*0.16*sin(2.0*a+0.64*t)+spread.z*age;
    let curl=fxRotate(-0.17*t)*q;
    return vec3f(curl.x,curl.y-0.061*age*age,z);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tilt=fxRotate(0.18+0.41*sin(time*0.84));
    let roll=fxRotate(0.29*cos(1.2*time));
    let center=ro-fxCenter-vec3f(0.0,0.025*sin(time*2.1),0.0);
    let u=tilt*center.xz;
    let v=tilt*rd.xz;
    let o=1.17*vec3f(u.x,roll*vec2f(center.y,u.y));
    let d=vec3f(v.x,roll*vec2f(rd.y,v.y));
    let ember=vec3f(1.0,0.136,0.013);
    let gold=vec3f(1.0,0.61,0.092);
    let hot=vec3f(0.39,0.87,1.0);
    var color=fxFloor(ro,rd,vec3f(0.13,0.049,0.018),0.38);
    let centerD=fxRay(-o,d);
    let pulse=0.8+0.2*cos(8.1*time);
    color+=hot*pulse*fxStar(-o,d,0.016);
    color+=gold*0.20*exp(-centerD*centerD*58.0);
    for(var i=0;i<5;i++){
        let k=f32(i);
        var pos=plumeAt(0,time,k,vec3f(0));
        for(var j=1;j<=23;j++){
            let age=f32(j)*0.037;
            let end=plumeAt(age,time,k,vec3f(0));
            let s=fxTrail(o,d,pos,end);
            if s.x<0.12 {
                let h=age-0.037*(1.0-s.y);
                let heat=1.0-smoothstep(0.18,0.89,h);
                let width=0.012*heat+0.003;
                let glow=exp(-s.x*s.x/(width*width*6.0));
                let bead=fxGlow(s.x,width*0.3);
                let intensity=0.44+0.33*sin(69.0*h-17.0*time);
                let shade=mix(ember,hot,heat*heat);
                color+=shade*(glow*0.086+bead*intensity)*heat*smoothstep(0.0,0.16,h);
            }
            pos=end;
        }
    }
    for(var j=0;j<315;j++){
        let f=f32(j);
        let arm=f32(j%5);
        let cycle=time*(0.87+0.26*hash21(vec2f(f,1.71)))+f*0.618034;
        let seed=vec2f(f,floor(cycle));
        let age=fract(cycle);
        let r=hash21(seed+1.72);
        let launch=fxPolar(hash21(seed+3.6)*fxTau)*r*0.096;
        let offset=vec3f(launch,(hash21(seed+4.2)-0.5)*0.29);
        let head=plumeAt(age,time,arm,offset);
        let delta=head-o;
        if fxRay(delta,d)>0.114 {continue;}
        let lengthT=0.021+0.042*hash21(seed+2.7);
        let tail=plumeAt(max(0.0,age-lengthT),time,arm,offset);
        let s=fxTrail(o,d,head,tail);
        if s.x>0.038 {continue;}
        let width=(0.0017+0.0028*r)*(1.0-0.45*age);
        let life=sin(3.14159*age)*smoothstep(0.16,0.38,age);
        let hue=mix(gold,ember,age);
        let glint=pow(max(0.0,sin(27.0*age+6.0*r)),6.0);
        let light=mix(hue,hot,0.24*glint);
        let fade=life*(1.0-s.y*0.87)*(0.68+0.78*r);
        color+=light*fade*fxGlow(s.x,width);
        if r>0.935 { color+=hot*fade*fxStar(delta,d,0.0023); }
    }
    return 1.15*color/sqrt(1.0+0.97*color*color);
}
