// A rotating guard catches each arc on a curved surface. Every impact
// deposits its charge into the ward, then decays before the next swipe.
fn claw(h:f32,lane:f32,t:f32)->vec3f {
    let a=h-0.5;
    let span=0.75-0.052*abs(lane);
    let q=fxRotate(0.67+0.17*sin(t))*vec2f(0.117*lane+0.48*a*a,-span*a);
    return vec3f(q.x-0.04,q.y,0.082-0.34*a*a+0.057*lane);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let eye=ro-fxCenter;
    let turn=fxRotate(-0.17+0.43*cos(0.78*time));
    let a=turn*eye.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,eye.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let phase=time*0.68+0.018;
    let sweep=fract(phase);
    let tint=vec3f(0.47,0.06,0.86);
    let flare=vec3f(1.0,0.128,0.044);
    let heat=0.68+0.23*cos(fxTau*(sweep-0.34));
    var col=fxFloor(ro,rd,vec3f(0.22,0.043,0.11)*heat,0.35);
    let facing=normalize(vec3f(0.14,-0.3,1));
    let origin=vec3f(0,0,-0.088);
    for(var n=0;n<2;n++){
        let t=fxPlane(o-origin,d,facing,-0.082*f32(n));
        if t>0.0 {
            let p=o+d*t-origin;
            let basis=normalize(cross(vec3f(0,1,0),facing));
            let q=vec2f(dot(p,basis),dot(p,cross(facing,basis)));
            let r=length(q);
            let sector=fxFold(fxRotate(time*0.81)*q,6.0);
            let outline=abs(sector.x-(0.284+0.025*f32(n)));
            let star=fxGlow(abs(sector.x-0.162),0.002)*smoothstep(0.05,0.19,r);
            let sigil=fxGlow(outline,0.0027)+fxGlow(outline-0.017,0.0012)*0.47;
            let broken=smoothstep(0.009,0.053,abs(sector.y));
            let ripple=fxGlow(r-0.36*sweep,0.011)*(1.0-sweep);
            col+=tint*(0.56*sigil*broken+0.15*star+0.12*(1.0-smoothstep(0.27,0.28,r))+ripple)*heat;
        }
    }
    for(var j=0;j<3;j++) {
        let lane=f32(j)-1.0;
        let age=fract(phase-0.043*lane);
        let head=smoothstep(0.0,0.42,age);
        let buildup=smoothstep(0.71,0.965,age)*(1.0-smoothstep(0.965,1.0,age));
        let root=claw(0.0,lane,time);
        let spark=fxStar(root-o,d,0.008+0.004*buildup);
        col+=vec3f(0.85,0.48,0.95)*buildup*spark;
        var ladder=root;
        for(var i=1;i<=13;i++){
            let fraction=f32(i)/13.0;
            let pitch=0.044*sin(3.14159*fraction);
            let hop=claw(fraction,lane,time)+pitch*vec3f(sin(time*30+fraction*41),0,cos(fraction*32));
            let wire=fxTrail(o,d,ladder,hop);
            col+=vec3f(0.32,0.19,0.89)*buildup*fxGlow(wire.x,0.0021);
            ladder=hop;
        }
        let gain=smoothstep(0,0.062,age)*(1.0-smoothstep(0.57,1.0,age));
        var start=claw(0.0,lane,time);
        var arc=start;
        var major=1.0;
        var minor=1.0;
        var param=0.0;
        for(var k=1;k<=38;k++){
            let u=head*f32(k)/38.0;
            let pos=claw(u,lane,time);
            let segment=fxTrail(o,d,start,pos);
            if segment.x<major {
                major=segment.x;
                param=u+(segment.y-1.0)*head/38.0;
            }
            let rough=vec3f(noise3(vec3f(0.17,lane*8.0+u*39.3,time*6.0)),
                            noise3(vec3f(u*47.5,time*5.0,lane*15.6)),0.5)-0.5;
            let point=pos+rough*(0.16*sin(3.14159*u));
            minor=min(minor,fxTrail(o,d,arc,point).x);
            arc=point;
            start=pos;
        }
        let taper=pow(max(0.0,sin(3.14159*param)),0.72);
        let w=0.0014+0.012*taper*gain;
        col+=flare*gain*(0.84*fxGlow(major,w*1.81)+0.74*fxGlow(minor,0.0024));
        col+=vec3f(1.0,0.64,0.22)*fxGlow(major,w*0.57)*taper*gain*1.7;
        col+=vec3f(1.0,0.78,0.46)*fxStar(start-o,d,0.008)*gain*(1.0-smoothstep(0.31,0.5,age));
        for(var i=0;i<27;i++){
            let f=f32(i)+lane*27.0;
            let seed=hash21(vec2f(f,7.2));
            let progress=age-0.08-seed*0.25;
            if progress<0 || progress>0.56 {continue;}
            let src=claw(smoothstep(0,0.42,age-progress),lane,time);
            let speed=vec3f(cos(2.4*f)*0.46,0.41*sin(f*3.12)+0.24,0.64*hash21(vec2f(f,3.8)));
            let tip=src+speed*progress-vec3f(0,0.81*progress*progress,0);
            let tail=tip-0.067*(speed-vec3f(0,1.62*progress,0));
            let ray=fxTrail(o,d,tip,tail);
            let fade=(1.0-smoothstep(0.04,0.56,progress))*(1.0-ray.y);
            col+=vec3f(1.0,0.43+0.42*seed,0.15)*fxGlow(ray.x,0.0022)*fade;
        }
    }
    return col;
}
