const gilding = vec3f(1.0,0.61,0.21);
const enamel = vec3f(0.055,0.15,0.37);
const ivory = vec3f(0.95,0.86,0.71);

fn reliquary(p:vec3f, reveal:f32)->vec2f {
    let r=length(p.xz);
    let sector=fxFold(p.xz,8.0);
    let x=sector.x;
    let z=sector.y;
    let y=p.y;
    let foot=max(x-0.183,abs(y-0.021)-0.015)-0.004;
    let girth=max(x-0.152+0.67*(y-0.06),abs(y-0.071)-0.033);
    let lip=min(length(vec2f(r-0.141,y-0.112))-0.011,length(vec2f(r-0.088,y-0.144))-0.006);
    let plate=max(0.74*(r-0.134-0.82*(y-0.116)),abs(y-0.131)-0.027);
    let cup=max(plate,0.87*(y-0.134-0.84*r*r));
    let mouth=length(vec2f(r-0.163,y-0.158))-0.006;
    var s=vec2f(min(min(foot,lip),mouth),1.0);
    if min(girth,cup)<s.x {s=vec2f(min(girth,cup),2.0);}
    let diamond=dot(abs(vec3f(x-0.153, y-0.062,z)),vec3f(0.83,0.69,0.42))-0.017;
    if diamond<s.x {s=vec2f(diamond,3);}
    let hinge=length(vec3f(x-0.147,y-0.151,z))-0.019;
    if hinge<s.x {s=vec2f(hinge,1);}
    let q=fxRotate(-0.31+1.43*reveal)*vec2f(x-0.146,y-0.152);
    let b=q.y;
    let bow=q.x-0.047*sin(11.8*b);
    let width=0.067-0.73*abs(b-0.112)*abs(b-0.112)*3.25;
    let edge=max(max(-b,b-0.272),abs(z)-width);
    let vane=max(abs(bow)-0.007,edge)*0.59;
    let inlay=abs(abs(z)+0.22*abs(b-0.109)-0.029);
    let engraved=min(min(abs(b-0.046),abs(b-0.18)),inlay);
    let line=min(abs(edge),engraved);
    if vane<s.x {
        let id=select(3.0,1.0,line<0.004);
        s=vec2f(vane,id);
    }
    let tip=length(vec3f(bow,(b-0.257)*0.67,z))-0.013;
    if tip<s.x {s=vec2f(tip,4.0);}
    return s;
}

fn pearlRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let reveal=0.5-0.5*cos(1.7*t);
    let turn=fxRotate(-0.48*t);
    let a=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(v.x,rd.y,v.y);
    let center=vec3f(0,0.277+0.207*reveal,0);
    let pearl=fxBall(o-center,d,0.086+0.016*reveal);
    let box=boxRange(o,d,vec3f(-0.406,0,-0.406),vec3f(0.406,0.48,0.406));
    var limit=8.0;
    var color=fxFloor(ro,rd,vec3f(0.11,0.063,0.21),0.26+reveal*0.103);
    let base=fxPlane(o,d,vec3f(0,1,0),0.0);
    if base>0.0 {
        let f=fxFold((o+d*base).xz,8.0);
        color*=0.33+0.67*smoothstep(0.161,0.224,f.x);
        color+=gilding*fxGlow(f.x-0.201,0.0018)*0.52*reveal;
    }
    if pearl.y>pearl.x {
        limit=pearl.x;
        let n=normalize(o+d*limit-center);
        let refl=reflect(d,n);
        let l=normalize(vec3f(-0.7,0.8,0.5));
        let iridescence=fbm3(refl*2.7+vec3f(n.y,t*0.28,3.2));
        let nacre=vec3f(0.92,0.77,0.59)+0.107*cos(vec3f(0.2,2.9,4.1)+11.0*iridescence+4.4*n.y);
        let fresnel=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.4);
        let highlight=pow(max(0.0,dot(l,refl)),27.0);
        let lambert=max(dot(n,l),0.0);
        color=nacre*(0.55+0.46*lambert)+vec3f(0.82,0.68,0.44)*fresnel + highlight;
        // Two intersecting blue cloisonné ribbons around the reliquary orb.
        let panel=fxFold(n.xz,6.0);
        let meridian=abs(panel.y)-0.083*(1.0-abs(n.y));
        let ribbon=abs(abs(n.y)-0.24*cos(panel.y*6.0))-0.058;
        let seam=min(meridian,ribbon);
        if seam<0.027 {
            let inset=select(gilding,enamel,seam<0.0);
            color=fxBrass(n,d,inset)+vec3f(0.18,0.12,0.04);
        }
        let star=abs(panel.y)+abs(n.y);
        if star<0.30 {
            color=fxBrass(n,d,gilding);
            if star<0.18 {color=vec3f(0.49,0.29,1.0)*(1.0-0.44*star)+highlight;}
        }
    }
    var k=box.x;
    for(var i=0;i<106 && k<min(box.y,limit);i++){
        let p=o+d*k;
        let h=reliquary(p,reveal);
        if h.x<0.00043 {
            limit=k;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*reliquary(p+e.xyy,reveal).x+e.yyx*reliquary(p+e.yyx,reveal).x
                 +e.yxy*reliquary(p+e.yxy,reveal).x+e.xxx*reliquary(p+e.xxx,reveal).x);
            let bounce=max(0.0,dot(normalize(center-p),n));
            let light=max(0.0,dot(normalize(vec3f(0.63,1.0,0.41)),n));
            color=fxBrass(n,d,gilding);
            if h.y>1.5 {color=ivory*(0.31+0.43*light+0.10*bounce)*(0.86+0.22*fbm3(p*74.0));}
            if h.y>2.5 {color=fxBrass(n,d,enamel)+vec3f(0.06,0.11,0.21)*bounce;}
            if h.y>3.5 {color=vec3f(0.59,0.32,1.0)*(0.54+0.74*light)+vec3f(0.73,0.46,1.0)*pow(1.0-clamp(-dot(n,d),0,1),2.0);}
            color+=vec3f(0.27,0.12,0.54)*bounce*reveal*0.36;
            break;
        }
        k+=h.x*0.89;
    }
    let core=fxRay(center-o,d);
    color+=vec3f(0.27,0.14,0.45)*exp(-abs(core-0.10)*23.0)*(0.3+reveal*0.7);
    for(var i=0;i<64;i++){
        let f=f32(i);
        let h=fract(0.52*t+f*0.618034);
        let a=f*3.14159+6.6*h-1.34*t;
        let radius=0.142+0.091*sin(3.14159*h)*reveal;
        let u=fxPolar(a)*radius;
        let delta=vec3f(u.x,0.17+h*(0.23+0.27*reveal),u.y)-o;
        if dot(delta,d)<limit {
            let width=0.0017+0.0022*hash21(vec2f(f,0.57));
            color+=mix(vec3f(0.52,0.42,1.0),vec3f(1.0,0.84,0.40),h)*fxStar(delta,d,width)
                    *sin(h*3.14159)*(0.43+0.57*reveal);
        }
    }
    for(var i=0;i<8;i++){
        let theta=f32(i)*fxTau/8.0;
        let u=fxPolar(theta);
        let p=vec3f(u.x*0.088,0.15,u.y*0.088);
        let beam=fxTrail(o,d,p,center);
        if beam.z<limit {
            let tint=mix(vec3f(1,0.63,0.19),vec3f(0.51,0.38,1.0),beam.y);
            color+=tint*0.29*reveal*fxGlow(beam.x,0.0024);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let offset=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(pearlRay(ro,normalize(rd+offset),time)+pearlRay(ro,normalize(rd-offset),time));
}
