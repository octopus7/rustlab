fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

// A convex porcelain face, pierced by a grin or a frown.
fn visage(p: vec3f, mood: f32, time: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let jaw=1.0-0.93*max(-p.y,0.0);
    let radius=length(vec2f(p.x/jaw,0.736*p.y));
    let dome=0.059-1.91*dot(p.xy,p.xy);
    let shell=max(abs(p.z-dome)-0.015,radius-0.143);
    let nose=fxRod(p,vec3f(0,0.036,0.061),vec3f(0,-0.028,0.095))-0.016;
    let face=smoothMin(shell,nose,0.017);
    let socket=vec2f(q.x-0.063,q.y-0.032-mood*0.51*(q.x-0.063));
    let blink=0.48+0.52*smoothstep(0.0,0.19,abs(cos(1.74*time+0.79*mood)));
    let eye=length(socket*vec2f(0.52,1.0/blink))-0.018;
    let smile=vec2f(q.x*0.29,q.y+0.089-mood*(6.9*q.x*q.x-0.019));
    let mouth=length(smile)-0.019;
    let hole=min(eye,mouth);
    var hit=vec2f(max(face,-hole)*0.52,1);
    let spirit=max(hole+0.007,abs(p.z-dome+0.027)-0.004);
    hit=unite(hit,vec2f(spirit*0.5,2));
    let ridge=length(vec2f(radius-0.143,p.z-dome))-0.007;
    let brow=fxRod(q,vec3f(0.023,0.106,0.054),vec3f(0.106,0.079,0.045))-0.004;
    let crest=max(abs(q.x)+0.52*abs(q.y-0.134)-0.019,abs(q.z-dome-0.016)-0.007);
    hit=unite(hit,vec2f(min(min(brow,ridge),crest)*0.67,3));
    return hit;
}

fn theatre(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let gold=vec3f(0.989,0.637,0.256);
    var color=fxFloor(ro,rd,vec3f(0.13,0.045,0.108),0.262);
    var depth=10.0;
    let phase=time*0.81-1.41;
    for(var j=0;j<2;j++){
        let mood=f32(j)*2.0-1.0;
        let angle=0.376*mood+0.39*sin(phase);
        let front=vec3f(sin(angle),0,cos(angle));
        let up=vec3f(0,1,0);
        let side=cross(up,front);
        let tilt=mood*(-0.247+0.289*sin(phase*2.2));
        let origin=fxCenter+mood*vec3f(0.189*cos(phase),0.107*sin(phase+0.41),0.183*sin(phase));
        let basis=mat3x3f(side*cos(tilt)+up*sin(tilt),up*cos(tilt)-side*sin(tilt),front);
        let o=(ro-origin)*basis;
        let d=rd*basis;
        let light=select(vec3f(0.072,0.81,1.19),vec3f(1.285,0.106,0.296),mood>0);
        let pigment=select(vec3f(0.69,0.74,0.91),vec3f(0.126,0.045,0.137),mood>0);
        let range=fxBall(o,d,0.214);
        var t=range.x;
        for(var i=0;i<156 && t<min(range.y,depth);i++){
            let p=o+t*d;
            let h=visage(p,mood,time);
            if h.x<0.00031 {
                depth=t;
                let e=vec2f(0.00047,-0.00047);
                let n=normalize(e.xyy*visage(p+e.xyy,mood,time).x+e.yyx*visage(p+e.yyx,mood,time).x
                    +e.yxy*visage(p+e.yxy,mood,time).x+e.xxx*visage(p+e.xxx,mood,time).x);
                let key=max(0.0,dot(n,normalize(vec3f(-0.61,0.87,0.55))));
                let rim=pow(clamp(1.0+dot(n,d),0,1),2.7);
                color=pigment*(0.21+key*0.96)+light*rim*0.61;
                let cheek=abs(abs(p.x)-0.084+0.17*p.y);
                color+=light*fxGlow(cheek,0.0021)*(1.0-smoothstep(0.03,0.09,abs(p.y+0.021)));
                if h.y==2 {color=light*1.32;}
                if h.y==3 {color=fxBrass(n,d,gold);}
                break;
            }
            t+=h.x;
        }
        for(var k=0;k<2;k++){
            let sideId=f32(k)*2.0-1.0;
            let eye=vec3f(sideId*0.062,0.035,0.052);
            if dot(eye-o,d)<depth+0.017 {color+=light*fxGlow(fxRay(eye-o,d),0.031)*0.42;}
            let age=fract(time*0.77+0.29*mood+0.56*sideId);
            let drop=vec3f(sideId*(0.077+0.012*age),0.002-0.239*age*age,0.073+age*0.013);
            let trail=fxTrail(o,d,drop,drop+vec3f(0,0.046*age,0));
            if trail.z<depth {
                color+=light*fxGlow(trail.x,0.006*(1.0-trail.y)+0.002)*(1.0-smoothstep(0.67,1.0,age));
            }
        }
    }
    // Two contrasting ribbons trace the last quarter of their crossing paths.
    for(var j=0;j<2;j++){
        let mood=f32(j)*2.0-1.0;
        let silk=select(vec3f(0.093,0.624,1.11),vec3f(1.124,0.098,0.276),mood>0);
        var prev=vec3f(0);
        var aura=0.0;
        var glint=0.0;
        for(var k=0;k<=52;k++){
            let u=f32(k)/52.0;
            let a=phase-1.98*u;
            let r=0.194+0.042*sin(7.8*u);
            let v=fxCenter+mood*vec3f(r*cos(a),0.107*sin(a+0.41)+0.069*cos(u*8.7+phase*3.0),r*sin(a));
            if k>0 {
                let ray=fxTrail(ro,rd,prev,v);
                if ray.z<depth {
                    aura=max(aura,fxGlow(ray.x,0.009*(1.0-u)+0.002)*(1.0-u));
                    if k%5==0 {glint+=fxStar(v-ro,rd,0.003)*(1.0-u);}
                }
            }
            prev=v;
        }
        color+=silk*aura*0.72+gold*glint;
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(theatre(ro,normalize(rd+e),time)+theatre(ro,normalize(rd-e),time));
}
