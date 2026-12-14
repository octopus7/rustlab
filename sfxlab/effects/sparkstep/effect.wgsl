fn skipPoint(index:f32)->vec3f {
    let angle=fxTau*index*0.375+0.43;
    let r=0.222+0.07*sin(index*0.5*fxTau);
    return vec3f(r*cos(angle),0.057*cos(angle*2.0),r*sin(angle));
}

fn jump(clock:f32)->vec3f {
    let t=fract(clock);
    let a=skipPoint(floor(clock));
    let b=skipPoint(floor(clock)+1.0);
    return mix(a,b,t)+vec3f(0,t*(1.0-t)*0.645,0);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let clock=time*1.675;
    let o=ro-fxCenter+vec3f(0,0.063,0);
    let mint=vec3f(0.18,1.0,0.83);
    let lilac=vec3f(0.46,0.29,1.0);
    let gold=vec3f(1.0,0.72,0.16);
    let here=jump(clock);
    let r=fxRay(here-o,rd);
    var c=studio(rd)+mint*fxGlow(r,0.023)+vec3f(0.89,1,0.94)*fxStar(here-o,rd,0.009);
    for(var j=0;j<3;j++){
        let s=f32(j)-1.0;
        var prior=here;
        var glow=0.0;
        for(var i=1;i<=48;i++){
            let f=f32(i)/48.0;
            let twirl=fxPolar(f*18.0+clock*4.1)*s*0.025*sin(f*3.14159);
            let next=jump(clock-f*1.71)+vec3f(twirl.x,twirl.y,twirl.x*0.35);
            let beam=fxTrail(o,rd,prior,next);
            let weight=1.0-f+(1.0-beam.y)/48.0;
            glow=max(glow,weight*fxGlow(beam.x,0.0013+0.0034*weight*(1.0-0.71*abs(s))));
            prior=next;
        }
        c+=mix(mint,lilac,abs(s))*glow*0.85;
    }
    for(var i=0;i<8;i++){
        let f=f32(i);
        let p=skipPoint(f);
        let age=fract((clock-f)/8.0)*8.0;
        let glow=0.22+0.78*exp(-3.3*age);
        let q=p-o;
        let disc=fxPlane(o-p,rd,vec3f(0,1,0),0.0);
        if disc>0 {
            let radius=length((o+rd*disc-p).xz);
            c+=lilac*fxGlow(radius-0.016-0.049*min(age,1.0),0.0026)*exp(-3.2*age);
        }
        c+=gold*fxStar(q,rd,0.006)*glow+mint*fxGlow(fxRay(q,rd),0.012)*glow;
        if age<1.4 {
            for(var k=0;k<27;k++){
                let id=f32(k);
                let seed=hash21(vec2f(id,f));
                let axis=fxPolar(2.39996*id+f)*(0.09+seed*0.083);
                let pos=p+vec3f(axis.x,0.399*seed-0.312*age,axis.y)*age;
                let tail=pos-vec3f(axis.x,0.399*seed-0.624*age,axis.y)*0.055;
                let spark=fxTrail(o,rd,pos,tail);
                let fade=(1.0-smoothstep(0.17,1.12,age))*smoothstep(-0.17,-0.04,pos.y);
                c+=mix(gold,mint,seed)*fade*fxGlow(spark.x,0.0029)*(1.0-0.72*spark.y);
            }
        }
    }
    return c;
}
