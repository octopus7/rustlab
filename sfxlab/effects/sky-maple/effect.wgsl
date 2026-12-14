// An autumn blade has five toothed lobes and a long tapering petiole.
// Each lobe carries its own branching vein structure.
fn maple(q:vec2f,seed:f32,t:f32)->vec3f {
    let p=q+vec2f(0,0.304);
    let r=length(p);
    let a=atan2(abs(p.x),p.y);
    let branch=clamp(round(a/0.79),0.0,2.0);
    let u=fxRotate(0.79*branch)*vec2f(abs(p.x),p.y);
    let v=u.y/(1.273-0.193*branch);
    let crossVein=abs(u.x)*0.79-v;
    let teeth=0.028*cos(47.4*crossVein)+0.009*sin(96.0*crossVein);
    let w=(0.259-0.031*branch)*max(0.0,1.0-abs(v-0.429)*1.71)+teeth;
    let petiole=abs(p.x+0.091*p.y*p.y)<0.028 && p.y> -0.657 && p.y<0.012;
    if !petiole && (v<0.0 || v>1.0 || abs(u.x)>w) {return vec3f(-1);}
    let edge=smoothstep(0.66,1.0,abs(u.x)/max(0.034,w));
    let midrib=fxGlow(u.x,0.009);
    let veins=0.37*pow(max(0.0,cos(47.4*crossVein)),9.0);
    let gold=vec3f(1,0.682,0.134);
    let red=vec3f(0.832,0.048,0.039);
    let warm=clamp(0.63*seed+0.29*edge+0.14*v,0.0,1.0);
    if petiole {return mix(gold,red,0.57);}
    let front=fxGlow(r-1.57*fract(t*0.71+seed),0.036);
    return mix(red,gold,warm)*(0.79+0.23*sin(v*9.68+branch))+
         gold*(0.47*midrib+0.33*veins+0.63*front);
}
fn axis(t:f32,f:f32,age:f32)->vec3f {
    let r=0.152+(0.178+0.029*cos(f))*sin(3.14159*age);
    let a=2.39996*f+9.28*age+0.93*t+0.43*sin(f*1.76);
    return vec3f(r*cos(a),0.041+0.563*age+0.044*sin(a*2.0),r*sin(a));
}
fn autumn(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let bright=vec3f(1.0,0.477,0.085);
    let center=fxCenter+vec3f(0,0.035*sin(3.52*t),0);
    var color=fxFloor(ro,rd,bright*0.157,0.277);
    var stop=3.0;
    for(var j=0;j<52;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,27.44));
        let age=fract(f*0.618034+t*(0.238+0.121*seed));
        let pos=select(axis(t,f,age),center,j==0);
        let growth=smoothstep(0.0,0.112,min(age,1.0-age));
        let size=select((0.027+0.044*seed)*growth,0.246+0.009*cos(3.52*t),j==0);
        if size<0.0001 || fxRay(pos-ro,rd)>1.29*size {continue;}
        let yaw=select(8.37*age+f*2.4,0.64*sin(1.34*t),j==0);
        let pitch=select(0.937*sin(8.63*age+f),0.37+0.157*cos(1.32*t),j==0);
        let normal=vec3f(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch));
        let right=vec3f(cos(yaw),0,-sin(yaw));
        let up=cross(normal,right);
        let angle=select(11.73*age+f,0.217*sin(2.03*t),j==0);
        let basisX=cos(angle)*right-sin(angle)*up;
        let basisY=sin(angle)*right+cos(angle)*up;
        let flex=0.137+0.094*cos(3.14*t+f);
        for(var h=0;h<2;h++){
            let halfSign=f32(h)*2.0-1.0;
            let bent=normalize(normal+basisX*flex*halfSign);
            let z=fxPlane(ro-pos,rd,bent,0.0);
            if z<0.0 || z>stop {continue;}
            let p=ro+z*rd-pos;
            let q=vec2f(dot(p,basisX),dot(p,basisY))/size;
            if q.x*halfSign<0.0 {continue;}
            let leaf=maple(q,select(seed,0.077,j==0),t);
            if leaf.x>=0.0 {
                let light=0.69+0.37*abs(dot(bent,normalize(vec3f(-0.53,0.83,0.67))));
                let body=1.0-0.29*abs(q.x)+0.085*cos(27.4*length(q));
                color=leaf*light*body;
                stop=z;
            }
        }
    }
    var streams=vec3f(0);
    for(var i=1;i<=28;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,27.44));
        let speed=0.238+0.121*seed;
        let age=fract(f*0.618034+t*speed);
        let point=axis(t,f,age);
        let power=sin(3.14159*age);
        var prev=point;
        var intensity=0.0;
        for(var k=1;k<=7;k++){
            let u=f32(k)/7.0;
            let tail=axis(t-u*0.198,f,age-speed*0.198*u);
            let trail=fxTrail(ro,rd,prev,tail);
            if trail.z<stop {
                intensity=max(intensity,fxGlow(trail.x,0.0017)*(1.0-u*0.91));
            }
            prev=tail;
        }
        let tint=mix(vec3f(1,0.11,0.061),bright,seed);
        streams+=tint*power*0.78*intensity;
        if dot(point-ro,rd)<stop+0.006 {streams+=bright*power*fxStar(point-ro,rd,0.0027);}
    }
    return color+streams+bright*0.21*exp(-37.0*pow(fxRay(center-ro,rd),2.0));
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.246*(dpdx(rd)-dpdy(rd));
    return 0.5*(autumn(ro,normalize(rd+dx),t)+autumn(ro,normalize(rd-dx),t));
}
