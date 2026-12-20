fn vessel(p: vec3f) -> vec2f {
    let r=length(p.xz);
    let top=abs(p.y-0.317);
    let collar=max(r-0.226,abs(top-0.247)-0.033)-0.004;
    let edge=length(vec2f(r-0.229,abs(top-0.247)-0.027))-0.009;
    let cap=max(r-0.188,abs(top-0.294)-0.015)-0.004;
    let skirt=length(vec2f(r-0.171,top-0.305))-0.009;
    let port=max(r-0.092,abs(p.y-0.649)-0.028)-0.004;
    let valve=length(vec2f(r-0.091,abs(p.y-0.655)-0.021))-0.007;
    let sector=fxFold(fxRotate(0.746)*p.xz,4.0);
    let brace=max(length(vec2f(sector.x-0.216,sector.y))-0.011,top-0.23);
    let bezel=max(length(vec2f(sector.x-0.224,sector.y))-0.031,abs(top-0.247)-0.025);
    let rivet=length(vec3f(sector.x-0.247,sector.y,top-0.247))-0.015;
    let dark=min(min(collar,cap),port);
    let brass=min(valve,min(min(edge,skirt),min(brace,bezel)));
    var d=vec2f(dark,1);
    if brass<d.x {d=vec2f(brass,2);}
    if rivet<d.x {d=vec2f(rivet,3);}
    return d;
}

fn puppet(p: vec3f,t: f32) -> vec2f {
    let q=p - vec3f(0.019*sin(t*1.74),0.321+0.022*sin(1.83*t),0.012);
    let w=fxRotate(0.47*sin(t*1.21))*q.xz;
    let h=vec3f(w.x,q.y-0.047,w.y);
    let head=length(h*vec3f(0.79,1.09,1.12))-0.083;
    let torso=length((h-vec3f(0,-0.094,-0.011))*vec3f(1.0,0.59,1.0))-0.054;
    let a=vec3f(abs(h.x),h.y,h.z);
    let hand=fxRod(a,vec3f(0.035,-0.074,0),vec3f(0.083,-0.061+0.029*sin(4.2*t+sign(h.x)),0.036))-0.013;
    let foot=fxRod(a,vec3f(0.027,-0.139,0),vec3f(0.046,-0.167,0.035))-0.015;
    let tail=max(0.0,-h.z-0.026);
    let tip=vec3f(h.x-0.092*sin(3.8*t+tail*21.6)*smoothstep(0.0,0.114,tail),h.y+0.134-tail*0.69,max(h.z+0.026,0.0));
    let fin=max(length(tip*vec3f(1.24,0.81,1.0))-0.034+tail*0.19,tail-0.133)*0.46;
    let gills=fxRotate(0.14*sin(3.61*t))*(a.xy-vec2f(0.083,0.003));
    let r=length(gills);
    let angle=atan2(gills.y,gills.x);
    let fan=max(abs(angle)-1.15,max(r-0.059-0.023*cos(7.4*angle),abs(a.z+0.002)-0.008))*0.46;
    let eye=length(vec3f(a.x-0.046,a.y-0.003,a.z-0.064))-0.016;
    let base=min(min(head,torso),min(hand,foot));
    var result=vec2f(base,4);
    if min(fin,fan)<result.x {result=vec2f(min(fin,fan),5);}
    if eye<result.x {result=vec2f(eye,6);}
    return result;
}

fn tankParts(p: vec3f,t: f32) -> vec2f {
    let d=vessel(p);
    let pet=puppet(p,t);
    return select(d,pet,pet.x<d.x);
}

fn tank(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let cyan=vec3f(0.035,0.88,0.94);
    let bronze=vec3f(0.96,0.59,0.19);
    var color=fxFloor(ro,rd,cyan*0.14,0.36);
    let box=boxRange(ro,rd,vec3f(-0.27,0,-0.27),vec3f(0.27,0.70,0.27));
    var s=box.x;
    var stop=8.0;
    for(var i=0;i<120 && s<box.y;i++){
        let p=ro+rd*s;
        let h=tankParts(p,t);
        if h.x<0.00042 {
            stop=s;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*tankParts(p+e.xyy,t).x+e.yyx*tankParts(p+e.yyx,t).x
                           +e.yxy*tankParts(p+e.yxy,t).x+e.xxx*tankParts(p+e.xxx,t).x);
            if h.y<3.5 {
                color=fxBrass(n,rd,select(vec3f(0.074,0.123,0.16),bronze,h.y>1.5));
                if h.y>2.5 {color+=cyan;}
                if p.y>0.68 {
                    let spoke=fxFold(fxRotate(t*0.67)*p.xz,6.0);
                    let d=abs(abs(spoke.x-0.042)*0.51+abs(spoke.y)-0.0175);
                    color+=bronze*fxGlow(length(p.xz)-0.078,0.002)+cyan*fxGlow(d,0.0018);
                }
                let seam=abs(abs(p.y-0.317)-0.241);
                let glyph=abs(sin(21.0*atan2(p.z,p.x)));
                if seam<0.028 {color+=0.5*cyan*fxGlow(seam+0.021*glyph,0.003);}
            } else {
                let light=max(dot(n,normalize(vec3f(-0.64,0.86,0.57))),0.0);
                let fresnel=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.5);
                let base=select(vec3f(1.0,0.58,0.49),vec3f(0.94,0.071,0.21),h.y>4.5);
                color=base*(0.69+0.51*light)+vec3f(0.29,0.61,0.69)*fresnel;
                if h.y<4.5 {
                    let q=p - vec3f(0.019*sin(t*1.74),0.321+0.022*sin(1.83*t),0.012);
                    let local=fxRotate(0.47*sin(t*1.21))*q.xz;
                    let uv=vec2f(local.x,q.y-0.047);
                    if local.y>0.048 {
                        let mouth=max(abs(length(uv-vec2f(0,0.001))-0.016),uv.y+0.006);
                        color=mix(color,vec3f(0.28,0.042,0.086),1.0-smoothstep(0.0014,0.0032,mouth));
                        let cheek=vec2f(abs(uv.x)-0.056,(uv.y+0.019)*1.9);
                        color=mix(color,vec3f(1.0,0.17,0.28),0.78*exp(-dot(cheek,cheek)*5263.0));
                    }
                    let spot=length(uv-vec2f(0,-0.109));
                    if local.y>0.012 {
                        color=mix(color,vec3f(1.0,0.79,0.51),1.0-smoothstep(0.022,0.041,spot));
                        color+=vec3f(0.14,0.32,0.31)*fxGlow(spot,0.012)*(0.7+0.58*sin(t*6.0));
                    }
                }
                if h.y>5.5 {
                    let glint=pow(max(dot(n,normalize(vec3f(-0.38,0.48,0.82))),0.0),27.0);
                    color=vec3f(0.04,0.013,0.091)+glint;
                }
            }
            break;
        }
        s+=h.x*0.84;
    }
    // Depth bound the transparent glass and suspended air bubbles.
    let axis=dot(rd.xz,rd.xz);
    let u=dot(ro.xz,rd.xz)/axis;
    let det=u*u-(dot(ro.xz,ro.xz)-0.208*0.208)/axis;
    if det>0.0 {
        let front=-u-sqrt(det);
        let p=ro+rd*front;
        if front<stop && abs(p.y-0.317)<0.244 {
            let n=normalize(vec3f(p.x,0,p.z));
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
            let streak=exp(-96.0*pow(abs(reflect(rd,n).x-0.71),2.0));
            let span=min(-u+sqrt(det),stop)-front;
            color=color*exp(-0.8*span)+cyan*(0.28*span+0.41*rim)+vec3f(0.77,0.92,1.0)*(0.41*streak);
        }
    }
    for(var j=0;j<44;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f,2.3));
        let age=fract(t*(0.21+0.39*seed)+f*0.619);
        let p=fxPolar(2.39*f+0.32*sin(age*6.4))*(0.117+0.063*seed);
        let delta=vec3f(p.x,0.096+0.443*age,p.y)-ro;
        if dot(delta,rd)<stop {
            let d=fxRay(delta,rd);
            color+=cyan*fxGlow(d-(0.003+seed*0.007),0.0017)*sin(3.14159*age)*0.72;
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(tank(ro,normalize(rd+shift),time)+tank(ro,normalize(rd-shift),time));
}
