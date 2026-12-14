// Spring-driven metronome, with a movable weight and luminous retentive arc.
fn cabinet(p: vec3f) -> vec2f {
    let q=abs(p);
    let width=0.175-0.24*p.y;
    let sides=vec2f(q.x-width,q.z-0.059);
    let casing=max(max(sides.x,sides.y),abs(p.y-0.316)-0.264);
    let base=fxBox(p-vec3f(0,0.043,0),vec3f(0.196,0.025,0.092))-0.009;
    let bezel=max(max(q.x+0.24*p.y-0.147,q.z-0.064),abs(p.y-0.339)-0.221);
    var s=vec2f(min(casing,base),1);
    if bezel<s.x {s=vec2f(bezel,2);}
    let wires=length(sides)-0.007;
    let collar=fxBox(q-vec3f(0,0.076,0),vec3f(0.179,0.003,0.076))-0.005;
    let crown=fxBox(p-vec3f(0,0.583,0),vec3f(0.039,0.005,0.064))-0.006;
    let finial=length(p-vec3f(0,0.608,0))-0.022;
    let feet=length(vec3f(q.x-0.168,p.y-0.02,q.z-0.073))-0.021;
    let metal=min(min(crown,finial),min(max(wires,abs(p.y-0.312)-0.272),min(collar,feet)));
    if metal<s.x {s=vec2f(metal,3);}
    return s;
}

fn pendulum(p: vec3f, angle: f32, m: f32) -> vec2f {
    let bob=fxRotate(angle)*(p.xy-vec2f(0,0.157));
    let q=vec3f(bob,p.z-0.094);
    let arm=fxBox(q-vec3f(0,0.212,0),vec3f(0.006,0.215,0.006))-0.0025;
    let base=max(length(q.xy)-0.043,abs(q.z+0.012)-0.027);
    let block=fxBox(q-vec3f(0,m,0),vec3f(0.029,0.035,0.013))-0.006;
    let pivot=length(vec3f(q.xy,q.z-0.015))-0.028;
    let jewel=length(q-vec3f(0,m,0.023))-0.018;
    let shaft=min(min(arm,base),block);
    let stone=min(pivot,jewel);
    return select(vec2f(shaft,3),vec2f(stone,4),stone<shaft);
}

fn object(p: vec3f, angle: f32, m: f32) -> vec2f {
    let a=cabinet(p);
    let b=pendulum(p,angle,m);
    return select(a,b,b.x<a.x);
}

fn rewind(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(-0.29+0.17*cos(time*1.4));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let brass=vec3f(0.96,0.59,0.21);
    let azure=vec3f(0.26,0.56,0.98);
    let phase=3.6*time+0.77*sin(1.63*time);
    let angle=0.781*sin(phase);
    let weight=0.244+0.087*cos(1.63*time);
    let beat=pow(abs(sin(phase)),12.0);
    let bounds=boxRange(o,d,vec3f(-0.35,-0.04,-0.13),vec3f(0.35,0.66,0.15));
    var col=fxFloor(ro,rd,vec3f(0.07,0.073,0.16)*(0.54+beat),0.37);
    var t=bounds.x;
    var limit=8.0;
    for(var i=0;i<97 && t<bounds.y;i++){
        let p=o+t*d;
        let s=object(p,angle,weight);
        if s.x<0.0004 {
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*object(p+e.xyy,angle,weight).x+e.yyx*object(p+e.yyx,angle,weight).x
                    +e.yxy*object(p+e.yxy,angle,weight).x+e.xxx*object(p+e.xxx,angle,weight).x);
            let grain=0.71+0.41*noise3(p*vec3f(167,12,65));
            col=fxBrass(n,d,vec3f(0.57,0.113,0.039))*grain;
            if s.y<1.5 && p.y>0.086 && abs(n.x)>0.69 {
                let q=vec2f(abs(p.z),abs(p.y-0.313));
                let line=abs(q.x+0.22*q.y-0.044);
                let filigree=abs(q.x+0.39*abs(q.y-0.051)-0.025);
                col+=brass*(0.58*fxGlow(line,0.0016)+0.49*fxGlow(filigree,0.0012));
            }
            if s.y>1.5 {
                let gauge=fract(p.y*48.0);
                let k=floor(48.0*p.y);
                let lengthX=select(0.021,0.034,k%4.0==0.0);
                let tick=max(abs(p.x)-min(lengthX,0.136-0.239*p.y),abs(gauge-0.5)*0.02-0.00072);
                col=fxBrass(n,d,vec3f(0.057,0.18,0.19))+brass*fxGlow(max(0.0,tick),0.00094);
            }
            if s.y>2.5 {col=fxBrass(n,d,brass);}
            if s.y>3.5 {col=fxBrass(n,d,azure)+azure*(0.21+0.52*beat);}
            limit=t;
            break;
        }
        t+=s.x*0.89;
    }
    let pivot=vec3f(0,0.157,0.094);
    let tip=pivot+vec3f(fxRotate(-angle)*vec2f(0,0.43),0);
    if dot(tip-o,d)<limit+0.019 {
        col+=brass*(0.41+beat)*fxStar(tip-o,d,0.009);
    }
    let z=fxPlane(o,d,vec3f(0,0,1),0.101);
    if z>0.0 && z<limit+0.001 {
        let q=(o+d*z-pivot).xy;
        let polar=atan2(q.x,q.y);
        let radius=length(q);
        let zone=1.0-smoothstep(0.78,0.795,abs(polar));
        let rays=abs(fract(polar*24.0+0.5)-0.5);
        let tick=max(0.0,abs(radius-0.445)-0.010)+0.0167*rays;
        let outline=fxGlow(radius-0.432,0.0024);
        let marking=fxGlow(tick,0.00156);
        col+=brass*zone*(0.63*outline+0.71*marking);
        for(var i=1;i<8;i++){
            let f=f32(i);
            let old=0.781*sin(phase-0.119*f);
            let line=abs(polar-old)*radius;
            let lengthMask=smoothstep(0.113,0.33,radius)*(1.0-smoothstep(0.409,0.443,radius));
            col+=azure*exp(-f*0.31)*fxGlow(line,0.0051)*lengthMask;
        }
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    if floorT>0.0 && floorT<limit {
        let tile=(o+d*floorT).xz;
        let age=fract(phase/3.14159+0.5);
        let radius=length(tile*vec2f(0.84,1.23));
        col+=azure*fxGlow(radius-0.14-0.23*age,0.0048)*exp(-age*2.5);
        col+=brass*fxGlow(radius-0.143-0.23*age,0.0021)*exp(-age*2.1);
    }
    // Each reversal throws a short plume from the struck end of the dial.
    for(var i=0;i<28;i++){
        let k=f32(i);
        let side=select(1.0,-1.0,i%2==1);
        let h=fract(phase/fxTau+select(0.25,0.75,side>0.0));
        if h>0.47 {continue;}
        let age=h/0.47;
        let emission=pivot+vec3f(fxRotate(-0.781*side)*vec2f(0,0.43),0);
        let f=hash21(vec2f(k,7));
        let dir=fxPolar(k*2.4);
        let q=emission+vec3f(0.103*dir.x*age,age*(1.0-age)*(0.24+0.29*f),0.23*dir.y*age);
        if dot(q-o,d)<limit {col+=mix(azure,brass,f)*fxGlow(fxRay(q-o,d),0.0028)*(1.0-age);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(rewind(ro,normalize(rd+0.23*(du+dv)),time)
             + rewind(ro,normalize(rd-0.23*(du+dv)),time));
}
