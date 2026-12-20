// The three parts of each beat (flight, impact and dissipating shockwave)
// use the same elapsed age and landing point, including during wraparound.
fn meteor(phase: f32, seed: f32, angle: f32, end: vec2f) -> vec3f {
    let q = 1.0 - phase;
    let position = end*(1.0-0.74*q) + fxPolar(angle+q*0.8)*q*0.318 + vec2f(-0.106,0.0)*q;
    return vec3f(position.x,0.022 + (0.54+0.127*seed)*(1.0-phase*phase),position.y);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    var color = fxFloor(ro,rd,vec3f(0.02,0.064,0.146),0.40);
    let floorDepth = fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let tile = (ro+rd*floorDepth).xz;
    let sand = 0.56+0.68*noise3(vec3f(tile*67.0,0))*noise3(vec3f(tile*160.0,0));
    let blue=vec3f(0.12,0.45,1.0);
    let gold=vec3f(1.0,0.47,0.15);
    for(var i=0;i<6;i++){
        let seed=hash21(vec2f(1.8,f32(i)));
        let angle=f32(i)*2.399+2.72;
        let end=fxPolar(angle)*(0.066+0.17*seed) + vec2f(0.076,0);
        let age=fract(time/2.17+f32(i)/6.0)*2.17;
        let impact=age-0.93;
        let head=meteor(min(age/0.93,1.0),seed,angle,end);
        let life=smoothstep(0.0,0.19,age)*(1.0-smoothstep(0.0,0.23,impact));
        let tint=mix(blue,vec3f(0.21,0.91,0.88),seed*0.87);
        if impact<0.35 {
            let heat=smoothstep(-0.22,0.05,impact);
            let d=fxRay(head-ro,rd);
            let glow=mix(tint,gold,heat);
            color+=life*(glow*(fxGlow(d,0.027)+0.32*fxGlow(d,0.053))
                   +vec3f(0.91,0.91,0.87)*fxStar(head-ro,rd,0.010));
            for(var k=0;k<3;k++){
                var start=head;
                let side=f32(k)-1.0;
                for(var j=1;j<=14;j++){
                    let s=f32(j)/14.0;
                    let progress=clamp((age-0.68*s)/0.93,0.0,1.0);
                    let swirl=fxPolar(15.0*s-13.0*age+angle)*s*0.036*side;
                    let pos=meteor(progress,seed,angle,end)+vec3f(swirl.x,0,swirl.y);
                    let segment=fxTrail(ro,rd,start,pos);
                    let width=mix(0.008,0.001,s)*(1.0-0.53*abs(side));
                    let envelope=pow(1.0-s,1.4)*smoothstep(0.0,0.06,progress)*(1.0-smoothstep(0.02,0.35,impact));
                    color+=tint*envelope*fxGlow(segment.x,width)*(0.81-0.47*abs(side));
                    start=pos;
                }
            }
        }
        if floorDepth>0.0 {
            let r=length(tile-end);
            let bounce=exp(-r*r*47.0)*exp(-5.5*abs(impact));
            color+=mix(tint,gold,smoothstep(-0.045,0.0,impact))*bounce*sand*0.85;
            if impact>0 {
                let radius=0.235*(1.0-exp(-3.4*impact));
                let ripples=fxGlow(r-radius,0.004)+0.39*fxGlow(r-radius*0.69,0.003);
                color+=gold*ripples*exp(-2.9*impact)*sand;
            }
        }
        if impact>0.0 && impact<0.9 {
            for(var j=0;j<31;j++) {
                let speed=hash21(vec2f(f32(j),seed));
                let dir=fxPolar(f32(j)*2.4+angle);
                let tang=dir*(0.12+0.21*hash21(dir));
                let velocity=0.36+speed*0.87;
                let horizontal=end+impact*tang;
                let height=impact*(velocity-1.6*impact);
                if height<0.0 {continue;}
                let tip=vec3f(horizontal.x,height+0.003,horizontal.y);
                let v=vec3f(tang.x,velocity-3.2*impact,tang.y);
                let trail=fxTrail(ro,rd,tip,tip-v*min(0.055,impact));
                let fade=exp(-impact*1.92)*(1.0-0.80*trail.y)*smoothstep(0.0,0.02,height);
                color+=mix(gold,vec3f(1.0,0.85,0.43),speed)*fxGlow(trail.x,0.003)*fade*1.43;
            }
        }
    }
    return color;
}
