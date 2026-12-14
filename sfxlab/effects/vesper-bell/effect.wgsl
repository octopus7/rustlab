// Rigid bell and free clapper pivot at different rates. The compressive
// ring starts at the lip when the clapper passes its outermost swing.
const bronze=vec3f(0.84,0.45,0.13);
const light=vec3f(0.22,0.83,0.96);
const pivot=vec3f(0,0.617,0);

fn profile(h:f32)->f32 {
    let flare=smoothstep(0.198,0.333,h);
    return 0.138+0.037*h+0.066*pow(flare,2.45);
}

fn bell(p:vec3f, a:f32)->vec2f {
    let r=length(p.xz);
    let h=-p.y;
    let rail=profile(h);
    let shoulder=length(vec2f(r,(h-0.107)*1.4))-0.138;
    let crown=max(0.71*(abs(shoulder)-0.011),h-0.109);
    let shell=max(max(0.107-h,h-0.33),0.60*(abs(r-rail)-0.011));
    let lip=length(vec2f(r-0.216,h-0.329))-0.017;
    let upper=length(vec2f(r-0.144,abs(h-0.16)-0.032))-0.014;
    let groove=length(vec2f(r-0.172,h-0.264))-0.013;
    let handle=length(vec2f(length(p.xy-vec2f(0,0.032))-0.045,p.z))-0.011;
    var s=vec2f(min(min(crown,shell),min(min(lip,upper),min(groove,handle))),1.0);
    let clapper=vec3f(fxRotate(a)*p.xy,p.z);
    let rod=max(length(clapper.xz)-0.009,abs(clapper.y+0.201)-0.204);
    let ball=length(clapper+vec3f(0,0.405,0))-0.043;
    if min(rod,ball)<s.x {s=vec2f(min(rod,ball),2);}
    return s;
}

fn patina(p:vec3f,n:vec3f,d:vec3f,a:f32)->vec3f {
    let mottling=fbm3(p*77.0);
    let tint=mix(bronze,vec3f(0.09,0.48,0.37),smoothstep(0.56,0.89,mottling));
    let face=fxFold(p.xz,12.0);
    let h=-p.y;
    let wear=0.68+0.57*mottling;
    var c=fxBrass(n,d,tint)*wear;
    let gap=abs(h-0.160);
    if gap<0.022 {
        let knot=abs(gap+0.51*abs(face.y)-0.013);
        c=mix(vec3f(0.04,0.14,0.16),c,smoothstep(0.020,0.022,gap));
        c+=vec3f(1.0,0.74,0.26)*fxGlow(knot,0.0017);
    }
    if h>0.195 && h<0.265 {
        let seal=abs(length(vec2f(face.y,h-0.228))-0.021);
        let rune=abs(abs(face.y)*0.73+abs(h-0.228)-0.009);
        c+=light*fxGlow(min(seal,rune),0.00185)*(0.26+0.73*a);
    }
    c+=vec3f(0.92,0.41,0.13)*(0.19+0.6*a)*exp(-83.0*abs(h-0.329));
    return c;
}

fn vesper(ro:vec3f, rd:vec3f, t:f32)->vec3f {
    let beat=2.75*t;
    let tilt=fxRotate(0.32*sin(beat));
    let wind=0.438*cos(beat);
    let v=ro-pivot;
    let o=vec3f(tilt*v.xy,v.z);
    let d=vec3f(tilt*rd.xy,rd.z);
    let bounds=boxRange(o,d,vec3f(-0.25,-0.46,-0.25),vec3f(0.25,0.101,0.25));
    var ray=bounds.x;
    var depth=20.0;
    let phase=fract(beat/3.14159);
    let strike=exp(-5.4*phase)+smoothstep(0.965,1.0,phase)*0.99;
    var color=fxFloor(ro,rd,light*0.086,0.36);
    for(var j=0;j<117 && ray<bounds.y;j++){
        let p=o+ray*d;
        let h=bell(p,wind);
        if h.x<0.00041 {
            depth=ray;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*bell(p+e.xyy,wind).x+e.yyx*bell(p+e.yyx,wind).x
                          +e.yxy*bell(p+e.yxy,wind).x+e.xxx*bell(p+e.xxx,wind).x);
            color=patina(p,n,d,strike);
            if h.y>1.5 {
                color=fxBrass(n,d,vec3f(0.04,0.28,0.32))+light*(0.34+0.68*strike);
            }
            break;
        }
        ray+=h.x*0.79;
    }
    // Expanding pulses trace the inner surface of a widening cone.
    for(var j=0;j<5;j++){
        let f=f32(j);
        let age=fract(phase-f*0.108);
        let y=0.293-0.276*age;
        let radius=0.174+0.247*age;
        // The thin visible edge is still luminous to an eye looking along the plane.
        let sliver=abs(rd.y);
        if sliver<0.17 {
            let base=ro-vec3f(0,y,0);
            let near=fxBall(base,rd,radius);
            if near.x<near.y && near.x<depth {
                let dist=abs(base.y+near.x*rd.y);
                let fade=smoothstep(0.0,0.13,age)*(1.0-smoothstep(0.42,1.0,age));
                color+=light*fxGlow(dist,0.0034)*fade*(1.0-smoothstep(0.012,0.17,sliver))*0.44;
            }
        }
        let crossing=fxPlane(ro,rd,vec3f(0,1,0),y);
        if crossing>0 && crossing<depth {
            let p=(ro+rd*crossing).xz;
            let ring=abs(length(p)-radius);
            let ribs=fxFold(p,36.0);
            let sharp=fxGlow(ring,0.0032)*(0.72+0.23*cos(3.14159*ribs.z));
            let edge=fxGlow(ring,0.014)*0.28;
            let fade=smoothstep(0.0,0.112,age)*(1.0-smoothstep(0.37,0.96,age));
            color+=mix(light,vec3f(0.24,0.55,1.0),age)*(sharp+edge)*fade*(1.0-0.12*f)*smoothstep(0.0,0.16,sliver);
        }
    }
    for(var j=0;j<40;j++){
        let f=f32(j);
        let age=fract(phase+0.29*hash21(vec2f(3,f)));
        let pos=fxPolar(f*2.399)*(0.166+0.25*age);
        let e=vec3f(pos.x,0.292-(0.13+0.15*hash21(vec2f(2,f)))*age,pos.y)-ro;
        if dot(e,rd)<depth {
            color+=vec3f(1,0.52,0.18)*sin(age*3.14159)*fxStar(e,rd,0.0029);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(vesper(ro,normalize(rd+dx),time)+vesper(ro,normalize(rd-dx),time));
}
