fn pendulumTurn(t:f32)->f32 {
    let now=2.6*(t+0.47);
    let swing=now+0.83*sin(now*0.5+0.7);
    return 0.658*sin(swing)+0.02*sin(3.0*swing);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let swing=fxRotate(0.28*cos(time*0.53));
    let a=swing*ro.xz;
    let b=swing*rd.xz;
    let o=vec3f(a.x,ro.y-0.566,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let blue=vec3f(0.13,0.52,1);
    let ice=vec3f(0.39,0.91,1.0);
    let gold=vec3f(1.0,0.52,0.11);
    let ivory=vec3f(1.0,0.88,0.58);
    let angle=pendulumTurn(time);
    let bob=fxRotate(angle)*vec2f(0,-0.386);
    let center=vec3f(bob,0);
    var c=fxFloor(ro,rd,blue*0.19,0.339);
    let plane=fxPlane(o,d,vec3f(0,0,1),-0.038);
    if plane>0 {
        let p=(o+plane*d).xy;
        let r=length(p);
        let phase=atan2(p.x,-p.y);
        let q=fxFold(vec2f(-p.y,p.x),120.0);
        let fade=1.0-smoothstep(0.742,0.815,abs(phase));
        let tick=select(0.014,0.032,q.z%5.0==0);
        let tooth=length(vec2f(q.y,max(0.0,abs(q.x-0.494)-tick*0.5)));
        let rim=min(abs(r-0.475),abs(r-0.518));
        let ring=fxGlow(tooth,0.0019)+0.78*fxGlow(rim,0.0017);
        let soft=exp(-9.0*abs(phase-angle));
        let fill=smoothstep(0.479,0.485,r)*(1.0-smoothstep(0.507,0.519,r));
        c+=fade*(ring*(blue*0.78+gold*soft*1.49)+fill*vec3f(0.046,0.073,0.15));
        let halo=min(abs(r-0.107),abs(r-0.078));
        let rays=fxFold(fxRotate(time*0.31)*p,12.0);
        let petal=abs(rays.y)+0.57*abs(rays.x-0.075);
        c+=gold*fxGlow(halo,0.0016)*0.57+blue*fxGlow(petal-0.019,0.0021);
    }
    for(var k=0;k<7;k++){
        let f=f32(6-k);
        let theta=pendulumTurn(time-0.108*f);
        let axis=fxRotate(-theta);
        let q=vec3f(axis*o.xy,o.z);
        let v=vec3f(axis*d.xy,d.z);
        let p=vec3f(0,-0.386,0);
        let w=0.060;
        let dist=fxRay(q-p,v);
        let thread=fxTrail(q,v,vec3f(0,-0.033,0),p+vec3f(0,0.058,0));
        if k<6 {
            let flash=pow(1.0-f/7.0,1.8);
            c+=blue*flash*(fxGlow(dist-w,0.0023)+0.34*fxGlow(thread.x,0.0017));
            c+=ice*fxStar(p-q,v,0.0042)*flash;
        } else {
            if thread.x<0.0055 {
                let n=normalize(q+v*(thread.z-sqrt(max(0.0,0.0055*0.0055-thread.x*thread.x)))-mix(vec3f(0,-0.033,0),p+vec3f(0,0.058,0),thread.y));
                c=fxBrass(n,v,gold);
            }
            c+=gold*fxGlow(thread.x,0.0019)*0.54;
            let cap=fxBall(q-p,v,w);
            if cap.x<cap.y {
                let n=normalize(q+v*cap.x-p);
                let axis2=fxFold(n.xy,8.0);
                let inlay=abs(axis2.y)+0.39*abs(axis2.x-0.44);
                let gilded=fxBrass(n,v,gold);
                c=gilded;
                if abs(n.z)>0.716 {
                    c=fxBrass(n,v,vec3f(0.07,0.21,0.53))+ice*fxGlow(inlay-0.107,0.027);
                }
            }
            c+=gold*0.49*fxGlow(dist-w,0.003)+ice*fxStar(p-q,v,0.0068);
        }
    }
    let pivot=fxBall(o,d,0.041);
    if pivot.x<pivot.y {
        let n=normalize(o+pivot.x*d);
        c=fxBrass(n,d,gold);
    }
    c+=ivory*fxStar(o,d,0.007);
    let pointer=center*1.286;
    c+=gold*fxStar(pointer-o,d,0.0086);
    for(var i=0;i<15;i++){
        let t=f32(i)/14.0;
        let y=(t-0.5)*1.48;
        let pos=fxRotate(y)*vec2f(0,-0.53);
        let glow=exp(-14.0*abs(y-angle));
        c+=mix(blue,ivory,glow)*fxStar(vec3f(pos,-0.038)-o,d,0.0038);
    }
    return c;
}
