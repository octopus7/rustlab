// Dual five-sided rings and pole caps make an exact icosahedron. Each face
// departs along its own radial axis and spins about a preserved edge tangent.
fn vertex(k: i32, upper: bool) -> vec3f {
    let theta=fxTau*(f32(k)+select(0.5,0.0,upper))/5.0;
    let pair=fxPolar(theta)*(2.0/sqrt(5.0));
    return vec3f(pair.x,select(-1.0,1.0,upper)/sqrt(5.0),pair.y);
}

fn unravel(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let rot=fxRotate(time*0.40);
    let roll=fxRotate(0.31*sin(time*1.26));
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(roll*vec2f(a.x,ro.y-0.308),a.y);
    let d=vec3f(roll*vec2f(b.x,rd.y),b.y);
    let phase=fract(time/3.61);
    let blast=smoothstep(0.24,0.69,phase)*(1.0-smoothstep(0.71,1.0,phase));
    let ice=vec3f(0.31,0.73,1.0);
    let plum=vec3f(0.60,0.13,1.0);
    let golden=vec3f(1.0,0.69,0.29);
    var env=fxFloor(ro,rd,mix(plum,ice,blast)*0.16,0.36);
    var bright=vec3f(0);
    var alpha=1.0;
    var nearest=6.0;
    var faceColor=vec3f(0);
    var faceWeight=0.0;
    for(var j=0;j<20;j++){
        let k=j%5;
        let top=j<10;
        var A=vertex(k,top);
        var B=vertex(k+1,top);
        var C=vec3f(0,select(-1.0,1.0,top),0);
        if j%10>=5 {C=vertex(k+select(1,0,top),!top);}
        let dir=normalize(A+B+C);
        let axis=normalize(B-A);
        let tangent=cross(dir,axis);
        let seed=hash21(vec2f(12.57,f32(j)));
        let split=smoothstep(0.24+0.16*seed,0.66+0.12*seed,phase);
        let fall=1.0-smoothstep(0.73,0.91,phase);
        let amount=split*fall;
        let angle=amount*(2.17+seed*3.83);
        let v=cos(angle)*tangent+sin(angle)*dir;
        let n=normalize(cross(axis,v));
        let center=dir*(0.186+amount*(0.119+0.071*seed))+axis*(amount*(seed-0.5)*0.11);
        let depth=fxPlane(o,d,n,dot(n,center));
        if depth<=0.0 || depth>4.0 {continue;}
        let p=o+d*depth-center;
        let uv=vec2f(dot(p,axis),dot(p,v)*sign(dot(C,tangent)));
        let radius=0.140*(1.0-0.35*amount);
        let edge=max(-0.5*radius-uv.y,0.866025*abs(uv.x)+0.50*uv.y-0.5*radius);
        if edge>0.0 {continue;}
        let normal=select(n,-n,dot(n,d)>0.0);
        let refl=reflect(d,normal);
        let trim=fxGlow(edge+0.004,0.0022);
        let symbol=abs(abs(uv.x)+abs(uv.y)*0.72-radius*0.22);
        let etched=fxGlow(symbol,0.0018);
        let shine=pow(max(0.0,dot(refl,normalize(vec3f(0.4,0.82,0.3)))),9.0);
        let grain=noise3(vec3f(uv*34.0,seed*3.0));
        let rim=pow(1.0-abs(dot(n,d)),2.0);
        let shell=mix(plum*0.40,ice*0.67,0.5+0.5*refl.y)*(0.66+grain*0.55)
                 +ice*(shine+rim*0.44)+mix(plum,golden,amount)*trim+ice*etched*0.54;
        let weight=0.81-0.31*amount;
        if depth<nearest {
            faceColor=shell;
            nearest=depth;
            faceWeight=weight;
        }
        alpha*=1.0-weight;
        bright+=shell*0.31;
    }
    let core=fxRay(-o,d);
    let leak=0.5+0.5*sin(7.0*time);
    let centre=fxGlow(core,0.054+0.054*blast)*(0.36+0.26*leak);
    var magic=plum*centre + vec3f(1.0,0.77,0.45)*fxStar(-o,d,0.013+0.009*blast);
    for(var j=0;j<71;j++){
        let k=f32(j);
        let velocity=hash21(vec2f(127.0,k));
        let y=1.0-2.0*(k+0.5)/71.0;
        let pair=fxPolar(k*2.39996)*sqrt(1.0-y*y);
        let direction=vec3f(pair.x,y,pair.y);
        let lengthNow=0.11+blast*(0.18+velocity*0.15);
        let endpoint=direction*lengthNow;
        let s=fxTrail(o,d,endpoint,endpoint-direction*(0.019+0.076*blast));
        if s.x<0.037 {
            magic+=mix(ice,golden,velocity)*fxGlow(s.x,0.0026)*(1.0-s.y)*blast;
        }
    }
    let atten=select(1.0,1.0-faceWeight,nearest<dot(-o,d));
    env+=bright*0.42+magic*atten;
    env=mix(env,faceColor+magic*alpha,faceWeight);
    // A shock front travels out in the tilted equatorial plane.
    let wave=fxPlane(o,d,vec3f(0.1,1.0,-0.31),0.0);
    if wave>0.0 && wave<nearest {
        let q=o+d*wave;
        let light=0.53+0.44*sin(atan2(q.z,q.x)*6.0-time*6.31);
        env+=golden*pow(blast,2.0)*fxGlow(length(q)-0.419*blast,0.0028)*light;
    }
    return env;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (unravel(ro, normalize(rd + diagonal), time)
                + unravel(ro, normalize(rd - diagonal), time));
}
