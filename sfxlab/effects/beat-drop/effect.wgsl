// The bass crystal falls once per measure. Each block responds after a radial delay.
fn bassHeight(u: f32) -> f32 {
    return 0.141+0.362*smoothstep(0.02,0.59,u)*(1.0-smoothstep(0.78,1.0,u));
}

fn bassMap(p: vec3f, age: f32, clock: f32) -> vec3f {
    let a=fxRotate(-clock*2.32)*p.xz;
    let q=vec3f(a.x,p.y-bassHeight(age),a.y);
    let gem=dot(abs(q),vec3f(0.594,0.519,0.594))-0.070;
    let apex=abs(q.y)-0.119;
    var h=vec3f(max(gem,apex),1,age);
    let r=length(p.xz);
    let floor=max(r-0.354,abs(p.y-0.018)-0.016);
    if floor<h.x {h=vec3f(floor,2,0);}
    for(var j=0;j<2;j++){
        let i=f32(j);
        let radius=0.218+0.103*i;
        let count=24.0+16.0*i;
        let f=fxFold(p.xz,count);
        let delay=0.073+i*0.097;
        let phase=fract(age-delay);
        for(var j2=-1;j2<=1;j2++){
            let da=f32(j2)*fxTau/count;
            let local=fxRotate(-da)*f.xy;
            let a2=f.z*fxTau/count+da;
            let overtone=0.49+0.29*sin(7.0*a2+3.7*clock)+0.22*cos(3.0*a2-8.4*clock);
            let impact=exp(-5.1*phase);
            let height=0.039+0.287*impact*(0.33+0.67*overtone)+0.095*overtone*overtone;
            let block=fxBox(vec3f(local.x-radius,p.y-height*0.5-0.029,local.y),vec3f(0.021,height*0.5,0.018))-0.0037;
            if block<h.x {h=vec3f(block,3.0+i,impact);}
        }
    }
    return h;
}

fn bass(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let age=fract(time*0.704-0.194);
    let burst=exp(-3.95*age);
    let acid=vec3f(0.54,1.0,0.041);
    let violet=vec3f(0.51,0.075,1.0);
    let mint=vec3f(0.021,1.0,0.56);
    var rgb=fxFloor(ro,rd,violet*0.255,0.404);
    let box=boxRange(ro,rd,vec3f(-0.375,0,-0.375),vec3f(0.375,0.638,0.375));
    var z=box.x;
    var depth=10.0;
    for(var j=0;j<91 && z<box.y;j++){
        let p=ro+z*rd;
        let h=bassMap(p,age,time);
        if h.x<0.0004 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xxx*bassMap(p+e.xxx,age,time).x+e.xyy*bassMap(p+e.xyy,age,time).x+
                e.yxy*bassMap(p+e.yxy,age,time).x+e.yyx*bassMap(p+e.yyx,age,time).x);
            let angle=atan2(p.z,p.x);
            let r=length(p.xz);
            if h.y==1.0 {
                let facet=vec3f(0.39,0.11,0.72)+0.29*sin(vec3f(0,2,4)+n.x*6.7+time);
                let rel=p.y-bassHeight(age);
                rgb=fxBrass(n,rd,facet)+violet*(0.38+burst)+acid*0.53*fxGlow(rel,0.009);
            } else if h.y==2.0 {
                let rill=min(abs(r-0.146),abs(r-0.268));
                rgb=vec3f(0.062,0.016,0.123)+0.24*fxBrass(n,rd,violet);
                rgb+=mint*fxGlow(rill,0.003);
                rgb+=acid*fxGlow(r-1.89*age,0.008);
            } else {
                let tint=mix(violet,select(mint,acid,h.y==4.0),0.18+0.81*h.z);
                let band=fract(53.0*p.y);
                let light=0.47+0.34*sin(17.0*angle+6.0*time);
                rgb=fxBrass(n,rd,tint*0.47)+tint*(0.44+light)*smoothstep(0.08,0.26,band);
                if n.y>0.45 {rgb+=tint*0.92;}
            }
            depth=z;
            break;
        }
        z+=min(0.026,0.81*h.x);
    }
    let center=vec3f(0,bassHeight(age),0);
    let r=fxRay(center-ro,rd);
    if dot(center-ro,rd)<depth+0.135 {
        rgb+=violet*0.49*exp(-95.0*r*r);
    }
    for(var j=0;j<12;j++){
        let k=f32(j);
        let dir=fxPolar(k*0.523599-2.32*time);
        let p0=vec3f(0.112*dir.x,0.034,0.112*dir.y);
        let p1=center+vec3f(0.046*dir.y,-0.067,-0.046*dir.x);
        let line=fxTrail(ro,rd,p0,p1);
        let power=0.41+0.37*sin(15.0*time-4.0*k-11.0*line.y);
        if line.z<depth {rgb+=mint*power*(1.0-burst)*fxGlow(line.x,0.0021);}
    }
    for(var j=0;j<3;j++){
        let k=f32(j);
        let u=fract(age+0.896*k);
        let plane=fxPlane(ro,rd,vec3f(0,1,0),0.053+0.37*u);
        if plane>0.0 && plane<depth {
            let q=ro+rd*plane;
            let a=atan2(q.z,q.x);
            let amp=exp(-3.3*u);
            let wave=0.029+0.42*(1.0-exp(-5.7*u))+0.013*sin(24.0*a-7.0*time);
            let tint=mix(acid,mint,k*0.5);
            rgb+=tint*amp*fxGlow(length(q.xz)-wave,0.009);
        }
    }
    for(var j=0;j<89;j++){
        let k=f32(j);
        let rand=hash21(vec2f(k,3));
        let u=clamp(age*(1.14+0.83*rand),0.0,1.0);
        let tint=mix(violet,mint,rand);
        let a=fxPolar(2.4*k+0.72*u);
        let p=vec3f(0,0.076,0)+vec3f(a.x*0.368,(1.0-u)*(0.57+1.54*rand),a.y*0.368)*u;
        let speed=vec3f(a.x*0.025,0.087*(0.5-u),a.y*0.025);
        let h=fxTrail(ro,rd,p,p-speed);
        if h.z<depth {rgb+=tint*(1.0-u)*fxGlow(h.x,0.0039);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(bass(ro,normalize(rd+0.23*(du+dv)),time)
             + bass(ro,normalize(rd-0.23*(du+dv)),time));
}
