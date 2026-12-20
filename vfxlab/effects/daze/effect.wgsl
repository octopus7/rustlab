fn hat(p: vec3f,time: f32) -> vec2f {
    let swing=0.146*sin(time*5.0);
    let turn=fxRotate(swing-0.12);
    let q=vec3f(turn*p.xy,p.z);
    let h=clamp((q.y+0.061)/0.355,0.0,1.0);
    let center=vec2f(-0.075*h+0.26*h*h*h,-0.072*h*h);
    let uv=q.xz-center;
    let a=atan2(uv.y,uv.x);
    let r=length(uv);
    let fabric=0.004*(1.0-h)*sin(8.0*a+h*3.4);
    let cone=max(r-0.154+0.149*h+fabric,abs(q.y-0.116)-0.177);
    let brimHeight=q.y+0.073-0.026*sin(q.x*12.0+time*0.44)-0.015*sin(q.z*8.4);
    let brim=max(abs(brimHeight)-0.009,length(q.xz*vec2f(0.93,1.13))-0.251)-0.005;
    let edge=length(vec2f(brimHeight,length(q.xz*vec2f(0.93,1.13))-0.251))-0.009;
    let belt=max(abs(q.y+0.008)-0.028,r-0.166+0.149*h);
    let buckle=fxBox(q-vec3f(-0.038,-0.008,0.144),vec3f(0.038,0.034,0.009))-0.005;
    let cut=fxBox(q-vec3f(-0.038,-0.008,0.144),vec3f(0.026,0.018,0.03));
    let clip=max(buckle,-cut);
    var h0=vec2f(min(cone*0.43,brim*0.71),1.0);
    if belt<h0.x {h0=vec2f(belt,2.0);}
    if min(edge,clip)<h0.x {h0=vec2f(min(edge,clip),3.0);}
    let bell=length(q-vec3f(0.186,0.294,-0.072))-0.024;
    if bell<h0.x {h0=vec2f(bell,3.0);}
    return h0;
}

fn orbit(angle: f32, time: f32) -> vec3f {
    let q=fxPolar(angle);
    return vec3f(0.302*q.x,0.14+0.10*q.y+0.049*cos(angle*2.0+time*2.7),0.283*q.y);
}

// A five-point star carved from a soft bevelled slab.
fn dazzler(p: vec3f, phase: f32) -> f32 {
    let uv=fxFold(fxRotate(phase)*p.xy,5.0);
    let slope=0.49*(uv.x-0.067)+0.88*abs(uv.y);
    return max(slope,abs(p.z)+0.42*slope-0.008)-0.005;
}

fn dizzy(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=ro-vec3f(0,0.23+0.018*sin(3.8*time),0);
    let gold=vec3f(1.0,0.63,0.12);
    let magic=vec3f(0.63,0.18,0.99);
    let range=fxBall(o,rd,0.44);
    var t=range.x;
    var stop=9.0;
    var color=fxFloor(ro,rd,magic*0.11,0.31);
    for(var i=0;i<102 && t<range.y;i++){
        let p=o+t*rd;
        let hit=hat(p,time);
        if hit.x<0.00050 {
            stop=t;
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*hat(p+e.xyy,time).x+e.yyx*hat(p+e.yyx,time).x
                 +e.yxy*hat(p+e.yxy,time).x+e.xxx*hat(p+e.xxx,time).x);
            let light=clamp(dot(n,normalize(vec3f(-0.6,0.85,0.3))),0.0,1.0);
            let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.0);
            let grain=0.75+0.34*noise3(p*230.0);
            color=vec3f(0.32,0.089,0.55)*(0.42+0.62*light)*grain+magic*rim*0.46;
            if hit.y==1 {
                let tilt=fxRotate(0.146*sin(time*5.0)-0.12);
                let q=vec3f(tilt*p.xy,p.z);
                let h=clamp((q.y+0.061)/0.355,0.0,1.0);
                let center=vec2f(-0.075*h+0.26*h*h*h,-0.072*h*h);
                let sector=fxFold(fxRotate(7.0*h)*(q.xz-center),11.0);
                let radius=0.011*(1.23-h);
                let stripe=abs(sector.y)+0.58*abs(fract(11.0*q.y)-0.5)/11.0;
                let accent=1.0-smoothstep(radius,radius+0.0019,stripe);
                if q.y>0.03 {color=mix(color,gold*(0.54+0.64*light),accent);}
            }
            if hit.y==2 {color=vec3f(0.54,0.052,0.17)*grain*(0.77+0.31*light);}
            if hit.y==3 {color=fxBrass(n,rd,gold);}
            break;
        }
        t+=hit.x*0.92;
    }
    for(var j=0;j<4;j++){
        let phase=time*2.93+f32(j)*fxTau/4.0;
        let star=orbit(phase,time);
        let turn=fxRotate(0.55*sin(phase)+0.21);
        let ray=turn*rd.xz;
        let d=vec3f(ray.x,rd.y,ray.y);
        let pivot=turn*(o-star).xz;
        let origin=vec3f(pivot.x,o.y-star.y,pivot.y);
        let bounds=fxBall(origin,d,0.089);
        var s=bounds.x;
        for(var i=0;i<45 && s<min(stop,bounds.y);i++){
            let p=origin+s*d;
            let dist=dazzler(p,phase*1.42);
            if dist<0.00052 {
                let face=max(0.0,1.0-length(p.xy)*13.3);
                color=mix(gold*0.74,vec3f(1,1,0.74),face*0.84)+0.16*smoothstep(0.004,0.012,abs(p.z));
                stop=s;
                break;
            }
            s+=dist*0.86;
        }
    }
    for(var j=0;j<4;j++){
        let phase=time*2.93+f32(j)*fxTau/4.0;
        let center=orbit(phase,time);
        let behind=dot(center-o,rd);
        color+=gold*fxGlow(fxRay(center-o,rd),0.041)*0.37*smoothstep(-0.09,-0.013,stop-behind);
        var last=center;
        var trail=0.0;
        var tint=gold;
        for(var k=1;k<=13;k++){
            let u=f32(k)/13.0;
            let pos=orbit(phase-1.23*u,time-0.42*u);
            let s=fxTrail(o,rd,last,pos);
            last=pos;
            if s.z<stop && s.x<0.032 {
                let intensity=fxGlow(s.x,0.0031)*(1.0-u)*0.93;
                if intensity>trail {
                    tint=mix(gold,magic,u-(1.0-s.y)/13.0);
                    trail=intensity;
                }
            }
        }
        color+=tint*trail;
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (dizzy(ro, normalize(rd + diagonal), time)
                + dizzy(ro, normalize(rd - diagonal), time));
}
