// Three glass bells on separate pivots. A clapper can swing faster than
// its shell. Curved silk tags catch the gust and lag behind the clappers.
fn enamel(p: vec3f, angle: f32, breeze: f32) -> vec2f {
    let r=length(p.xz);
    let ring=length(vec2f(r-0.096,p.y+0.017))-0.0042;
    let band=length(vec2f(r-0.096,p.y+0.008))-0.0017;
    let button=length(vec3f(p.x,1.8*(p.y-0.095),p.z))-0.023;
    let hanger=length(vec2f(length(p.xy-vec2f(0,0.12))-0.019,p.z))-0.004;
    let cap=min(min(button,hanger),min(ring,band));
    var s=vec2f(cap,1);
    let v=fxRotate(angle)*p.xy;
    let q=vec3f(v,p.z);
    let cord=min(fxRod(p,vec3f(0,0.094,0),vec3f(fxRotate(-angle)*vec2f(0,-0.060),0)),fxRod(q,vec3f(0,-0.060,0),vec3f(0,-0.109,0)))-0.0025;
    let pebble=length(q+vec3f(0,0.060,0))-0.024;
    if min(pebble,cord)<s.x {s=vec2f(min(pebble,cord),2);}
    let len=clamp((-q.y-0.096)/0.224,0.0,1.0);
    let bend=breeze*len*len;
    let paper=fxBox(q-vec3f(0.073*bend,-0.209,0.021*sin(5.5*len)*breeze),vec3f(0.041,0.11,0.0015))*0.67;
    if paper<s.x {s=vec2f(paper,3);}
    return s;
}

fn blossom(q: vec2f) -> f32 {
    let a=fxFold(q,5.0).xy;
    let petal=length((a-vec2f(0.012,0))*vec2f(0.72,1.2));
    return 1.0-smoothstep(0.006,0.008,petal);
}

fn chime(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let hues=array<vec3f,3>(vec3f(0.04,0.65,0.78),vec3f(0.93,0.23,0.35),vec3f(0.54,0.33,0.97));
    let brass=vec3f(0.98,0.62,0.22);
    var tint=fxFloor(ro,rd,vec3f(0.048,0.066,0.16),0.42);
    var depth=10.0;
    let wind=sin(time*1.46)+0.21*sin(time*3.45+0.72);
    var reflections=array<vec4f,3>();
    var pendants=vec3f(0);
    for(var i=0; i<3; i++) {
        let f=f32(i);
        let k=f-1.0;
        let sway=sin(time*(2.1+0.21*f)+2.3*f);
        let pitch=0.24*wind+0.096*sway;
        let angle=0.54*sin(time*(3.2+0.42*f)-1.52*f);
        let breeze=0.76*sin(time*2.6+f*1.4)-0.22*sway;
        let accent=hues[i];
        let anchor=vec3f(k*0.231,0.635-0.088*abs(k)-0.038*k,0.121-0.17*k*k+0.10*k);
        let origin=ro-anchor;
        let rot=fxRotate(pitch);
        let lean=fxRotate(0.65*sway);
        let va=rot*origin.xy;
        let vb=rot*rd.xy;
        let az=lean*vec2f(va.x,origin.z);
        let bz=lean*vec2f(vb.x,rd.z);
        let o=vec3f(az.x,va.y+0.135,az.y);
        let d=vec3f(bz.x,vb.y,bz.y);
        let bounds=boxRange(o,d,vec3f(-0.291,-0.344,-0.106),vec3f(0.291,0.147,0.106));
        var t=bounds.x;
        for(var j=0;j<75 && t<min(bounds.y,depth);j++){
            let p=o+d*t;
            let dist=enamel(p,angle,breeze);
            if dist.x<0.00032 {
                depth=t;
                let e=vec2f(0.0004,-0.0004);
                let n=normalize(e.xyy*enamel(p+e.xyy,angle,breeze).x+e.yyx*enamel(p+e.yyx,angle,breeze).x
                      +e.yxy*enamel(p+e.yxy,angle,breeze).x+e.xxx*enamel(p+e.xxx,angle,breeze).x);
                tint=fxBrass(n,d,brass);
                if dist.y>1.5 {tint=fxBrass(n,d,accent)+accent*0.39;}
                if dist.y>2.5 {
                    let q=fxRotate(angle)*p.xy;
                    let len=clamp((-q.y-0.096)/0.224,0.0,1.0);
                    let u=q.x-0.073*breeze*len*len;
                    let h=q.y+0.209;
                    let trim=abs(max(abs(u)-0.032,abs(h)-0.102));
                    let centre=vec2f(u,h);
                    let glyph=blossom(centre)+blossom(fxRotate(1.0)*(centre+vec2f(0,0.058)))
                        +blossom(fxRotate(-0.76)*(centre-vec2f(0,0.058)));
                    tint=mix(vec3f(0.91,0.81,0.64),accent,0.36)*(0.63+0.34*abs(n.z));
                    tint=mix(tint,accent*0.51,glyph);
                    tint+=brass*fxGlow(trim,0.0012);
                }
                break;
            }
            t+=0.91*dist.x;
        }
        let glass=fxBall(o,d,0.096);
        var gloss=vec3f(0);
        var front=10.0;
        let peal=pow(abs(sin(time*(3.2+0.42*f)-1.52*f)),14.0);
        if glass.x<glass.y {
            for(var k2=0;k2<2;k2++){
                let z=select(glass.y,glass.x,k2==0);
                let p=o+d*z;
                if p.y< -0.018 || z>depth {continue;}
                let n=normalize(p);
                let r=reflect(d,n);
                let edge=pow(1.0-abs(dot(d,n)),2.4);
                let window=exp(-110.0*(r.x+0.4)*(r.x+0.4))*max(0.0,r.y);
                let band=fxFold(p.xz,10.0);
                let decal=blossom(vec2f(band.y,p.y-0.028));
                gloss+=accent*(0.098+0.58*edge+0.25*peal)+vec3f(0.81,0.91,1)*window;
                gloss+=brass*(0.32+0.35*peal)*decal;
                front=min(front,z);
            }
        }
        reflections[i]=vec4f(gloss,front);
        let hit=fxPlane(o,d,vec3f(0,1,0),-0.023);
        if hit>0.0 && hit<depth {
            let radius=length((o+d*hit).xz);
            pendants+=accent*peal*fxGlow(radius-0.102,0.006);
        }
    }
    for(var i=0;i<3;i++){
        let c=reflections[i];
        if c.w<depth {tint+=c.xyz;}
    }
    // Air currents linger behind the bells in three long sweeps.
    for(var j=0;j<3;j++){
        let f=f32(j);
        var previous=vec3f(0);
        var intensity=0.0;
        for(var k=0;k<=36;k++){
            let u=f32(k)/36.0;
            let phase=8.2*u+2.71*f-time*2.16;
            let point=vec3f((u-0.5)*0.831,0.348+0.076*cos(phase)+0.054*f,0.16*sin(phase)-0.065);
            if k>0 {
                let arc=fxTrail(ro,rd,previous,point);
                let v=(f32(k)-1.0+arc.y)/36.0;
                let trail=0.1+0.62*pow(0.5+0.5*sin(fxTau*v+2.74*f-time*2.5),5.0);
                if arc.z<depth {
                    intensity=max(intensity,fxGlow(arc.x,0.00125)*trail*sin(3.14159*v));
                }
            }
            previous=point;
        }
        tint+=hues[j]*intensity;
        for(var k=0;k<10;k++){
            let u=fract(time*0.23+f32(k)*0.618+0.19*f);
            let phase=8.2*u+2.71*f-time*2.16;
            let q=vec3f((u-0.5)*0.831,0.348+0.076*cos(phase)+0.054*f+0.018*sin(f32(k)),0.16*sin(phase)-0.065);
            if dot(q-ro,rd)<depth {tint+=hues[j]*fxStar(q-ro,rd,0.0026)*sin(3.14159*u);}
        }
    }
    return tint+pendants;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(chime(ro,normalize(rd+0.23*(du+dv)),time)
             + chime(ro,normalize(rd-0.23*(du+dv)),time));
}
