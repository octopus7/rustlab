fn stepCenter(k:f32,t:f32)->vec3f{
    let u=k/25.0;
    let castPhase=fract(0.176*t+0.18);
    let age=fract(castPhase+1.26-0.54*u);
    let rise=smoothstep(0.0,0.14,age)*(1.0-smoothstep(0.73,0.99,age));
    let theta=0.37*k+0.32*t+0.84*(1.0-rise);
    let xz=fxPolar(theta)*(0.218+0.131*(1.0-rise));
    return vec3f(xz.x,0.058+0.0227*k-0.074*(1.0-rise),xz.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let t=time;
    var col=fxFloor(ro,rd,vec3f(0.073,0.13,0.21),0.36);
    var depth=6.0;
    let gold=vec3f(1.0,0.68,0.19);
    let aqua=vec3f(0.13,0.71,1.0);
    let sun=normalize(vec3f(-0.61,0.81,0.49));
    for(var j=0;j<26;j++){
        let k=f32(j);
        let u=k/25.0;
        let age=fract(0.176*t+1.44-0.54*u);
        let rise=smoothstep(0.0,0.14,age)*(1.0-smoothstep(0.73,0.99,age));
        if rise<0.015 {continue;}
        let at=stepCenter(k,t);
        let spin=fxRotate(-atan2(at.z,at.x));
        let tilt=fxRotate(1.21*(1.0-rise));
        let delta=ro-at;
        let p=vec3f(spin*delta.xz,delta.y).xzy;
        let q=vec3f(spin*rd.xz,rd.y).xzy;
        let a=vec3f(tilt*p.xy,p.z);
        let b=vec3f(tilt*q.xy,q.z);
        let size=vec3f(0.124,0.013,0.034)*rise;
        let hit=boxRange(a,b,-size,size);
        if hit.x<hit.y && hit.x<depth {
            depth=hit.x;
            let local=a+depth*b;
            let v=local/size;
            let side=abs(v);
            let n0=select(select(vec3f(0,0,sign(v.z)),vec3f(0,sign(v.y),0),side.y>side.z),
                vec3f(sign(v.x),0,0),side.x>max(side.y,side.z));
            let n1=vec3f(transpose(tilt)*n0.xy,n0.z);
            let n=vec3f(transpose(spin)*n1.xz,n1.y).xzy;
            let rough=fbm3(local*vec3f(38,112,61)+vec3f(k,2,3));
            let grit=noise3(local*231.0);
            let stone=mix(vec3f(0.16,0.17,0.24),vec3f(0.42,0.48,0.57),rough);
            col=stone*(0.41+0.69*max(0.0,dot(sun,n)))*(0.73+0.41*grit);
            let rim=min(1.0-side.x,1.0-side.z);
            let line=select(fxGlow(v.y,0.164),fxGlow(rim-0.12,0.061),side.y>0.997);
            let phase=pow(0.5+0.5*cos(t*3.1-0.53*k),4.0);
            col+=mix(aqua,gold,phase)*line*(0.43+0.72*phase);
            if side.y>0.997 {
                let rune=abs(abs(v.x)*2.7+abs(v.z)-0.46);
                col+=gold*fxGlow(rune,0.093);
            }
        }
        let lamp=at+vec3f(0.121*rise*normalize(at.xz),0.021*rise).xzy;
        if dot(lamp-ro,rd)<depth && j%3==0 {
            col+=gold*fxStar(lamp-ro,rd,0.0032)*rise;
        }
    }
    let phase=fract(0.176*t+0.18);
    let k=clamp(phase/0.61,0.0,1.0)*25.0;
    let fade=smoothstep(0.0,0.07,phase)*(1.0-smoothstep(0.69,0.87,phase));
    var prev=vec3f(0);
    var trail=vec3f(0);
    for(var i=0;i<=87;i++){
        let f=f32(i)/87.0;
        let level=max(0.0,k-12.0*f);
        let p=stepCenter(level,t)+vec3f(0,0.067+0.017*sin(4.4*t-level),0);
        if i==0 && dot(p-ro,rd)<depth {
            col+=gold*fxStar(p-ro,rd,0.018)*fade;
        }
        if i>0 && level>0.0 {
            let leg=fxTrail(ro,rd,prev,p);
            if leg.z<depth {
                trail=max(trail,mix(gold,aqua,f)*fxGlow(leg.x,0.0038)*(1.0-f)*fade);
            }
        }
        prev=p;
    }
    for(var j=0;j<49;j++){
        let k0=f32(j);
        let f=fract(time*0.246+hash21(vec2f(88,k0)));
        let xz=fxPolar(k0*2.41+f*6.6)*(0.029+0.048*hash21(vec2f(k0,29)));
        let at=vec3f(xz.x,0.018+0.652*f,xz.y);
        if dot(at-ro,rd)<depth {
            let hit=fxTrail(ro,rd,at-vec3f(0,0.021,0),at);
            col+=aqua*fxGlow(hit.x,0.0019)*hit.y*sin(3.14159*f);
        }
    }
    return col+trail;
}
