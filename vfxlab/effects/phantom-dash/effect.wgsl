// Distances to animated tapered bones are evaluated along the ray in
// projected metric space. A footprint, a shoulder and a hip have distinct
// phases, including a suspension interval between contacts.
fn stroke(ro: vec3f, rd: vec3f, a: vec3f,b: vec3f, radii: vec2f) -> vec3f {
    let hit=fxTrail(ro,rd,a,b);
    let radius=mix(radii.x,radii.y,hit.y);
    return vec3f(hit.x/radius,hit.z-radius*sqrt(max(0.0,1.0-hit.x*hit.x/(radius*radius))),hit.y);
}

fn closest(a: vec3f, b: vec3f) -> vec3f {
    return select(a,b,b.x<a.x);
}

fn gait(ro: vec3f, rd: vec3f, phase: f32) -> vec3f {
    let bob=0.018*cos(2.0*phase);
    let hips=vec3f(-0.026,0.232+bob,0);
    let shoulders=hips+vec3f(0.092,0.135,0);
    let head=shoulders+vec3f(0.039,0.071,0);
    let belly=hips+vec3f(0.03,0.053,0);
    var h=stroke(ro,rd,hips,belly,vec2f(0.042,0.030));
    h=closest(h,stroke(ro,rd,belly,shoulders,vec2f(0.03,0.049)));
    h=closest(h,stroke(ro,rd,shoulders,head,vec2f(0.019,0.019)));
    h=closest(h,stroke(ro,rd,head,head+vec3f(0,0.017,0),vec2f(0.037,0.039)));
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==0);
        let q=phase+3.14159*f32(j);
        let swing=cos(q);
        let anchor=hips+vec3f(0,0,0.027*s);
        let thigh=fxPolar(-1.39+0.94*swing)*0.122;
        let knee=anchor+vec3f(thigh,0.007*s);
        let ankleAngle=-1.82+0.69*swing-1.27*max(0.0,sin(q));
        let ankle=knee+vec3f(fxPolar(ankleAngle)*0.117,0.009*s);
        let toe=ankle+vec3f(fxPolar(-0.42+0.42*swing)*0.056,0.002*s);
        h=closest(h,stroke(ro,rd,anchor,knee,vec2f(0.030,0.019)));
        h=closest(h,stroke(ro,rd,knee,ankle,vec2f(0.020,0.011)));
        h=closest(h,stroke(ro,rd,ankle,toe,vec2f(0.015,0.012)));
        let shoulder=shoulders+vec3f(-0.014*swing,0,0.055*s);
        let elbow=shoulder+vec3f(fxPolar(-2.15-1.01*swing)*0.094,0.006*s);
        let hand=elbow+vec3f(fxPolar(-0.32-1.16*swing)*0.107,-0.021*s);
        h=closest(h,stroke(ro,rd,shoulders,shoulder,vec2f(0.029,0.023)));
        h=closest(h,stroke(ro,rd,shoulder,elbow,vec2f(0.022,0.016)));
        h=closest(h,stroke(ro,rd,elbow,hand,vec2f(0.017,0.012)));
        h=closest(h,stroke(ro,rd,hand,hand+vec3f(0.01,0.01,0),vec2f(0.017,0.014)));
    }
    return h;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(-0.31+0.21*sin(time*1.76));
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y-0.073,u.y)*1.09;
    let d=vec3f(v.x,rd.y,v.y);
    let cyan=vec3f(0.043,0.76,1.0);
    let purple=vec3f(0.67,0.12,0.96);
    let phase=time*7.94;
    let stride=0.036*sin(time*3.3);
    var color=fxFloor(ro,rd,vec3f(0.043,0.103,0.26),0.398);
    for(var j=0;j<5;j++){
        let age=1.0-f32(j)*0.25;
        let delta=vec3f(0.151+stride-0.396*age,0.012*sin(phase-3.0*age),0.107-0.238*age);
        let f=phase-3.47*age;
        let h=gait(o-delta,d,f);
        let strength=pow(1.0-age*0.82,1.4);
        let tint=mix(cyan,purple,age);
        let opacity=1.0-smoothstep(0.91,1.04,h.x);
        let rim=fxGlow(h.x-0.88,0.089);
        let highlight=0.38+0.18*cos(31.0*(h.y-dot(-o,d)))+0.16*pow(max(0.0,1.0-h.x),2.0);
        let flesh=tint*highlight+vec3f(0.21,0.47,0.67)*rim;
        let scan=0.87+0.13*sin(dot(o+d*h.y,vec3f(0,917.0,0))+time*17.0);
        color=mix(color,flesh*scan,opacity*strength)+tint*strength*rim*0.51;
        if j==4 {
            let neck=delta+vec3f(0.074,0.398+0.018*cos(f*2.0),0.02);
            var p=neck;
            for(var k=1;k<=36;k++){
                let u=f32(k)/36.0;
                let next=neck+vec3f(-0.516*u,0.121*u+0.036*u*sin(11.0*u-time*7.0),0.066*sin(4.0*u));
                let line=fxTrail(o,d,p,next);
                color+=vec3f(1.0,0.48,0.25)*0.71*(1.0-u)*fxGlow(line.x,0.009-0.006*u);
                p=next;
            }
        }
    }
    // Lingering footfalls mark the ground beneath the dash.
    if rd.y< -0.0001 {
        let floor=(o+d*(-ro.y*1.09/rd.y)).xz;
        for(var k=0;k<3;k++){
            let age=fract(time*0.842+f32(k)/3.0);
            let at=vec2f(0.17-0.56*age,0.11-0.25*age);
            let q=(floor-at)*vec2f(0.56,1.25);
            let shape=abs(length(q)-0.098*age);
            color+=mix(cyan,purple,age)*0.61*fxGlow(shape,0.0049)*sin(3.14159*age);
        }
    }
    for(var k=0;k<46;k++){
        let f=f32(k);
        let age=fract(time*1.67+0.618034*f);
        let seed=hash21(vec2f(f,7.83));
        let pos=vec3f(0.223-0.589*age,0.016+0.46*pow(seed,1.68),0.212*(hash21(vec2f(f,1.47))-0.5));
        let line=fxTrail(o,d,pos,pos+vec3f(0.117,0,0));
        let fade=sin(3.14159*age)*(1.0-line.y);
        color+=mix(cyan,purple,seed)*fxGlow(line.x,0.0018)*fade;
    }
    return color;
}
