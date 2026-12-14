fn moonCurve(p: vec3f) -> vec2f {
    let r=length(p.xy);
    let hollow=length(p.xy-vec2f(0.115,0.051));
    let profile=max(r-0.211,0.188-hollow);
    let body=length(max(vec2f(profile+0.013,abs(p.z)-0.024),vec2f(0)))
        + min(0.0,max(profile+0.013,abs(p.z)-0.024))-0.013;
    let edging=length(vec2f(profile+0.015, abs(p.z)-0.035))-0.005;
    return select(vec2f(body,1),vec2f(edging,2),edging<body);
}

fn moonLight(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let origin=ro-vec3f(-0.025,0.444+0.017*sin(1.5*time),0);
    let turn=fxRotate(0.48*sin(0.85*time));
    let tilt=fxRotate(0.138*sin(time*1.34));
    let u=turn*origin.xz;
    let v=turn*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,origin.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let gold=vec3f(1.0,0.74,0.29);
    let teal=vec3f(0.19,0.80,1.0);
    var color=fxFloor(ro,rd,vec3f(0.12,0.13,0.29),0.35);
    var depth=7.0;
    let span=fxBall(o,d,0.234);
    var t=span.x;
    for(var i=0;i<65 && t<span.y;i++) {
        let p=o+d*t;
        let s=moonCurve(p);
        if s.x<0.00029 {
            depth=t;
            let e=vec2f(0.0004,-0.0004);
            let n=normalize(e.xyy*moonCurve(p+e.xyy).x+e.yyx*moonCurve(p+e.yyx).x+
                            e.yxy*moonCurve(p+e.yxy).x+e.xxx*moonCurve(p+e.xxx).x);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let wash=smoothstep(-0.21,0.15,p.y+0.045*noise3(p*42.0));
            var moon=mix(vec3f(0.53,0.26,0.86),vec3f(0.16,0.82,0.96),wash);
            moon+=0.46*teal*edge+vec3f(0.07,0.15,0.12)*fbm3(p*29.0);
            let a=atan2(p.y,p.x);
            let trim=abs(abs(length(p.xy)-0.166)-0.009*sin(a*28.0));
            moon+=gold*fxGlow(trim,0.0013)*0.61;
            let facets=fxFold(p.xy,13.0);
            let etch=abs(abs(facets.x-0.122)+abs(facets.y)*1.53-0.015);
            moon+=gold*0.74*fxGlow(etch,0.0023);
            color=select(moon,fxBrass(n,d,gold)+gold*0.37,s.y>1.5);
            break;
        }
        t+=s.x*0.9;
    }
    color+=vec3f(0.087,0.15,0.28)*exp(-95.0*pow(abs(fxRay(-o,d)-0.187),2.0));
    // The central mobile is longer; each chain has its own pendulum period.
    for(var j=0;j<4;j++) {
        let f=f32(j);
        let angle=4.28+0.402*(f-1.0);
        let top=select(vec3f(fxPolar(angle)*0.207,0.0),vec3f(0.117,0.142,0.0),j==3);
        if j==3 {
            // A slender arched wire suspends the inner star from the tip.
            var prev=vec3f(-0.004,0.202,0.0);
            for(var k=1; k<=14;k++) {
                let spanT=f32(k)/14.0;
                let cur=mix(vec3f(-0.004,0.202,0.0),top,spanT)+vec3f(0,0.129*spanT*(1.0-spanT),0);
                let wire=fxTrail(o,d,prev,cur);
                if wire.z<depth {
                    color+=gold*0.41*fxGlow(wire.x,0.00135);
                }
                prev=cur;
            }
        }
        let len=select(0.111+0.058*sin(1.5*f),0.101,j==3);
        let sway=0.27*sin((2.0-2.0*len)*time+1.5*f);
        let end=top+len*vec3f(sin(sway),-cos(sway),0.16*cos(1.9*time+f));
        let link=fxTrail(o,d,top,end);
        if link.z<depth {
            color+=gold*(0.49*fxGlow(link.x,0.0012));
            let bead=abs(fract(link.y*8.0+0.5)-0.5)*0.018;
            color+=teal*fxGlow(length(vec2f(link.x,bead)),0.0023);
        }
        let rot=fxRotate(0.68*sin(time*1.6+f));
        let starO=o-end;
        let a=rot*starO.xz;
        let b=rot*d.xz;
        let so=vec3f(a.x,starO.y,a.y);
        let sd=vec3f(b.x,d.y,b.y);
        let size=select(0.034,0.067,j==3);
        let starSpan=fxBall(so,sd,size*1.24);
        var step=starSpan.x;
        for(var i=0; i<33 && step<min(depth,starSpan.y);i++){
            let p=so+step*sd;
            let q=fxFold(fxRotate(-1.5708-sway)*p.xy,5.0);
            let width=0.44*(q.x-size)+0.898*abs(q.y);
            let surface=0.43*(width+1.75*abs(p.z));
            if surface<0.00045 {
                color=gold*(0.71+0.39*sign(q.y)) + vec3f(0.65,0.34,0.20)*(abs(p.z)/size);
                depth=step;
                break;
            }
            step+=surface;
        }
        color+=gold*fxGlow(fxRay(starO,d),0.015)*0.38;
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let jitter=0.24*(dpdx(rd)+dpdy(rd));
    var color=0.5*(moonLight(ro,normalize(rd+jitter),time)+moonLight(ro,normalize(rd-jitter),time));
    let p=ro-vec3f(0,0.074,0);
    let bounds=boxRange(p,rd,vec3f(-0.41,-0.084,-0.33),vec3f(0.41,0.19,0.33));
    if bounds.y>bounds.x {
        let ds=(bounds.y-bounds.x)/42.0;
        var trans=1.0;
        var cloud=vec3f(0);
        for(var j=0;j<42;j++) {
            let q=p+rd*(bounds.x+ds*(f32(j)+0.5));
            let noise=fbm3(q*12.0-vec3f(0.47*time,0,0.28*time));
            let fullness=1.0-length(q*vec3f(2.95,11.9,4.15))+1.6*(noise-0.5);
            let density=smoothstep(0.0,0.51,fullness)*smoothstep(-0.076,-0.04,q.y);
            let alpha=1.0-exp(-ds*density*3.9);
            let tint=mix(vec3f(0.23,0.14,0.51),vec3f(0.87,0.75,1),smoothstep(-0.03,0.10,q.y+0.14*(noise-0.4)));
            cloud+=trans*alpha*tint;
            trans*=1.0-alpha;
        }
        color=cloud+trans*color;
    }
    for(var j=0;j<36;j++){
        let f=f32(j);
        let age=fract(time*0.17+f*0.61803);
        let q=fxPolar(f*2.462+time*0.18)*(0.204+0.125*hash21(vec2f(f,0.77)));
        let s=vec3f(q.x,0.04+age*0.61,q.y)-ro;
        let w=0.00135+0.0027*hash21(vec2f(f,4.34));
        color+=vec3f(0.76,0.85,1.0)*fxStar(s,rd,w)*sin(3.14159*age);
    }
    return color;
}
