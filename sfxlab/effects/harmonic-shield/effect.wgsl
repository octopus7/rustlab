// A struck spherical membrane conducts a ripple along great-circle distance.
// The near and far surfaces are sampled separately to preserve depth.
fn wardShell(n: vec3f, d: vec3f, hit: vec3f, phase: f32, time: f32) -> vec3f {
    let lon=atan2(n.z,n.x);
    let lat=asin(clamp(n.y,-1.0,1.0));
    let dist=acos(clamp(dot(n,hit),-1.0,1.0));
    let angle=6.0*lon+2.63*time;
    let longitude=abs(sin(angle))*cos(lat);
    let latitude=abs(fract(lat*3.0+0.5)-0.5);
    let grate=min(longitude,latitude*2.0);
    let ripple=dist-4.73*phase;
    let arc=fxGlow(ripple,0.046)+0.46*fxGlow(ripple+0.17,0.025);
    let node=fxGlow(max(longitude,latitude*2.0),0.073);
    let edge=pow(max(0.0,1.0-abs(dot(n,d))),3.0);
    let mint=vec3f(0.038,0.91,0.74);
    let lake=vec3f(0.088,0.34,0.95);
    let gold=vec3f(1.0,0.61,0.129);
    let wave=mix(mint,lake,0.46+0.42*cos(lon*3.0+4.3*time));
    let pulse=exp(-1.42*phase);
    let overtone=0.42+0.44*abs(sin(12.0*lon+time*7.0));
    return wave*(0.011+0.62*edge+0.094*fxGlow(grate,0.025)+0.22*node)
        +mix(mint,gold,0.62)*pulse*overtone*(arc+1.7*exp(-8.0*dist*dist-4.0*phase));
}

fn attack(k: f32) -> vec3f {
    let direction=fxPolar(k*2.4+1.69);
    let altitude=0.18+0.46*abs(cos(3.7*k));
    return normalize(vec3f(direction.x,altitude,direction.y));
}

fn barrier(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let clock=time*1.17-0.194;
    let age=fract(clock);
    let last=attack(floor(clock));
    let next=attack(floor(clock)+1.0);
    let c=vec3f(0,0.243,0);
    let o=ro-c;
    let mint=vec3f(0.038,0.91,0.74);
    let lake=vec3f(0.076,0.36,1.0);
    let gold=vec3f(1.0,0.61,0.129);
    var rgb=fxFloor(ro,rd,lake*0.21,0.38);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.005);
    let radius=0.343+0.009*exp(-5.0*age)*sin(26.0*age);
    let foot=sqrt(radius*radius-0.238*0.238);
    if floorT>0.0 {
        let p=(ro+floorT*rd).xz;
        let r=length(p);
        let a=atan2(p.y,p.x);
        let teeth=abs(sin(32.0*a-6.9*time));
        let gate=smoothstep(foot+0.01,foot+0.022,r)*(1.0-smoothstep(foot+0.056,foot+0.069,r));
        rgb+=lake*(0.91*fxGlow(r-foot,0.006)+0.19*fxGlow(r-foot+0.042,0.0024));
        rgb+=mint*0.55*(gate*fxGlow(teeth,0.19)+fxGlow(r-foot-0.081,0.003));
    }
    let shape=fxBall(o,rd,radius);
    if shape.x<shape.y {
        for(var k=0;k<2;k++){
            let p=o+rd*select(shape.x,shape.y,k==1);
            if p.y< -0.238 {continue;}
            let n=normalize(p);
            let strength=select(1.0,0.42,k==1);
            rgb+=strength*wardShell(n,rd,last,age,time);
        }
    }
    // Notes are bound to a ribbon rotating inside the shield.
    for(var i=0;i<10;i++){
        let angle=fxTau*f32(i)/10.0-1.18*time;
        let dir=fxPolar(angle);
        let y=0.072*sin(2.0*angle+time);
        let p=vec3f(dir.x*0.222,y,dir.y*0.222);
        let u=vec3f(-dir.y,0,dir.x);
        let color=mix(gold,mint,0.48+0.42*sin(2.0*angle+time));
        let bead=fxTrail(o,rd,p-u*0.008,p+u*0.008+vec3f(0,0.007,0));
        let top=p+0.016*u+vec3f(0,0.064,0);
        let stem=fxTrail(o,rd,p+0.015*u,top);
        let flag=fxTrail(o,rd,top,top+0.017*u-vec3f(0,0.017,0));
        rgb+=color*(0.91*fxGlow(bead.x,0.011)+0.82*fxGlow(min(stem.x,flag.x),0.0031));
    }
    var closest=10.0;
    var prior=vec3f(0.222,0.072*sin(time)-0.018,0);
    for(var k=1;k<=75;k++){
        let a=f32(k)*fxTau/75.0;
        let p=vec3f(0.222*cos(a),0.072*sin(2.0*a+time)-0.018,0.222*sin(a));
        let h=fxTrail(o,rd,prior,p);
        closest=min(closest,h.x);
        prior=p;
    }
    rgb+=mint*0.33*fxGlow(closest,0.0022);
    let a1=last*radius;
    let a2=next*(radius+0.161*(1.0-age));
    let streak=fxTrail(o,rd,a2,a2+0.095*next);
    rgb+=gold*exp(-6.0*age)*1.07*fxStar(a1-o,rd,0.017);
    rgb+=vec3f(1,0.151,0.036)*smoothstep(0.36,0.91,age)*
        (fxStar(a2-o,rd,0.011)+(1.0-streak.y)*fxGlow(streak.x,0.006));
    for(var i=0;i<46;i++){
        let k=f32(i);
        let tangent=normalize(cross(last,vec3f(0,1,0)));
        let side=cross(last,tangent);
        let a=fxPolar(k*2.4);
        let r=age*(0.12+0.19*hash21(vec2f(k,5)));
        let p=normalize(a1+r*(tangent*a.x+side*a.y))*(radius+0.149*age*(1.0-age));
        rgb+=gold*0.78*exp(-3.5*age)*fxGlow(fxRay(p-o,rd),0.0037);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(barrier(ro,normalize(rd+0.23*(du+dv)),time)
             + barrier(ro,normalize(rd-0.23*(du+dv)),time));
}
