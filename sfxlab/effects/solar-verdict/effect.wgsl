// The charge, descending column and impact wave share one phase. A
// completed wave dies out while the next charges at the top of the column.
const daylight=vec3f(1.0,0.79,0.36);
const aura=vec3f(1.0,0.28,0.034);

fn photosphere(ro:vec3f,rd:vec3f,c:vec3f,r:f32,t:f32,charge:f32)->vec3f {
    let delta=c-ro;
    let sep=fxRay(delta,rd);
    let hit=fxBall(-delta,rd,r);
    var light=aura*(0.18+0.22*charge)*exp(-9.0*abs(sep-r));
    if hit.x<hit.y {
        let p=(rd*hit.x-delta)/r;
        let plasma=fbm3(p*4.3+vec3f(0.0,t,3.0));
        let spot=fbm3(p*10.2+3.1*plasma+vec3f(t,0.0,2.9));
        let hot=smoothstep(0.23,0.94,0.53*spot+0.67*plasma);
        let limb=pow(1.0-max(0.0,dot(-rd,p)),2.0);
        light+=mix(vec3f(1.0,0.22,0.012),vec3f(1.0,0.89,0.46),hot)
                +vec3f(0.32,0.76,0.49)*limb;
    }
    light+=daylight*fxGlow(sep-r,0.003)*0.61;
    // A tilted crown of 24 chiselled rays, each formed by a pair of strokes.
    for(var i=0;i<24;i++){
        let f=f32(i);
        let turn=fxPolar(f*fxTau/24.0+0.61*t);
        let orient=fxRotate(0.42*sin(1.1*t)+0.21);
        let dir=orient*vec2f(turn.x,-turn.y*0.414);
        let e=vec3f(dir.x,turn.y*0.91,dir.y);
        let base=c+e*(r+0.013);
        let blade=select(0.031,0.087,i%3==0);
        let tip=base+e*blade*(0.87+0.21*cos(t*4.0+f));
        let perp=orient*vec2f(-turn.y,-turn.x*0.414);
        let flank=vec3f(perp.x,turn.x*0.91,perp.y)*0.010;
        if hit.x<hit.y && dot(base-ro,rd)>hit.x {continue;}
        let d1=fxTrail(ro,rd,base+flank,tip);
        let d2=fxTrail(ro,rd,base-flank,tip);
        let width=0.0023+0.0009*charge;
        let glow=fxGlow(min(d1.x,d2.x),width);
        light+=daylight*glow*0.84;
        if i%3==0 {light+=daylight*fxStar(tip-ro,rd,0.003);}
    }
    return light;
}

fn arc(seed:f32,phase:f32,t:f32)->vec3f {
    let speed=0.33+0.147*hash21(vec2f(seed,9));
    let u=fxPolar(seed*2.4+0.38*t+phase*0.59)*phase*speed;
    let altitude=0.105+0.29*hash21(vec2f(seed,12));
    return vec3f(u.x,0.016+phase*(1.0-phase)*altitude*3.9,u.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract((time+0.94)/2.53)*2.53;
    let power=smoothstep(0.0,0.05,phase)*(1.0-smoothstep(0.4,1.46,phase));
    let charge=smoothstep(1.3,2.53,phase)+1.0-smoothstep(0.0,0.33,phase);
    let sun=vec3f(0,0.543+0.031*sin(time*3.0),0);
    let radius=0.089+0.024*charge+0.009*sin(time*5.8);
    var color=fxFloor(ro,rd,aura*(0.053+0.15*power),0.35);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let tile=(ro+rd*floorT).xz;
        let r=length(tile);
        let ring=0.406*smoothstep(0.0,0.92,phase);
        let albedo=0.38+0.82*noise3(vec3f(tile*64.0,1));
        let wave=fxGlow(r-ring,0.005)+0.41*fxGlow(r-ring*0.84,0.003);
        let spoke=fxFold(fxRotate(-0.18*time)*tile,12.0);
        let star=abs(abs(spoke.x-0.212)*0.23+abs(spoke.y)-0.028);
        color+=daylight*wave*albedo*smoothstep(0.12,0.17,phase)*(1.0-smoothstep(0.62,1.6,phase));
        color+=aura*albedo*(0.55+charge)*fxGlow(star,0.0024);
        color+=daylight*power*exp(-r*12.0);
    }
    color+=photosphere(ro,rd,sun,radius,time,charge);
    let head=vec3f(0,0.019+(sun.y-0.02)*(1.0-smoothstep(0.0,0.13,phase)),0);
    let flare=fxTrail(ro,rd,head,sun);
    let thickness=0.016+0.011*power;
    let shape=1.0-smoothstep(0.85,1.0,flare.y);
    color+=(daylight*fxGlow(flare.x,thickness)+vec3f(0.69,0.85,1.0)*fxGlow(flare.x,0.009))*power*shape;
    let after=phase-0.13;
    color+=daylight*fxStar(head-ro,rd,0.018)*power;
    for(var k=0;k<11;k++){
        let f=f32(k);
        let arm=fxPolar(f*2.4+time*0.41)*(0.045+0.10*hash21(vec2f(f,7)));
        let start=vec3f(arm.x,0.03,arm.y);
        let end=vec3f(arm.x*0.42,sun.y,arm.y*0.42);
        let ray=fxTrail(ro,rd,start,end);
        let front=fract(f*0.61+time*1.71);
        let rush=exp(-42.0*pow(abs(1.0-ray.y-front),2.0));
        color+=daylight*fxGlow(ray.x,0.0023)*(0.046+0.76*power*rush+0.36*charge);
    }
    for(var i=0;i<27;i++){
        let seed=f32(i);
        let phaseT=fract(seed*0.618+0.49*time);
        let u=fxPolar(seed*2.41-2.2*phaseT)*(0.235-0.132*phaseT);
        let point=vec3f(u.x,sun.y-0.085+0.148*phaseT,u.y);
        let stream=sin(3.14159*phaseT)*(0.26+0.74*charge);
        color+=(vec3f(0.98,0.69,0.28)*stream)*fxStar(point-ro,rd,0.0037);
    }
    if after>0.0 && after<1.5 {
        for(var i=0;i<33;i++){
            let seed=f32(i);
            let life=after*(0.81+0.62*hash21(vec2f(seed,5)));
            if life>=1.0 {continue;}
            let a=arc(seed,life,time);
            let b=arc(seed,max(0.0,life-0.057),time);
            let stroke=fxTrail(ro,rd,a,b);
            let fade=smoothstep(0.0,0.16,life)*(1.0-smoothstep(0.4,1.0,life));
            color+=mix(daylight,aura,life)*fade*(fxGlow(stroke.x,0.0033)*(1.0-stroke.y*0.86)+0.51*fxStar(a-ro,rd,0.0027));
        }
    }
    return color;
}
