// Leg kinematics repeat in eight wedges. Neighbouring limbs phase
// against each other, planting each foot while its partner is raised.
fn walker(p:vec3f,t:f32)->vec2f {
    let phase=t*5.3;
    let h=0.206+0.012*cos(2.0*phase);
    let q=p-vec3f(0,h,0);
    let folded=fxFold(p.xz,8);
    let local=vec3f(folded.xy,p.y);
    let k=folded.z;
    let leg=phase+k*fxTau*0.375;
    let rise=max(0.0,sin(leg));
    let stride=0.051*cos(leg);
    let hip=vec3f(0.089,0,h);
    let knee=vec3f(0.235+0.011*cos(leg),stride*0.34,0.29+rise*0.055);
    let claw=vec3f(0.334,stride,0.059+rise*0.095);
    let foot=claw+vec3f(0.015,0,-0.055);
    let upper=fxRod(local,hip,knee)-0.015;
    let lower=fxRod(local,knee,claw)-0.0115;
    let tip=fxRod(local,claw,foot)-0.0075;
    let joint=min(length(local-knee)-0.030,length(local-claw)-0.015);
    let cap=length(local-knee-vec3f(0.021,0,0.016))-0.012;
    let greave=fxRod(local,mix(knee,claw,0.21),mix(knee,claw,0.66))-0.020;
    let thorax=length(q*vec3f(1.0,1.19,0.93))-0.109;
    let mantle=length((q-vec3f(0,0.053,-0.112))*vec3f(0.93,1.17,0.82))-0.114;
    let helmet=length((q-vec3f(0,0.012,0.096))*vec3f(0.90,1.04,1.1))-0.079;
    let eyes=length(vec3f(abs(q.x)-0.038,q.y-0.028,q.z-0.160))-0.022;
    let brow=length(vec3f(abs(q.x)-0.038,q.y-0.028,(q.z-0.15)*1.67))-0.031;
    let fang=fxRod(vec3f(abs(q.x),q.yz),vec3f(0.049,-0.033,0.134),vec3f(0.024,-0.078,0.169))-0.007;
    let pin=fxRotate(-timeTurn(t))*vec2f(q.x,q.z+0.112);
    let stem=max(length(pin)-0.012,abs(q.y-0.196)-0.06);
    let bow=length(vec2f(length(vec2f(abs(pin.x)-0.041,q.y-0.274))-0.039,pin.y))-0.0085;
    let hard=min(min(upper,lower),min(tip,min(mantle*0.82,min(thorax*0.83,helmet*0.87))));
    let brass=min(min(joint,greave),min(min(stem,bow),min(brow*0.60,fang)));
    var hit=select(vec2f(hard,1),vec2f(brass,2),brass<hard);
    let core=min(eyes,cap);
    if core<hit.x {hit=vec2f(core,3);}
    return hit;
}

fn timeTurn(t:f32)->f32 {
    return 0.54*t+0.12*sin(3.1*t)-1.19;
}

fn shade(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let turn=fxRotate(-0.35-0.34*sin(0.78*time));
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let gold=vec3f(0.98,0.54,0.20);
    let energy=vec3f(1.0,0.21,0.052);
    var color=fxFloor(ro,rd,vec3f(0.19,0.046,0.013),0.38);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0);
    if floorT>0 {
        let q=(o+d*floorT).xz;
        let f=fxFold(q,8.0);
        let r=length(q);
        let web=abs(fract(f.x*12.5+0.13*cos(8.0*atan2(q.y,q.x)))-0.5)*0.08;
        let trace=min(web,abs(f.y));
        let wave=0.42+0.39*sin(38.0*r-time*4.9);
        color+=energy*wave*fxGlow(trace,0.0018)*(1-smoothstep(0.31,0.46,r));
    }
    let reach=boxRange(o,d,vec3f(-0.4,0,-0.4),vec3f(0.4,0.58,0.4));
    var t=reach.x;
    var solid=8.0;
    for(var i=0;i<110 && t<reach.y;i++) {
        let p=o+d*t;
        let obj=walker(p,time);
        if obj.x<0.00048 {
            let e=vec2f(0.00075,-0.00075);
            let n=normalize(e.xyy*walker(p+e.xyy,time).x+e.yxy*walker(p+e.yxy,time).x
                     +e.yyx*walker(p+e.yyx,time).x+e.xxx*walker(p+e.xxx,time).x);
            let light=0.71+0.39*max(0.0,dot(n,normalize(vec3f(-0.9,0.85,0.56))));
            let material=select(vec3f(0.16,0.18,0.26),gold,obj.y==2.0);
            color=fxBrass(n,d,material)*light;
            if obj.y>2.5 {color=energy*(0.82+0.78*abs(dot(n,d)))+vec3f(0.83,0.78,0.48)*pow(max(0.0,dot(n,normalize(vec3f(-0.46,0.57,0.86)))),22.0);}
            if obj.y==1.0 && p.z>0.102 && abs(p.x)<0.089 {
                let arch=abs(0.039-abs(p.x)-abs(p.y-0.227));
                color+=gold*0.66*fxGlow(arch,0.0021);
            }
            if obj.y==1.0 && p.z < -0.052 && abs(p.x)<0.123 {
                let seam=min(abs(p.x),abs(fract(p.z*23+1.95*abs(p.x))-0.5)/23.0);
                color+=energy*fxGlow(seam,0.0018)*(0.75+0.44*sin(3*time));
            }
            solid=t;
            break;
        }
        t+=obj.x*0.83;
    }
    for(var side=-1;side<=1;side+=2) {
        let eye=vec3f(f32(side)*0.038,0.234+0.012*cos(time*10.6),0.16)-o;
        if dot(eye,d)<solid+0.023 {color+=energy*fxStar(eye,d,0.010)*0.56;}
    }
    for(var i=0;i<8;i++) {
        let phase=time*5.3+f32(i)*fxTau*0.375;
        let uplift=max(0.0,sin(phase));
        let plane=fxRotate(f32(i)*fxTau/8.0);
        let a=plane*vec2f(0.349,0.051*cos(phase));
        let delta=vec3f(a.x,0.006+uplift*0.095,a.y)-o;
        if dot(delta,d)<solid+0.017 {
            color+=energy*(1.0-0.67*uplift)*fxStar(delta,d,0.009);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
