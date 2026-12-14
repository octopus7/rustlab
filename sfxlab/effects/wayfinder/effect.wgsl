fn compassShape(p: vec3f, a: f32) -> vec2f {
    let r=length(p.xy);
    let section=vec2f(r,p.z);
    let shell=max(r-0.282,abs(p.z+0.019)-0.026)-0.004;
    let disk=max(r-0.257,abs(p.z-0.012)-0.004);
    let lip=length(section-vec2f(0.277,0.014))-0.014;
    let ridge=length(section-vec2f(0.285,-0.031))-0.008;
    let neck=max(length(p.xz)-0.022,abs(p.y-0.301)-0.032);
    let ring=length(vec2f(length(p.xy-vec2f(0,0.371))-0.051,p.z))-0.009;
    let housing=min(min(shell,lip),min(ridge,min(ring,neck)));
    var hit=vec2f(housing,1.0);
    if disk<hit.x {hit=vec2f(disk,2.0);}
    let q=fxRotate(-a)*p.xy;
    let halfEdge=abs(q.x)+0.205*abs(q.y)-0.045;
    let needle=max(abs(p.z-0.046)+abs(q.x)*0.22-0.016,halfEdge)*0.90;
    if needle<hit.x {hit=vec2f(needle,select(4.0,3.0,q.y>0));}
    let knob=min(max(r-0.034,abs(p.z-0.045)-0.027),length(section-vec2f(0.031,0.068))-0.006);
    if knob<hit.x {hit=vec2f(knob,1.0);}
    let rivet=length(p-vec3f(0,0,0.071))-0.024;
    if rivet<hit.x {hit=vec2f(rivet,5.0);}
    return hit;
}

fn windRose(p: vec2f,a: f32,t: f32) -> vec3f {
    let gold=vec3f(1.0,0.71,0.32);
    let ink=vec3f(0.016,0.055,0.079);
    let r=length(p);
    let v=fxFold(p,4.0);
    let q=fxFold(fxRotate(0.785398)*p,4.0);
    let cardinal=abs(v.y)+0.28*v.x-0.054;
    let minor=abs(q.y)+0.30*q.x-0.039;
    let tick=fxFold(p,60.0);
    let big=abs(tick.z-5.0*round(tick.z*0.20))<0.01;
    let notch=abs(tick.y)+max(abs(tick.x-0.230)-select(0.007,0.013,big),0.0);
    var col=ink*(0.67+0.58*noise3(vec3f(p*93.0,2)));
    if minor<0.0 {col=mix(gold,ink,select(0.89,0.39,q.y>0.0));}
    if cardinal<0.0 {col=mix(gold,ink,select(0.55,0.07,v.y>0.0));}
    let sharp=min(min(abs(cardinal),max(abs(minor),-cardinal)),abs(r-0.207));
    let circles=min(abs(r-0.114),abs(r-0.249));
    col+=gold*(fxGlow(sharp,0.0012)*0.49+fxGlow(circles,0.001)*0.36);
    col+=gold*fxGlow(notch,select(0.0013,0.0025,big))*0.87;
    let sweep=fxRotate(-a)*p;
    let angle=atan2(sweep.x,sweep.y);
    let sector=exp(-3.1*abs(angle))*smoothstep(0.05,0.11,r);
    col+=vec3f(0.031,0.83,0.72)*sector*0.66;
    return col+gold*0.14*smoothstep(0.75,1.0,cos(95.0*r-1.8*t));
}

fn navigate(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let pitch=fxRotate(0.77+0.09*sin(1.6*t));
    let yaw=fxRotate(0.39*cos(1.72*t));
    let eye=ro-vec3f(0.0,0.26+0.016*sin(2.76*t),0.0);
    let u=yaw*eye.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,pitch*vec2f(eye.y,u.y));
    let d=vec3f(v.x,pitch*vec2f(rd.y,v.y));
    let phase=fract(t*0.231);
    let lock=smoothstep(0.08,0.39,phase);
    let mark=0.73+0.39*sin(t*0.812);
    let a=mark+fxTau*lock+0.42*sin(phase*fxTau*7.0)*(1.0-lock);
    let gold=vec3f(1.0,0.68,0.25);
    let teal=vec3f(0.069,0.91,0.83);
    var col=fxFloor(ro,rd,vec3f(0.11,0.16,0.19),0.27);
    let span=boxRange(o,d,vec3f(-0.32,-0.32,-0.064),vec3f(0.32,0.46,0.115));
    var depth=span.x;
    var far=5.0;
    for(var j=0;j<85 && depth<span.y;j++){
        let p=o+depth*d;
        let hit=compassShape(p,a);
        if hit.x<0.00038 {
            let e=vec2f(0.00057,-0.00057);
            let n=normalize(e.xyy*compassShape(p+e.xyy,a).x + e.yyx*compassShape(p+e.yyx,a).x +
                            e.yxy*compassShape(p+e.yxy,a).x + e.xxx*compassShape(p+e.xxx,a).x);
            let r=length(p.xy);
            let id=i32(hit.y);
            col=fxBrass(n,d,gold)*(0.78+0.30*noise3(p*159.0))+gold*0.071;
            if id==1 && p.z< -0.044 {
                let rays=fxFold(p.xy,12.0);
                let sun=abs(abs(rays.x-0.137)*0.33+abs(rays.y)-0.03);
                col*=vec3f(0.43,0.44,0.59);
                col+=gold*fxGlow(min(sun,abs(r-0.234)),0.002);
            }
            if id==2 {
                col=windRose(p.xy,a,t);
                let xy=fxRotate(-a)*(p.xy-vec2f(0.008,-0.008));
                let shadow=abs(xy.x)+0.205*abs(xy.y)-0.045;
                col*=0.36+0.64*smoothstep(-0.008,0.014,shadow);
            }
            if id==3 || id==4 {
                let dye=select(vec3f(0.69,0.87,0.94),vec3f(1.0,0.053,0.065),id==3);
                let needle=fxRotate(-a)*p.xy;
                col=0.68*fxBrass(n,d,dye)+dye*select(0.142,0.35,needle.x>0.0);
                col+=gold*fxGlow(abs(needle.x)+0.205*abs(needle.y)-0.042,0.0018);
            }
            if id==5 {col=fxBrass(n,d,teal)+teal*0.18;}
            if id==1 && abs(p.z+0.011)<0.009 && r>0.27 {
                let rivets=fxFold(p.xy,84.0);
                col*=0.25+0.71*smoothstep(0.002,0.005,abs(rivets.y));
            }
            far=depth;
            break;
        }
        depth+=0.93*hit.x;
    }
    // A weak reflection moves across the crystal cover independently
    // from the motion of both the dial and the magnetic needle.
    let glass=fxPlane(o,d,vec3f(0,0,1),0.079);
    if glass>0.0 && glass<far && d.z<0.0 {
        let loc=(o+d*glass).xy;
        let r=length(loc);
        let n=normalize(vec3f(loc*0.61,1));
        let refl=reflect(d,n);
        let glare=fxGlow(refl.x+0.25*refl.y+0.31,0.056);
        let radial=1.0-smoothstep(0.22,0.261,r);
        col+=vec3f(0.07,0.19,0.22)*radial*glare;
        col+=teal*0.068*fxGlow(r-0.245,0.004);
    }
    let heading=fxPolar(a+1.5707963);
    let north=vec3f(heading*0.306,0.208+0.041*cos(2.5*t));
    let ray=north-o;
    if dot(ray,d)<far {
        col+=vec3f(0.33,1.0,0.95)*(fxStar(ray,d,0.015)+0.19*fxGlow(fxRay(ray,d),0.067));
        for(var j=0;j<9;j++){
            let x=fxTau*f32(j)/9.0+t;
            let q=ray+vec3f(fxPolar(x)*0.055,0.016*sin(4.0*x+3.0*t));
            col+=gold*fxStar(q,d,0.0028);
        }
    }
    var prev=vec3f(heading*0.213,0.051);
    for(var j=1;j<=18;j++){
        let step=f32(j)/18.0;
        let arc=0.034*sin(3.14159*step);
        let at=mix(vec3f(heading*0.213,0.051),north,step)+vec3f(heading.y,-heading.x,0.7)*arc;
        let line=fxTrail(o,d,prev,at);
        if line.z<far {col+=teal*fxGlow(line.x,0.0027)*(0.27+0.46*pow(0.5+0.5*cos(19.0*step-t*6.7),2.0));}
        prev=at;
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(navigate(ro,normalize(rd+footprint),time) + navigate(ro,normalize(rd-footprint),time));
}
