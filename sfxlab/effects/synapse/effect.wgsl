fn cerebrum(p:vec3f,t:f32)->f32{
    let v=vec3f(abs(p.x)-0.125,p.y-0.017,p.z);
    let q=v*vec3f(1.57,1.24,0.738);
    let lobe=length(q)-0.247+0.051*exp(-99.0*abs(p.x));
    let stalk=fxRod(p,vec3f(0,-0.141,-0.152),vec3f(0,-0.298,-0.106))-0.035;
    let cerebellum=length((p-vec3f(0,-0.133,-0.169))*vec3f(0.67,1.21,1.0))-0.115;
    let folds=abs(noise3(v*18.0+vec3f(0.381,0.0,0.0))-0.533);
    let shape=min(lobe+0.015*(1.0-smoothstep(0.0,0.147,folds)),min(stalk,cerebellum));
    return shape*0.39;
}
fn thought(k:f32,t:f32)->vec3f{
    let a=k*2.39996+t*0.23;
    let v=vec3f(cos(a),sin(a),sin(k*11.9+0.11*t));
    let p=normalize(v)*vec3f(0.172,0.215,0.342);
    return vec3f((0.127+p.x)*select(-1.0,1.0,sin(k*7.72)<0.0),p.y+0.018,p.z);
}
fn neuronRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let night=vec3f(0.105,0.032,0.312);
    let cobalt=vec3f(0.098,0.531,1.0);
    let rose=vec3f(1.0,0.144,0.529);
    let mint=vec3f(0.302,1.0,0.88);
    let yaw=fxRotate(0.427*t-0.229);
    let lift=fxRotate(-0.056);
    let rel=ro-fxCenter-vec3f(0,0.034+0.026*sin(2.1*t),0);
    let a=vec3f(yaw*rel.xz,rel.y).xzy;
    let b=vec3f(yaw*rd.xz,rd.y).xzy;
    let o=vec3f(a.x,lift*a.yz);
    let d=vec3f(b.x,lift*b.yz);
    var c=fxFloor(ro,rd,night*0.92,0.378);
    let bounds=fxBall(o,d,0.423);
    var s=bounds.x;
    var depth=4.0;
    var aura=0.0;
    for(var j=0;j<105;j++){
        if s>bounds.y{break;}
        let q=o+d*s;
        let hit=cerebrum(q,t);
        aura=max(aura,exp(-88.0*hit));
        if hit<0.00031 {
            let e=vec2f(0.00161,0.0);
            let n=normalize(vec3f(
                cerebrum(q+e.xyy,t)-cerebrum(q-e.xyy,t),
                cerebrum(q+e.yxy,t)-cerebrum(q-e.yxy,t),
                cerebrum(q+e.yyx,t)-cerebrum(q-e.yyx,t)));
            let fres=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.57+dot(n,normalize(vec3f(0.381,1.0,0.732)))*0.41;
            let side=mix(rose,cobalt,smoothstep(-0.041,0.041,q.x));
            let f=noise3(vec3f(abs(q.x)-0.125,q.y-0.017,q.z)*18.0+vec3f(0.381,0.0,0.0));
            let vein=fxGlow(f-0.533,0.034);
            let pulse=pow(0.5+0.5*sin(23.0*q.z+11.0*q.x-t*5.74),6.0);
            c=night*0.71+side*(fres*0.52+light*0.39);
            c+=side*vein*(0.232+0.64*pulse)+mint*pulse*0.076;
            depth=s;
            break;
        }
        s+=hit;
    }
    c+=night*0.42*aura;
    for(var i=0;i<48;i++){
        let k=f32(i);
        let x=thought(k,t);
        let y=thought(k+2.0,t);
        let r=fxTrail(o,d,x,y);
        let attenuation=0.141+0.859*smoothstep(-0.062,0.038,depth-r.z);
        let pulse=pow(0.5+0.5*cos(t*7.0-k*4.82),3.0);
        let signal=fract(1.93*t+0.573*k);
        let tint=mix(cobalt,rose,smoothstep(-0.031,0.031,x.x));
        let base=(0.092+0.39*pulse)*attenuation;
        c+=tint*base*fxGlow(r.x,0.00153);
        c+=mint*attenuation*fxGlow(fxRay(mix(x,y,signal)-o,d),0.0032)*pulse;
        let w=x-o;
        let visibility=0.17+0.83*smoothstep(-0.061,0.041,depth-dot(w,d));
        c+=tint*fxStar(w,d,0.0049+0.0029*pulse)*visibility*(0.41+0.59*pulse);
    }
    for(var i=0;i<44;i++){
        let k=f32(i);
        let f=fract(0.193*t+0.743*k);
        let a0=k*3.117+t*0.526;
        let p=vec3f(fxPolar(a0)*(0.211+0.189*sin(3.14*f)),0.632*f-0.39).xzy-o;
        if dot(p,d)<depth{c+=mix(rose,cobalt,0.5+0.49*sin(a0))*fxGlow(fxRay(p,d),0.003)*sin(3.14*f);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(neuronRay(ro, normalize(rd+offset), time) + neuronRay(ro, normalize(rd-offset), time));
}
