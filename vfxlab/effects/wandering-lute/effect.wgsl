// Pear-shaped lute, carved rosette and a bent pegbox.
fn luteMap(p: vec3f) -> vec2f {
    let y=p.y+0.116;
    let q=vec3f(p.x*(1.0+1.84*y),y*0.803,p.z-0.053);
    let r=length(q.xy);
    let back=max(0.65*(length(q)-0.161),p.z-0.053);
    let table=max(0.65*(r-0.16),abs(p.z-0.056)-0.005);
    let ring=0.76*length(vec2f(r-0.157,p.z-0.058))-0.0049;
    let hole=max(length(p.xy+vec2f(0,0.079))-0.063,0.012-p.z);
    let body=max(min(back,table),-hole);
    let neck=fxBox(p-vec3f(0,0.171,0.034),vec3f(0.036,0.144,0.018))-0.005;
    let fret=fxBox(p-vec3f(0,0.157,0.058),vec3f(0.037,0.153,0.003));
    let key=fxRotate(1.08)*(p.yz-vec2f(0.334,-0.001));
    let pegbox=fxBox(vec3f(p.x,key),vec3f(0.04,0.065,0.016))-0.005;
    let z=clamp(round(key.x/0.023),-2.0,2.0);
    let peg=length(vec3f(abs(p.x)-0.052,key.x-z*0.023,key.y))-0.011;
    let bridge=fxBox(p-vec3f(0,-0.217,0.068),vec3f(0.082,0.009,0.007))-0.003;
    var h=vec2f(min(body,min(pegbox,neck)),1);
    if table<h.x+0.0001 && hole>0.0 {h=vec2f(min(h.x,table),2);}
    if min(ring,peg)<h.x {h=vec2f(min(ring,peg),3);}
    if min(fret,bridge)<h.x {h=vec2f(min(fret,bridge),4);}
    return h;
}

fn serenade(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let az=fxRotate(0.53*sin(1.8*time));
    let roll=fxRotate(0.79+0.08*cos(2.89*time));
    let q=ro-vec3f(0,0.354+0.026*sin(2.35*time),0);
    let a=vec3f(az*q.xz,q.y).xzy;
    let b=vec3f(az*rd.xz,rd.y).xzy;
    let o=vec3f(roll*a.xy,a.z);
    let d=vec3f(roll*b.xy,b.z);
    let ivory=vec3f(1.0,0.829,0.56);
    let gold=vec3f(1.0,0.583,0.126);
    let teal=vec3f(0.059,0.871,0.72);
    let dark=vec3f(0.129,0.038,0.019);
    var rgb=fxFloor(ro,rd,vec3f(0.161,0.069,0.043),0.313);
    let box=boxRange(o,d,vec3f(-0.216,-0.329,-0.129),vec3f(0.216,0.401,0.082));
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<112 && t<box.y;i++){
        let p=o+d*t;
        let h=luteMap(p);
        if h.x<0.00035 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xxx*luteMap(p+e.xxx).x+e.xyy*luteMap(p+e.xyy).x+e.yxy*luteMap(p+e.yxy).x+e.yyx*luteMap(p+e.yyx).x);
            let lit=0.65+0.35*dot(n,normalize(vec3f(-0.51,0.78,0.57)));
            let grain=0.73+0.44*noise3(p*vec3f(241,18,177));
            let back=atan2(p.x,p.z-0.053);
            rgb=mix(dark,vec3f(0.624,0.221,0.057),smoothstep(-0.14,0.13,cos(15.0*back)))*grain*lit;
            if p.y>0.085 {rgb=dark*lit*grain;}
            if h.y==2.0 {
                let rel=p.xy+vec2f(0,0.079);
                let r=length(rel);
                let a1=atan2(rel.y,rel.x);
                let pattern=abs(r-0.079-0.008*sin(12.0*a1));
                let edge=min(abs(r-0.066),min(abs(r-0.092),pattern));
                rgb=mix(ivory*lit*grain,dark,1.0-smoothstep(0.001,0.003,edge));
            }
            if h.y==3.0 {rgb=fxBrass(n,d,gold);}
            if h.y==4.0 {
                rgb=dark*lit;
                if p.y>0.012 && fract(31.0*p.y)<0.087 {rgb=gold*lit;}
            }
            depth=t;
            break;
        }
        t+=h.x*0.91;
    }
    for(var j=0;j<8;j++){
        let k=f32(j);
        let age=fract(0.81*time-0.125*k);
        let gain=exp(-7.82*age);
        let x=(k-3.5)*0.0117;
        var previous=vec3f(x,-0.217,0.079);
        var near=10.0;
        for(var i=1;i<=12;i++){
            let u=f32(i)/12.0;
            let p=vec3f(x*(1.0-0.33*u)+0.005*sin(109.0*age)*sin(3.14159*u)*gain,-0.217+0.522*u,0.079-0.011*u);
            let h=fxTrail(o,d,previous,p);
            if h.z<depth {near=min(near,h.x);}
            previous=p;
        }
        rgb+=(ivory*0.34+teal*1.38*gain)*fxGlow(near,0.0014+0.0019*gain);
        let point=vec3f(x,-0.079,0.079);
        if dot(point-o,d)<depth {rgb+=teal*gain*fxStar(point-o,d,0.0063);}
    }
    for(var i=0;i<55;i++){
        let k=f32(i);
        let u=fract(0.54*time+k*0.61803);
        let dir=fxPolar(3.113*k+4.92*u);
        let p=vec3f(dir.x*0.336*u,-0.079+dir.y*0.244*u,0.076+0.253*u);
        if dot(p-o,d)<depth {
            rgb+=mix(teal,gold,u)*sin(3.14159*u)*fxStar(p-o,d,0.0036);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(serenade(ro,normalize(rd+0.23*(du+dv)),time)
             + serenade(ro,normalize(rd-0.23*(du+dv)),time));
}
