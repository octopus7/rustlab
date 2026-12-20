// Two portals at different heights, facing inward. Each is a stack of
// optical layers. The path and its derivative are shared across the seam.
fn gateAxis(k: f32) -> vec3f {
    return normalize(vec3f(-k*0.714,-k*0.30,0.64));
}

fn focus(k: f32) -> vec3f {
    return vec3f(k*0.246,0.30+0.088*k,-k*0.089);
}

fn arcPoint(h: f32,t: f32) -> vec3f {
    let s=clamp(h,0.0,1.0);
    let twist=fxPolar(fxTau*1.02*h+t*0.98);
    let bend=vec3f(0.0,0.087*twist.x,0.086*twist.y);
    return mix(focus(-1.0),focus(1.0),s)+(vec3f(0,0,0.128)+bend)*sin(s*3.141593);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let aqua=vec3f(0.033,0.82,1.0);
    let scarlet=vec3f(1.0,0.13,0.12);
    let period=time*0.63;
    let age=0.5-0.5*cos(fxTau*period);
    var c=fxFloor(ro,rd,vec3f(0.063,0.018,0.092),0.40);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    for(var j=0;j<2;j++){
        let k=2.0*f32(j)-1.0;
        let color=mix(aqua,scarlet,f32(j));
        let o=ro-focus(k);
        let n=gateAxis(k);
        let tangent=normalize(cross(n,vec3f(0,1,0)));
        let up=cross(tangent,n);
        let pulse=pow(0.5+k*(age-0.5),8.0);
        if floorT>0.0 {
            let r=length((o+floorT*rd).xz);
            c+=color*exp(-r*r*39.0)*(0.065+0.15*pulse);
        }
        for(var layer=0;layer<6;layer++){
            let f=f32(layer);
            let level = (f-2.5)*0.015;
            let radius=0.119+0.004*f+0.026*pulse;
            let grazing = abs(dot(rd,n));
            let coverage = smoothstep(0.08,0.30,grazing);
            // A plane intersection undersamples detail at grazing angles.
            // Blend into a rounded world-space rim even exactly edge-on.
            if coverage<1.0 && fxRay(o,rd)<radius+0.075 {
                var prev = n*level+tangent*radius;
                var best = 0.50;
                for(var s=1;s<=40;s++) {
                    let k0=fxPolar(fxTau*f32(s)/40.0);
                    let next=n*level+(tangent*k0.x+up*k0.y)*radius;
                    best=min(best,fxTrail(o,rd,prev,next).x);
                    prev=next;
                }
                c+=color*fxGlow(best,0.0025)*0.76*(1.0-coverage);
            }
            if coverage==0.0 {continue;}
            let t=fxPlane(o,rd,n,level);
            if t<0.0 || t>4.0 {continue;}
            let q=o+t*rd;
            let uv=vec2f(dot(q,tangent),dot(q,up));
            let r=length(uv);
            if r>0.26 {continue;}
            let a=atan2(uv.y,uv.x);
            if layer==2 {
                let vortex=fxRotate((0.16/(r+0.043)+1.7*time)*k)*uv;
                let fleck=fbm3(vec3f(vortex*42.0,time));
                let rings=0.5+0.5*sin(139.0*r+5.0*a+10.0*time+fleck*7.0);
                let flux=(1.0-smoothstep(0.126,0.133,r))*smoothstep(0.004,0.145,r);
                c+=color*flux*(0.12+0.69*fleck*rings+0.37*pulse);
            }
            let angle=k*time*1.67+f*0.44;
            let dash=smoothstep(-0.64,0.21,sin(6.0*(a-angle)+2.9*f));
            c+=color*fxGlow(r-radius,0.0025+0.0013*(1.0-grazing))*(0.17+0.57*dash)*coverage;
            if layer==4 {
                let sector=fxFold(fxRotate(angle)*uv,12.0);
                let halo=abs(abs(sector.x-radius-0.025)*0.66+abs(sector.y)-0.009);
                c+=vec3f(1.0,0.88,0.46)*fxGlow(halo,0.0019)*coverage;
            }
        }
        for(var i=0;i<22;i++) {
            let idx=f32(i);
            let h=fract(idx*0.618+time*0.55);
            let a=idx*2.74+k*2.2*h;
            let offset=(tangent*cos(a)+up*sin(a))*(0.128+h*(0.076+0.04*pulse))+n*0.092*h-o;
            c+=color*fxStar(offset,rd,0.0027)*sin(h*3.14159);
        }
    }
    for(var strand=0;strand<3;strand++){
        let n=f32(strand);
        var prev=arcPoint(0.0,time);
        for(var j=1;j<=36;j++){
            let h=f32(j)/36.0;
            let helix=fxPolar(h*fxTau*2.0+n*2.094-time*3.0)*0.018*sin(h*3.14159);
            let p=arcPoint(h,time)+vec3f(0.0,helix);
            let s=fxTrail(ro,rd,prev,p);
            let energy=0.16+0.86*exp(-12.0*abs(age-h));
            c+=mix(aqua,scarlet,h)*fxGlow(s.x,0.0021)*energy;
            prev=p;
        }
    }
    let pearl=arcPoint(age,time)-ro;
    let separation=fxRay(pearl,rd);
    let tint=mix(aqua,scarlet,age);
    let hit=fxBall(-pearl,rd,0.041);
    if hit.x<hit.y {
        let n=normalize(-pearl+rd*hit.x);
        let light=max(dot(n,normalize(vec3f(-1,1,1))),0.0);
        c=tint*(0.50+0.38*light)+vec3f(0.48*pow(light,6.0)+0.62*pow(1.0-abs(dot(n,rd)),2.0));
    }
    return c+tint*fxGlow(separation-0.041,0.0035)*0.75+vec3f(1.0,0.83,0.54)*fxStar(pearl+vec3f(-0.018,0.023,0.027),rd,0.0048);
}
