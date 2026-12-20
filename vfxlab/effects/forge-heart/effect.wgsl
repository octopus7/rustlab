fn beatAt(t: f32) -> f32 {
    let p=fract(t/1.12+0.36);
    return exp(-370.0*(p-0.14)*(p-0.14))+0.72*exp(-210.0*(p-0.34)*(p-0.34));
}

// Two lobes and the diagonal lower point. Shrinking the contour along z
// gives the crystal a faceted front and a matching rear bevel.
fn heart(p: vec3f, beat: f32) -> f32 {
    let q=p/(1.0+0.12*beat);
    let X=abs(q.x);
    let Y=q.y+0.179;
    var rim=(X-Y)*0.7071;
    if X+Y>0.329 {
        rim=length(vec2f(X-0.082,Y-0.246))-0.1157;
    } else if Y>X && X+Y>0.221 {
        rim=max(rim,-length(vec2f(X,Y-0.328)));
    }
    return max(max(rim,0.67*rim+0.88*abs(q.z)-0.037),abs(q.z)-0.089)*0.89;
}

fn gear(p: vec3f, speed: f32, r: f32, count: f32) -> f32 {
    let s=fxFold(fxRotate(speed)*p.xy,count);
    let radial=length(p.xy)-r;
    let ring=max(abs(radial)-0.019,abs(p.z)-0.013);
    let outer=max(abs(s.x-r-0.020)-0.022,abs(s.y)+0.26*(s.x-r)-0.025);
    let teeth=max(outer,abs(p.z)-0.012);
    let molding=length(vec2f(radial+0.013,abs(p.z)-0.014))-0.004;
    let port=length(s.xy-vec2f(r,0.0))-0.008;
    return max(min(molding,min(ring,teeth)),-port)-0.0015;
}

fn works(p: vec3f, t: f32, beat: f32) -> vec2f {
    let a=fxRotate(0.29*sin(t*1.76))*p.xz;
    let core=heart(vec3f(a.x,p.y,a.y),beat);
    let xy=fxRotate(0.43+0.25*cos(t*0.72))*p.yz;
    let yz=fxRotate(-0.83-0.17*sin(t*0.85))*p.xz;
    let front=gear(vec3f(p.x,xy),t*0.61,0.285+0.01*beat,25.0);
    let back=gear(vec3f(yz.x,p.y,yz.y),-0.41*t,0.366,34.0);
    var hit=vec2f(core,1);
    if front<hit.x {hit=vec2f(front,2);}
    if back<hit.x {hit=vec2f(back,3);}
    return hit;
}

fn trace(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let beat=beatAt(time);
    let yaw=fxRotate(0.15*sin(time*0.73)-0.10);
    let origin=ro-fxCenter-vec3f(0,0.013+0.019*sin(time*1.13),0);
    let xz=yaw*origin.xz;
    let dir=yaw*rd.xz;
    let o=1.052*vec3f(xz.x,origin.y,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    var color=fxFloor(ro,rd,vec3f(0.14,0.015,0.023)*(1.0+beat),0.34);
    let domain=fxBall(o,d,0.422);
    var limit=10.0;
    var t=domain.x;
    for(var i=0;i<121 && t<domain.y;i++){
        let p=o+d*t;
        let h=works(p,time,beat);
        if h.x<0.0004 {
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*works(p+e.xyy,time,beat).x+e.yyx*works(p+e.yyx,time,beat).x
                + e.yxy*works(p+e.yxy,time,beat).x+e.xxx*works(p+e.xxx,time,beat).x);
            let inner=max(0.0,dot(n,normalize(-p)));
            let rim=1.0-clamp(dot(-d,n),0.0,1.0);
            let reflectRay=reflect(d,n);
            limit=t;
            if h.y<1.5 {
                let noise=fbm3(p*31.0-vec3f(0,1.9*time,0));
                let bands=sin(p.y*51.0+4.0*noise+9.0*p.x-time*5.0);
                let edge=pow(rim,2.0);
                let key=pow(max(0.0,dot(reflectRay,normalize(vec3f(0.7,0.51,0.41)))),11.0);
                let light=0.32+0.39*noise+0.27*bands;
                color=vec3f(0.20,0.007,0.051)+vec3f(0.83,0.014,0.043)*(light+0.23*beat);
                color+=vec3f(1.0,0.43,0.17)*(0.55*edge+0.76*key+0.21*beat*light);
                let l=fxRotate(0.29*sin(time*1.76))*p.xz;
                let jewel=vec3f(l.x,p.y,l.y)/(1.0+0.12*beat);
                let border=abs(abs(jewel.z)-0.066);
                color+=vec3f(0.92,0.59,0.14)*fxGlow(border,0.0021);
                let bands2=abs(abs(jewel.z)-0.024);
                color+=vec3f(0.92,0.59,0.14)*fxGlow(bands2,0.0018);
                if abs(jewel.z)>0.084 {
                    let cut=fxFold(jewel.xy,10.0);
                    let facet=pow(0.5+0.5*cos(cut.z*1.256637+time*2.1),2.0);
                    color+=vec3f(0.30,0.055,0.104)*facet;
                    color+=vec3f(1.0,0.45,0.31)*pow(facet,6.0)*fxGlow(cut.y,0.0015);
                }
                color+=vec3f(0.73,0.14,0.31)*pow(abs(reflectRay.y),12.0);
            } else {
                let copper=select(vec3f(0.26,0.48,0.52),vec3f(0.98,0.49,0.16),h.y<2.5);
                let intensity=0.55*inner+0.17*rim;
                color=fxBrass(n,d,copper)*(0.82+0.24*noise3(p*188.0));
                color+=vec3f(1,0.14,0.055)*intensity*(1.0+0.56*beat);
            }
            break;
        }
        t+=h.x*0.74;
    }
    let glow=fxRay(-o,d);
    color+=vec3f(0.34,0.033,0.038)*exp(-glow*glow*19.0)*(0.53+0.38*beat);
    for(var j=0;j<64;j++){
        let seed=f32(j);
        let r=hash21(vec2f(seed,1.12));
        let age=fract(time/1.12+0.22-r*0.14);
        let dir2=fxPolar(seed*2.39996);
        let z=hash21(vec2f(seed,9.27))-0.5;
        let v=normalize(vec3f(dir2,1.6*z));
        let point=v*(0.081+0.342*(1.0-(1.0-age)*(1.0-age)));
        let arc=fxTrail(o,d,point,point-v*(0.005+0.055*(1.0-age)));
        if arc.z<limit && arc.x<0.036 {
            let intensity=(1.0-arc.y)*sin(3.14159*age);
            color+=mix(vec3f(1.0,0.22,0.035),vec3f(1.0,0.84,0.37),r)*intensity*fxGlow(arc.x,0.0029);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
