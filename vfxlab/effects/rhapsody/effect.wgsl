// Three oscillators trace a closed 2:3 harmonic knot.
// Each sample spans the full vibrating width of the score.
fn timbre(a: f32) -> vec3f {
    let hue=vec3f(0.0,2.0944,-2.0944)+a;
    return 0.076+0.88*pow(vec3f(0.50)+0.50*cos(hue),vec3f(1.94));
}

fn standing(t: f32, clock: f32) -> mat3x3f {
    let e=fxPolar(2.0*t);
    let wave=3.0*t+0.46*sin(clock*1.42);
    let radius=0.219+0.081*cos(wave);
    let p=vec3f(radius*e.x,radius*e.y,0.144*sin(wave));
    let tangent=normalize(vec3f(-e.y*2.0*radius-0.243*e.x*sin(wave),e.x*2.0*radius-0.243*e.y*sin(wave),0.432*cos(wave)));
    let u=normalize(cross(tangent,vec3f(0,0,1)));
    let v=cross(u,tangent);
    let turn=5.0*t+clock*1.98;
    let spread=0.048+0.018*cos(7.0*t-4.12*clock);
    let bar=spread*(u*cos(turn)+v*sin(turn));
    let beat=sin(17.0*t-6.82*clock)+0.46*sin(29.0*t+7.35*clock);
    let overtone=0.028*beat*(u*sin(turn)-v*cos(turn));
    return mat3x3f(p,bar,overtone);
}

fn rhapsodyRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(-0.68*time);
    let tilt=fxRotate(-0.24+0.42*sin(0.7*time));
    let yaw=fxRotate(0.49*cos(1.07*time));
    let q=ro-vec3f(0,0.338,0);
    let a=vec3f(yaw*q.xz,q.y).xzy;
    let b=vec3f(yaw*rd.xz,rd.y).xzy;
    let c=vec3f(a.x,tilt*a.yz);
    let e=vec3f(b.x,tilt*b.yz);
    let o=vec3f(spin*c.xy,c.z);
    let d=vec3f(spin*e.xy,e.z);
    var rgb=fxFloor(ro,rd,timbre(1.66*time)*0.112,0.342);
    var previous=standing(0.0,time);
    var volume=vec3f(0);
    var glow=vec3f(0);
    var sparks=vec3f(0);
    for(var i=1;i<=166;i++){
        let t=fxTau*f32(i)/166.0;
        let frame=standing(t,time);
        let hue=2.0*t-1.64*time;
        let tint=timbre(hue);
        let v=frame[0]-o;
        let proximity=fxRay(v,d);
        let pow1=0.73+0.27*cos(3.0*t+time*3.1);
        let left=frame[0]-frame[1];
        let right=frame[0]+frame[1];
        if proximity<0.179 {
            let h=fxTrail(o,d,left,right);
            let weight=1.0-abs(h.y*2.0-1.0);
            volume+=tint*pow1*0.205*(0.64+weight)*exp(-h.x*h.x*9670.0);
            let rail=fxTrail(o,d,previous[0]-previous[1],left);
            let line=fxTrail(o,d,previous[0]+previous[1],right);
            let p=frame[0]+frame[2];
            let tone=fxTrail(o,d,previous[0]+previous[2],p);
            let edge=min(rail.x,line.x);
            let accent=0.33+0.63*pow(0.5+0.5*cos(16.0*t-7.9*time),4.0);
            let light=tint*fxGlow(edge,0.0025)*0.81+
                timbre(hue+1.19)*fxGlow(tone.x,0.0031)*accent;
            glow=max(glow,light);
            if i%2==0 {
                let tap=fxGlow(h.x,0.0018);
                glow=max(glow,tint*(0.28+0.51*weight)*tap);
            }
            if i%13==0 {
                let strength=0.52+0.49*cos(f32(i)*2.393-time*4.7);
                sparks+=tint*strength*fxStar(p-o,d,0.0056);
            }
        }
        volume+=tint*0.0104*exp(-183.0*proximity*proximity);
        previous=frame;
    }
    for(var i=0;i<7;i++){
        let t=fxTau*f32(i)/7.0+time*1.19;
        let f=standing(t,time);
        let side=select(-1.0,1.0,i%2==0);
        let head=f[0]+side*f[1]-o;
        sparks+=timbre(2.0*t-1.64*time)*1.18*fxStar(head,d,0.0075);
    }
    return rgb+volume+glow+sparks;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(rhapsodyRay(ro,normalize(rd+0.23*(du+dv)),time)
             + rhapsodyRay(ro,normalize(rd-0.23*(du+dv)),time));
}
