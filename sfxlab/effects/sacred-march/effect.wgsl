// A royal herald's horn carries a swallowtail pennant.
fn horn(p: vec3f, clock: f32) -> vec2f {
    let x=p.x;
    let r=length(p.yz);
    let rise=max(x+0.04,0.0);
    let bell=0.024+0.014*rise+7.25*rise*rise*rise;
    let body=max(max(-x-0.326,x-0.195),0.62*abs(r-bell)-0.003);
    let ferrule=max(abs(x+0.30)-0.017,r-0.032);
    let lip=length(vec2f(x-0.195,r-0.121))-0.009;
    let rim=length(vec2f(x+0.329,r-0.031))-0.005;
    let anchor=abs(x+0.071)-0.119;
    let strap=length(vec2f(anchor,r-0.026))-0.009;
    let reed=fxRod(p,vec3f(-0.191,-0.043,0),vec3f(0.050,-0.043,0))-0.007;
    let stud=length(vec3f(anchor,p.y+0.044,p.z))-0.013;
    var h=vec2f(min(min(body,ferrule),min(min(lip,rim),min(strap,min(stud,reed)))),1);
    let wire=length(vec2f(x-0.158,r-0.083))-0.0043;
    let coil=0.85*max(abs(x+0.071)-0.106,r-0.029);
    if min(coil,wire)<h.x {h=vec2f(min(coil,wire),2);}
    let offset=length(vec2f(x+0.231,r-0.026))-0.007;
    if offset<h.x {h=vec2f(offset,3);}
    let v=-p.y-0.043;
    let u=x+0.071+0.32*v;
    let fray=abs(u)*0.64;
    let crease=0.39*sin(38.0*u+24.0*v-clock*7.0)+0.37*cos(17.0*v+31.0*u-clock*4.6);
    let z=p.z-v*0.38*crease;
    let cloth=0.44*max(max(abs(u)-0.109,abs(z)-0.003),max(v-0.153-fray,-v));
    if cloth<h.x {h=vec2f(cloth,4);}
    return h;
}

fn fanfare(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=fract(time*1.28+0.41);
    let pulse=exp(-5.0*phase);
    let spin=fxRotate(-0.46+0.29*sin(1.4*time));
    let tilt=fxRotate(-0.29-0.07*pulse-0.075*sin(2.6*time));
    let o=ro-vec3f(0,0.36+0.028*cos(3.7*time),0);
    let a=vec3f(spin*o.xz,o.y).xzy;
    let b=vec3f(spin*rd.xz,rd.y).xzy;
    let c=vec3f(tilt*a.xy,a.z);
    let d=vec3f(tilt*b.xy,b.z);
    let gold=vec3f(1.0,0.599,0.116);
    let pearl=vec3f(1.0,0.91,0.64);
    let red=vec3f(0.78,0.021,0.044);
    var color=fxFloor(ro,rd,red*(0.14+0.15*pulse),0.36);
    let span=boxRange(c,d,vec3f(-0.34,-0.273,-0.142),vec3f(0.21,0.135,0.142));
    var z=span.x;
    var depth=10.0;
    for(var j=0;j<137 && z<span.y;j++){
        let p=c+d*z;
        let h=horn(p,time);
        if h.x<0.0004 {
            let e=vec2f(0.00044,-0.00044);
            let n=normalize(e.xxx*horn(p+e.xxx,time).x+e.yxy*horn(p+e.yxy,time).x+
                e.xyy*horn(p+e.xyy,time).x+e.yyx*horn(p+e.yyx,time).x);
            color=fxBrass(n,d,gold);
            if h.y==1.0 {
                let flare=smoothstep(0.04,0.18,p.x);
                let engrave=abs(cos(12.0*atan2(p.z,p.y)+21.0*p.x));
                let edge=abs(p.x-0.135);
                color*=1.0-0.59*flare*(1.0-smoothstep(0.0,0.16,engrave+edge*2.2));
                if dot(n.yz,p.yz)<0.0 && p.x>0.0 {
                    color+=mix(vec3f(1,0.18,0.01),pearl,flare)*(0.28+pulse);
                }
            }
            if h.y==2.0 {
                let thread=pow(abs(cos(p.x*347.0)),3.0);
                color=fxBrass(n,d,vec3f(0.44,0.043,0.021))*(0.75+thread*0.38);
            }
            if h.y==3.0 {color=fxBrass(n,d,vec3f(0.47,0.91,0.91));}
            if h.y==4.0 {
                let v=-p.y-0.043;
                let u=p.x+0.071+0.32*v;
                let hem=min(min(v,abs(abs(u)-0.109)),abs(v-0.153-0.64*abs(u)));
                let q=vec2f(u,v-0.084);
                let r=length(q);
                let sun=fxFold(q,8.0);
                let rays=abs(sun.y)+0.27*abs(sun.x-0.038);
                let emblem=min(min(r-0.024,abs(r-0.033)-0.0025),rays-0.0061);
                let paint=1.0-smoothstep(-0.001,0.001,min(emblem,abs(hem-0.012)-0.004));
                let shine=0.725+0.33*dot(n,normalize(vec3f(0.5,0.3,0.7)));
                color=mix(red*shine*(0.8+0.29*noise3(p*188.0)),gold*(0.58+shine),paint);
            }
            depth=z;
            break;
        }
        z+=h.x*0.96;
    }
    let source=vec3f(0.184,0,0);
    if dot(source-c,d)<depth+0.035 {
        color+=gold*(0.35+0.79*pulse)*fxGlow(fxRay(source-c,d),0.086);
    }
    for(var j=0;j<4;j++){
        let q=fract(phase+0.25*f32(j));
        let t=fxPlane(c,d,vec3f(1,0,0),0.195+0.213*q);
        if t>0.0 && t<depth {
            let p=(c+t*d).yz;
            let r=length(p);
            let u=atan2(p.x,p.y);
            let wave=0.115+0.127*q+q*0.009*cos(6.0*u+5.7*time);
            let tint=mix(pearl,vec3f(1,0.31,0.059),q);
            let strength=(1.0-q)*(0.42+0.58*abs(cos(4.0*u-4.8*time)));
            color+=tint*strength*(fxGlow(r-wave,0.0057)+0.36*fxGlow(r-wave+0.017,0.0027));
        }
    }
    for(var j=0;j<46;j++){
        let k=f32(j);
        let f=fract(0.64*time+0.205+hash21(vec2f(k,5.0)));
        let r=(0.084+0.164*f)*(0.44+0.68*hash21(vec2f(k,7.0)));
        let p=vec3f(0.188+0.213*f,fxPolar(k*2.47+2.0*f)*r);
        if dot(p-c,d)<depth {color+=gold*(1.0-f)*fxStar(p-c,d,0.0033);}
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(fanfare(ro,normalize(rd+0.23*(du+dv)),time)
             + fanfare(ro,normalize(rd-0.23*(du+dv)),time));
}
