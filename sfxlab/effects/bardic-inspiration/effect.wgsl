// A minstrel's cap receives a laurel crown when the song resolves.
fn capMap(p: vec3f, t: f32) -> vec2f {
    let u=p.y;
    let center=vec2f(-4.1*max(u,0.0)*max(u,0.0),0);
    let r=length((p.xz-center)*vec2f(0.86,1.0));
    let bag=0.58*max(max(-u-0.011,u-0.201),r+0.268*u+3.65*u*u-0.191);
    let a=atan2(p.z,p.x);
    let base=length(p.xz*vec2f(0.86,1));
    let lip=0.034*cos(2.0*a+0.34)+0.046*sin(a);
    let outer=0.247+0.021*cos(3.0*a+0.51);
    let y=p.y-lip*smoothstep(0.08,0.24,base);
    let brim=0.61*max(abs(y)-0.014,base-outer);
    var h=vec2f(min(bag,brim),1);
    let trim=0.64*length(vec2f(y,base-outer))-0.0068;
    let band=0.73*max(abs(u-0.048)-0.025,r+0.268*u+3.65*u*u-0.196);
    let edge=0.61*length(vec2f(abs(u-0.048)-0.024,r+0.268*u+3.65*u*u-0.196))-0.0031;
    if band<h.x {h=vec2f(band,2);}
    if min(trim,edge)<h.x {h=vec2f(min(trim,edge),3);}
    let badge=vec3f(p.x-0.012,p.y-0.064,p.z-0.177);
    let brooch=length(vec2f(length(badge.xy)-0.049,badge.z))-0.008;
    let stone=max(abs(badge.z)-0.006,length(badge.xy)-0.046);
    if stone<h.x {h=vec2f(stone,4);}
    if brooch<h.x {h=vec2f(brooch,3);}
    let feather=p-vec3f(-0.106,0.049,0.159);
    let w=fxRotate(-0.713-0.103*sin(3.4*t))*feather.xy;
    let u1=w.y;
    let x=w.x+0.65*u1*u1;
    let v=feather.z+0.38*u1;
    let shaft=0.76*max(max(-u1,u1-0.329),length(vec2f(x,v))-0.004);
    if shaft<h.x {h=vec2f(shaft,3);}
    let width=0.052*pow(max(0.0,sin(3.14159*clamp((u1-0.048)/0.292,0.0,1.0))),0.77);
    let plume=0.61*max(max(abs(x)-width,abs(v-abs(x)*0.43)-0.003),max(u1-0.341,0.048-u1));
    if plume<h.x {h=vec2f(plume,5);}
    return h;
}

fn inspire(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let angle=fxRotate(0.54*sin(1.58*time+0.38));
    let lean=fxRotate(-0.19+0.14*cos(time*1.95));
    let q=ro-vec3f(0,0.277+0.034*sin(2.63*time),0);
    let a=vec3f(angle*q.xz,q.y).xzy;
    let b=vec3f(angle*rd.xz,rd.y).xzy;
    let o=vec3f(a.x,lean*a.yz);
    let d=vec3f(b.x,lean*b.yz);
    let gold=vec3f(1,0.659,0.139);
    let green=vec3f(0.046,0.387,0.197);
    var rgb=fxFloor(ro,rd,green*0.27,0.379);
    let box=boxRange(o,d,vec3f(-0.426,-0.11,-0.281),vec3f(0.33,0.352,0.285));
    var z=box.x;
    var depth=10.0;
    for(var j=0;j<119 && z<box.y;j++){
        let p=o+d*z;
        let h=capMap(p,time);
        if h.x<0.00035 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xxx*capMap(p+e.xxx,time).x+e.xyy*capMap(p+e.xyy,time).x+
                e.yxy*capMap(p+e.yxy,time).x+e.yyx*capMap(p+e.yyx,time).x);
            let lit=0.61+0.39*dot(n,normalize(vec3f(-0.62,0.81,0.53)));
            let fabric=0.85+0.26*noise3(p*328.0);
            rgb=green*lit*fabric+vec3f(0.12,0.21,0.04)*pow(1.0-abs(dot(d,n)),2.8);
            if h.y==2.0 {
                let stitches=sin(47.0*atan2(p.z,p.x));
                rgb=vec3f(0.373,0.056,0.027)*lit*fabric;
                if abs(abs(p.y-0.048)-0.015)<0.0019 && stitches> -0.21 {rgb=gold*0.79;}
            }
            if h.y==3.0 {rgb=fxBrass(n,d,gold);}
            if h.y==4.0 {
                let uv=p.xy-vec2f(0.012,0.064);
                let note=length((uv+vec2f(0.009,0.013))*vec2f(0.79,1))-0.011;
                let stem=max(abs(uv.x-0.003)-0.003,abs(uv.y-0.008)-0.021);
                let flag=fxRod(vec3f(uv,0),vec3f(0.003,0.027,0),vec3f(0.019,0.014,0))-0.004;
                rgb=mix(vec3f(0.09,0.036,0.071),gold,1.0-smoothstep(-0.001,0.001,min(flag,min(stem,note))));
            }
            if h.y==5.0 {
                let w=fxRotate(-0.713-0.103*sin(3.4*time))*(p.xy+vec2f(0.106,-0.049));
                let x=w.x+0.65*w.y*w.y;
                let grain=0.76+0.24*sin(518.0*(w.y-1.07*abs(x)));
                rgb=mix(vec3f(1,0.052,0.073),gold,smoothstep(0.148,0.316,w.y))*grain*lit;
            }
            depth=z;
            break;
        }
        z+=h.x*0.91;
    }
    for(var i=0;i<57;i++){
        let k=f32(i);
        let u=fract(0.417*time+0.61803*k);
        let a1=1.88*k+4.93*u;
        let dir=fxPolar(a1);
        let r=0.185+0.158*sin(3.14159*u);
        let p=vec3f(dir.x*r,0.016+u*0.565,dir.y*r);
        let tint=mix(gold,vec3f(0.35,0.99,0.193),0.46+0.45*cos(4.6*k));
        if dot(p-ro,rd)<depth {
            let stem=vec3f(-dir.y,0.81,dir.x)*0.017;
            let leaf=fxTrail(ro,rd,p-stem,p+stem);
            let swell=sin(3.14159*u);
            rgb+=tint*swell*(0.87*fxGlow(leaf.x,0.0048)+0.61*fxStar(p-ro,rd,0.0034));
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(inspire(ro,normalize(rd+0.23*(du+dv)),time)
             + inspire(ro,normalize(rd-0.23*(du+dv)),time));
}
