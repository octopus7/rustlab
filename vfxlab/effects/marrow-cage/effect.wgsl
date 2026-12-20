fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

// Six paired ribs grow from the spinal column towards a gap in front.
// Bind elevation to azimuth so neighbouring ribs stay evenly spaced.
fn thorax(p: vec3f, beat: f32) -> vec2f {
    let side=abs(p.x);
    let y=p.y;
    let z=p.z;
    let phi=atan2(side,-z);
    let u=phi/3.1415926;
    let drop=0.048*sin(phi)+u*u*0.046;
    let index=clamp(round((y+drop+0.119)/0.063),0,5);
    let h=index*0.063-0.119;
    let curve=1.0-0.038*(index-2.31)*(index-2.31);
    let radius=0.24*curve+0.016*beat*sin(phi);
    let depth=0.173+0.027*curve;
    let distance=length(vec2f(side/radius,z/depth))-1;
    let section=vec2f(distance*0.181,(y+drop-h)*0.917);
    let gap=0.742-0.052*(index-2.53)*(index-2.53)+0.164*beat;
    let reach=(3.1415926-phi-gap)*0.193;
    let ring=length(vec3f(section,min(reach,0.0)))-0.019;
    let knob=length(vec3f(section,reach))-0.025;
    var h0=vec2f(ring*0.67,1);
    h0=unite(h0,vec2f(knob*0.64,2));
    // The chain of vertebrae bends from the neck into a short tail.
    let v=clamp(round((y+0.237)/0.054),0,10);
    let jointY=0.054*v-0.237;
    let spine=vec3f(side,y-jointY,z+0.19-0.87*jointY*jointY);
    let vertebra=length(spine*vec3f(0.92,1.23,0.93))-0.042;
    let spur=fxRod(spine,vec3f(0,0,-0.021),vec3f(0,0.008,-0.078))-0.012;
    let back=smoothMin(vertebra,spur,0.014);
    h0=unite(h0,vec2f(back*0.64,1));
    let collar=fxRod(vec3f(side,y,z),vec3f(0,0.222,-0.154),vec3f(0.198,0.198,0.017))-0.017;
    let socket=length(vec3f(side-0.198,y-0.198,z-0.017))-0.032;
    h0=unite(h0,vec2f(collar,1));
    h0=unite(h0,vec2f(socket,2));
    let size=1.0+beat*0.173;
    let v0=(p-vec3f(0,0.017,0.092))/size;
    let q=vec3f(abs(v0.x),v0.y,v0.z);
    let lobe=length((q-vec3f(0.056,0.048,0))*vec3f(1,1,1.09))-0.076;
    let cone=max(length(q.xz*vec2f(1,1.48))-0.107-0.69*q.y,q.y-0.026);
    let core=smoothMin(cone,lobe,0.031);
    return unite(h0,vec2f(core*0.55*size,3));
}

fn prison(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let phase=4.96*time;
    let beat=pow(0.5+0.5*cos(phase),7.0)+0.43*pow(0.5+0.5*cos(phase-1.53),11.0);
    let yaw=0.226*cos(time*1.84);
    let xz=fxRotate(yaw)*ro.xz;
    let dt=fxRotate(yaw)*rd.xz;
    let o=vec3f(xz.x,ro.y-0.319-0.024*cos(time*2.39),xz.y);
    let d=vec3f(dt.x,rd.y,dt.y);
    let ember=vec3f(1.13,0.031,0.087);
    let ivory=vec3f(0.89,0.788,0.573);
    let amethyst=vec3f(0.391,0.057,0.671);
    let span=fxBall(o,d,0.446);
    var color=fxFloor(ro,rd,ember*(0.141+0.152*beat),0.242);
    var depth=9.0;
    var t=span.x;
    for(var j=0;j<153 && t<span.y;j++){
        let p=o+d*t;
        let h=thorax(p,beat);
        if h.x<0.00046 {
            depth=t;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*thorax(p+e.xyy,beat).x+e.yyx*thorax(p+e.yyx,beat).x
                +e.yxy*thorax(p+e.yxy,beat).x+e.xxx*thorax(p+e.xxx,beat).x);
            let lit=max(0.0,dot(n,normalize(vec3f(-0.56,0.74,0.42))));
            let edge=pow(clamp(1.0+dot(d,n),0,1),2.67);
            let grain=fbm3(p*49.0);
            let fleck=noise3(p*199.0);
            let light=max(0.0,dot(n,normalize(vec3f(0,0.017,0.092)-p)));
            color=ivory*(0.19+0.74*lit)*(0.61+0.36*grain+0.26*fleck);
            color+=ember*light*(0.41+0.49*beat)+amethyst*edge*0.57;
            if h.y==2 {
                color=fxBrass(n,d,vec3f(0.97,0.51,0.14))+ember*light*0.57;
            }
            if h.y==3 {
                let v=fbm3(p*18.0+vec3f(0,time*0.87,0));
                let vein=fxGlow(v-0.49,0.031);
                let strip=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.43,0.67,0.62)))),19.0);
                color=ember*(0.31+0.52*lit+0.37*beat+0.39*v);
                color+=vec3f(1.11,0.38,0.16)*(0.65*vein+0.87*edge+1.2*strip);
            }
            break;
        }
        t+=h.x*0.79;
    }
    let heart=vec3f(0,0.017,0.092)-o;
    if dot(heart,d)<depth+0.154 {
        let r=fxRay(heart,d);
        color+=ember*exp(-43.0*r*r)*(0.19+0.39*beat);
    }
    // A pair of counter-rotating trails gathers at each heartbeat.
    for(var k=0;k<2;k++){
        let s=select(-1.0,1.0,k==0);
        var prev=vec3f(0);
        var trace=0.0;
        for(var j=0;j<=49;j++){
            let u=f32(j)/49.0;
            let orbit=fxPolar(s*(7.1*u-1.36*time)+f32(k)*3.14159)*(0.301+0.046*sin(3.27*u+time));
            let p=vec3f(orbit.x,0.49*u-0.236,orbit.y);
            if j>0 {
                let ray=fxTrail(o,d,prev,p);
                if ray.z<depth {
                    trace=max(trace,fxGlow(ray.x,0.0017+0.0018*beat)*sin(u*3.14159));
                }
            }
            prev=p;
        }
        color+=mix(ember,amethyst,f32(k))*trace;
    }
    for(var k=0;k<57;k++){
        let id=f32(k);
        let u=fract(time*0.38+0.618*id);
        let orbit=fxPolar(id*1.93+u*2.12)*(0.22+0.13*hash21(vec2f(3.8,id)));
        let v=vec3f(orbit.x,0.67*u-0.289,orbit.y)-o;
        if dot(v,d)<depth {
            color+=mix(ember,ivory,0.45*beat+0.19)*fxStar(v,d,0.0019+0.00086*beat)*sin(u*3.14159);
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(prison(ro,normalize(rd+e),time)+prison(ro,normalize(rd-e),time));
}
