// Each talon travels along a different bowed track. Its fading afterimage
// remains in place until heat has transferred to the landing scar.
fn claw(k: f32, u: f32, time: f32) -> vec3f {
    let top=vec3f(-0.30,0.617,0.092)+vec3f(0.088*k,0.045*k,-0.09*k);
    let end=vec3f(0.131+0.105*k,0.018,-0.081*k);
    let arch=vec3f(0.128+0.06*k,0.507,0.285-0.103*k);
    let flame=sin(3.141593*u)*vec3f(0.009*sin(u*23.0-time*7.0+k),0.0,0.019*sin(15.0*u+time*4.3+1.8*k));
    return mix(mix(top,arch,u),mix(arch,end,u),u)+flame;
}

fn effect(ro: vec3f, rd: vec3f, time:f32) -> vec3f {
    let tilt=fxRotate(-0.171);
    let side=tilt*ro.xz;
    let shot=tilt*rd.xz;
    let o=fxCenter+1.075*(vec3f(side.x,ro.y,side.y)-fxCenter);
    let d=vec3f(shot.x,rd.y,shot.y);
    let ember=vec3f(1.0,0.083,0.015);
    let hot=vec3f(1.0,0.71,0.16);
    let white=vec3f(0.91,0.92,0.73);
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    var color=fxFloor(ro,rd,vec3f(0.11,0.008,0.014),0.41);
    let floorPoint=(o+ground*d).xz;
    for(var lane=-1;lane<=1;lane++) {
        let k=f32(lane);
        let phase=fract(time*0.67-0.085*k+0.14);
        let progress=smoothstep(0.0,0.48,phase);
        let impact=phase-0.48;
        let fade=(1.0-smoothstep(0.57,1.0,phase))*smoothstep(0.0,0.04,phase);
        let head=claw(k,progress,time);
        let foot=claw(k,1.0,time);
        var start=claw(k,0.0,time);
        var nearest=vec3f(5.0,0.0,0.0);
        for(var j=1;j<=42;j++) {
            let u=f32(j)/42.0;
            let finish=claw(k,min(u,progress),time);
            let s=fxTrail(o,d,start,finish);
            if s.x<nearest.x {
                nearest=vec3f(s.x,(f32(j)-1.0+s.y)/42.0,s.z);
            }
            if u>=progress {break;}
            start=finish;
        }
        if nearest.x<0.19 {
            let v=nearest.y;
            let span=sin(3.14159*v);
            let wave=pow(max(0.0,span),0.81);
            let flicker=fbm3((o+d*nearest.z)*38.0+vec3f(0,-time*3.7,k));
            let w=(0.0032+wave*0.024)*(0.71+0.58*flicker);
            let width=w*(0.63+0.37*fade);
            let core=fxGlow(nearest.x,width*0.39);
            let rim=fxGlow(nearest.x-width*0.97,width*0.23);
            let flare=exp(-nearest.x*nearest.x/(width*width*6.0));
            color+=fade*(hot*core*1.41+ember*(rim+0.63*flare)+white*core*core*0.51);
            color+=ember*(1.0-fade)*fxGlow(nearest.x,width*0.085)*(1.0-phase)*smoothstep(0.0,0.36,phase);
        }
        let wake=0.5*exp(-5.5*fract(phase-0.53));
        var echo=1.0;
        var former=claw(k,0.0,time-0.33);
        for(var j=1;j<=19;j++) {
            let trail=claw(k,f32(j)/19.0,time-0.33);
            echo=min(echo,fxTrail(o,d,former,trail).x);
            former=trail;
        }
        color+=ember*wake*fxGlow(echo,0.0092);
        let prime=exp(-abs(fract(phase+0.5)-0.5)*18.0);
        color+=hot*0.57*prime*fxStar(claw(k,0.0,time)-o,d,0.0121);
        color+=white*fxStar(head-o,d,0.009)*smoothstep(0.04,0.19,phase)*(1.0-smoothstep(0.47,0.68,phase));
        if ground>0.0 {
            let delta=floorPoint-foot.xz;
            let scar=length(vec2f(delta.x+0.09*clamp(delta.y/0.19,0.0,1.0),
                                  delta.y-clamp(delta.y,0.0,0.19)));
            let contact=fract(impact);
            let crust=0.52+0.84*noise3(vec3f(floorPoint*69.0,2.13));
            color+=ember*fxGlow(scar,0.012)*exp(-2.6*contact)*crust;
            let spread=0.19*(1.0-exp(-6.0*contact));
            color+=hot*fxGlow(length(delta)-spread,0.004)*exp(-8.1*contact);
        }
        for(var j=0;j<48;j++) {
            let seed=vec2f(f32(j),k);
            let h=hash21(seed+3.9);
            let delay=select(0.04+0.54*hash21(seed+0.47),0.48+0.055*h,j>=34);
            let age=fract(phase-delay);
            let source=claw(k,smoothstep(0.0,0.48,delay),time-age/0.67);
            let sideSpeed=fxPolar(f32(j)*2.4+k)*(0.11+0.46*h);
            let speed=vec3f(sideSpeed.x,0.12+0.56*h,sideSpeed.y);
            let pos=source+speed*age-vec3f(0,1.1*age*age,0);
            if pos.y<0.0 {continue;}
            let tangent=speed-vec3f(0,2.2*age,0);
            let s=fxTrail(o,d,pos,pos-tangent*min(age,0.069));
            if s.x<0.032 {
                color+=mix(ember,hot,h)*fxGlow(s.x,0.0023)*exp(-age*2.8)*(1.0-0.8*s.y);
            }
        }
    }
    return color;
}
