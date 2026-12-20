// The guard occupies a stack of wind-cut notches. Impacts spin around the
// same normal as the blades, then scatter tangentially on contact.
fn mark(k:f32)->vec3f {
    let q=fxPolar(k*2.3999+0.3)*(0.16+0.094*hash21(vec2f(k,0.71)));
    return vec3f(q,0.044);
}

fn sail(point:vec2f,layer:f32,t:f32)->vec3f {
    let r=length(point);
    let disk=fxRotate(1.68*t+3.89*r+0.034*layer)*point;
    let q=fxFold(disk,9.0);
    let u=clamp((r-0.041)/0.29,0.0,1.0);
    let span=0.31*r*sin(3.14159*u);
    let twist=0.031*u*sin(5.2*t+q.z*0.68);
    let distance=abs(q.y+twist)-span;
    let gloss=(1.0-smoothstep(-0.002,0.004,distance));
    let edges=fxGlow(distance,0.0024)+0.34*fxGlow(distance+0.015,0.0020);
    let line=0.5+0.5*cos((q.y-0.028*u)*436.0);
    let body=vec3f(0.043,0.65,0.65)*gloss*(0.078+0.071*line);
    let tint=mix(vec3f(0.03,0.46,0.62),vec3f(0.28,0.98,0.83),u);
    let fade=(1.0-smoothstep(0.319,0.334,r))*smoothstep(0.041,0.07,r);
    return fade*(body+0.35*tint*edges);
}

fn barrier(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let tilt=fxRotate(-0.54+0.24*cos(time*1.26));
    let eye=ro-fxCenter;
    let v=tilt*eye.xz;
    let w=tilt*rd.xz;
    let o=vec3f(v.x,eye.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    var col=fxFloor(ro,rd,vec3f(0.022,0.127,0.144),0.35);
    for(var j=0;j<7;j++){
        let layer=f32(j)-3.0;
        let t=fxPlane(o,d,vec3f(0,0,1),layer*0.012);
        if t<=0.0 {continue;}
        let point=(o+d*t).xy;
        let r=length(point);
        if r>0.41 {continue;}
        col+=sail(point,layer,time)*(1.0-0.22*abs(layer));
        if j==3 {
            let outer=fxGlow(r-0.338,0.0021)+0.39*fxGlow(r-0.355,0.0016);
            let hub=fxGlow(r-0.053,0.0033)+fxGlow(r-0.037,0.0018);
            col+=vec3f(0.18,0.89,0.75)*(outer*0.69+hub);
            for(var i=0;i<6;i++){
                let k=f32(i);
                let age=fract(time*0.64+k/6.0)-0.44;
                if age<0.0 {continue;}
                let ripple=length(point-mark(k).xy)-0.44*age;
                col+=vec3f(1.0,0.59,0.16)*fxGlow(ripple,0.004)*exp(-age*8.0);
            }
        }
    }
    col+=vec3f(0.91,0.91,0.61)*fxStar(-o,d,0.012);
    for(var i=0;i<6;i++) {
        let k=f32(i);
        let age=fract(time*0.64+k/6.0)-0.44;
        let hit=mark(k);
        let travel=vec3f(0.12*cos(k*4.0),0.12*sin(k*4.0),0.79);
        let a=hit-travel*min(age,0.0);
        let b=hit-travel*min(age-0.18,0.0);
        let line=fxTrail(o,d,a,b);
        let fade=smoothstep(-0.44,-0.34,age)*(1.0-smoothstep(0.01,0.19,age));
        col+=vec3f(1.0,0.19,0.028)*fxGlow(line.x,0.0051)*(1.0-0.9*line.y)*fade;
        col+=vec3f(1.0,0.64,0.13)*fxStar(a-o,d,0.0065)*fade;
        if age>0 {
            for(var j=0;j<16;j++){
                let seed=f32(j)+k*13.7;
                let tangent=fxPolar(seed*2.321)*0.41;
                let normal=0.66*hash21(vec2f(seed,4.4));
                let flight=vec3f(tangent,normal)-vec3f(0,age*0.94,0);
                let pos=hit+flight*age;
                let streak=fxTrail(o,d,pos,pos-(flight-vec3f(0,age*0.94,0))*0.052);
                col+=vec3f(1,0.41,0.11)*exp(-5.9*age)*fxGlow(streak.x,0.0021)*(1.0-0.67*streak.y);
            }
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=dpdx(rd)*0.26;
    let dy=dpdy(rd)*0.26;
    return (barrier(ro,normalize(rd+dx+dy),time)+barrier(ro,normalize(rd-dx),time)
        +barrier(ro,normalize(rd-dy),time))/3.0;
}
