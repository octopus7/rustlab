fn branch(f:f32,u:f32,t:f32)->vec3f{
    let tier=floor(f/6.0);
    let parent=floor(f/3.0);
    let crown=0.494+0.105*tier/3.0+0.048*sin(f*3.2);
    let h=0.082+u*(crown-0.082);
    let angle=parent*2.39996+0.44*sin(f*1.72);
    let split=smoothstep(0.37+0.079*tier,0.98,u);
    let wire=fxPolar(f*fxTau/24.0+5.83*u)*0.041;
    let fan=fxPolar(angle+0.27*cos(u*5.87+parent))*(0.292-0.042*tier);
    let swell=0.83+0.15*sin(t*1.94+0.67*parent);
    let support=vec2f(0.046*sin(9.3*u),0.028*cos(8.1*u));
    let v=mix(wire,fan*swell,split)+support;
    return vec3f(v.x,h-0.043*split*(3.0-tier),v.y);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let spin=fxRotate(0.39*time);
    let q=spin*ro.xz;
    let v=spin*rd.xz;
    let o=vec3f(q.x,ro.y,q.y);
    let d=vec3f(v.x,rd.y,v.y);
    let copper=vec3f(0.96,0.348,0.079);
    let gold=vec3f(1.0,0.712,0.132);
    let jade=vec3f(0.04,0.759,0.575);
    var col=fxFloor(ro,rd,copper*0.176,0.296);
    var depth=9.0;
    let domain=boxRange(o,d,vec3f(-0.244,0,-0.244),vec3f(0.244,0.137,0.244));
    var t=domain.x;
    for(var j=0;j<61 && t<domain.y;j++){
        let p=o+t*d;
        let r=length(p.xz);
        let side=max(r-0.147-0.53*p.y,abs(p.y-0.049)-0.043);
        let rim=length(vec2f(r-0.202,p.y-0.094))-0.011;
        let dist=min(side,rim);
        if dist<0.00047 {
            depth=t;
            let n=normalize(vec3f(p.x,0.064,p.z));
            let hammered=noise3(p*98.7);
            let cuts=abs(abs(p.y-0.047)-0.026);
            col=fxBrass(n,d,copper)*(0.69+0.52*hammered);
            col+=gold*fxGlow(cuts,0.0032);
            if rim<side {col=fxBrass(n,d,gold)+gold*0.29;}
            if p.y>0.091 && r<0.191 {col=vec3f(0.157,0.072,0.062)+copper*hammered*0.47;}
            break;
        }
        t+=0.78*dist;
    }
    for(var i=0;i<24;i++){
        let f=f32(i);
        let phase=fract(0.541*time+0.123*f);
        var prev=branch(f,0.0,time);
        for(var j=1;j<=16;j++){
            let u=f32(j)/16.0;
            let point=branch(f,u,time);
            let path=fxTrail(o,d,prev,point);
            let r=0.0093-0.0048*u;
            if path.x<r {
                let hit=path.z-sqrt(max(0.0,r*r-path.x*path.x));
                if hit<depth {
                    depth=hit;
                    let n=normalize(o+hit*d-mix(prev,point,path.y));
                    let current=fxGlow((f32(j)-1.0+path.y)/16.0-phase,0.077);
                    col=fxBrass(n,d,copper)+gold*current+copper*0.24;
                }
            }
            prev=point;
        }
        let pulse=0.5+0.5*cos(2.73*time+f*1.82);
        let radius=0.016+0.024*pulse;
        let gem=fxBall(o-prev,d,radius);
        if gem.x<gem.y && gem.x<depth {
            depth=gem.x;
            let n=normalize(o+depth*d-prev);
            let tint=mix(jade,vec3f(0.071,0.441,0.941),0.5+0.5*sin(f*4.78));
            col=fxBrass(n,d,tint)+tint*(0.12+0.31*pulse);
            col+=vec3f(0.91)*pow(max(0.0,dot(n,normalize(vec3f(-0.31,0.719,0.48)))),27.0);
        }
        if dot(prev-o,d)<depth+radius+0.006 {
            col+=jade*0.144*fxGlow(fxRay(prev-o,d),radius*0.91);
        }
    }
    for(var j=0;j<52;j++){
        let f=f32(j);
        let age=fract(f*0.61803+0.31*time);
        let q0=fxPolar(2.733*f+age*1.6)*(0.157+0.182*age);
        let point=vec3f(q0.x,0.11+age*0.526,q0.y)-o;
        if dot(point,d)<depth {col+=gold*fxStar(point,d,0.0022)*sin(age*3.14);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
