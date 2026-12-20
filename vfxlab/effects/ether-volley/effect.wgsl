// The outgoing and returning paths are two halves of a spherical petal.
// Every trail samples previous positions rather than extrapolating a tangent.
fn volley(u:f32,k:f32,t:f32)->vec3f {
    let f=clamp(u,0.0,1.0);
    let angle=k*fxTau/7.0+0.405*t+0.52*sin(t*0.41);
    let theta=angle+0.58*(f-0.5)+0.24*sin(f*fxTau);
    let radius=sin(f*fxTau*0.5)*(0.342+0.016*sin(angle*2.0+t));
    let depth=sin(f*fxTau+angle)*radius*0.74;
    let p=fxPolar(theta)*radius;
    return vec3f(p,depth);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=ro-fxCenter;
    let flip=fxRotate(0.14+0.53*sin(time*0.72));
    let o=vec3f(r.x,flip*r.yz);
    let d=vec3f(rd.x,flip*rd.yz);
    let teal=vec3f(0.036,1,0.69);
    let iris=vec3f(0.63,0.178,1);
    let pearl=vec3f(0.72,0.91,1);
    let dist=fxRay(o,d);
    let pulse=pow(0.5+0.5*cos(time*fxTau*1.34),5.0);
    var c=studio(rd)+iris*exp(-15.0*dist*dist)*0.083;
    for(var i=0;i<7;i++) {
        let k=f32(i);
        for(var j=0;j<3;j++) {
            let id=f32(j);
            let age=fract(time*0.446+id/3.0);
            let base=volley(age,k,time);
            let t=select(iris,teal,j!=1);
            let tint=mix(t,pearl,smoothstep(0.71,0.97,age));
            let radius=0.0095+0.006*sin(age*fxTau*0.5);
            let beam=fxRay(base-o,d);
            let weight=smoothstep(0.0,0.126,age)*(1-smoothstep(0.875,1.0,age));
            let hit=fxBall(o-base,d,radius);
            if hit.x<hit.y {
                let n=normalize(o+d*hit.x-base);
                let v=pow(max(0.0,dot(n,normalize(vec3f(-0.5,0.9,0.84)))),16.0);
                let glow=1.0-clamp(-dot(d,n),0,1);
                c+=weight*(tint*(0.4+1.6*glow*glow)+vec3f(1.25)*v);
            }
            c+=weight*(tint*fxGlow(beam-radius,0.0034)*0.67+pearl*fxStar(base-o,d,0.0036)*0.83);
            var prev=base;
            var tracer=0.0;
            for(var s=1;s<=20;s++) {
                let z=f32(s)/20.0;
                let ageAt=age-z*0.244;
                let next=volley(ageAt,k,time-z*0.5471);
                let seg=fxTrail(o,d,prev,next);
                let f=z-(1.0-seg.y)/20;
                let w=mix(0.0038,0.0012,f);
                let power=(1.0-f)*smoothstep(-0.023,0.053,ageAt);
                tracer=max(tracer,power*fxGlow(seg.x,w));
                prev=next;
            }
            c+=tint*tracer*(1.0-smoothstep(0.9,1.0,age))*0.96;
        }
    }
    let core=fxBall(o,d,0.047);
    if core.x<core.y {
        let n=normalize(o+d*core.x);
        let a=fxFold(fxRotate(time*2.6)*n.xy,7.0);
        let facet=1.0-smoothstep(0.06,0.114,abs(a.y));
        c=fxBrass(n,d,vec3f(0.49,0.28,0.86))+teal*facet*0.33;
    }
    c+=pearl*(0.32+0.42*pulse)*fxStar(o,d,0.009);
    c+=teal*fxGlow(dist-0.047,0.0038)*0.83;
    return c;
}
