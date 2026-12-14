fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn spine(y:f32,t:f32) -> vec3f {
    let u=clamp((y+0.18)/0.382,0.0,1.0);
    let x=0.102*sin(t*2.05-5.8*u)*u;
    let z=-0.049*sin(5.3*u+0.73*t)-0.094+0.21*pow(1.0-u,2.0);
    return vec3f(x,u*0.382-0.18,z);
}

fn head(p:vec3f,t:f32) -> vec3f {
    let v=p-spine(0.202,t);
    let w=fxRotate(0.31*sin(2.05*t+2.51))*v.xz;
    return vec3f(abs(w.x),v.y,w.y);
}

// Use angular height to locate the cross-section of the glass helix. The
// first and last arcs close on a tapered tail behind the sentinel.
fn coil(p:vec3f) -> vec2f {
    let u=fract(atan2(p.z,p.x)/fxTau-0.25);
    let r=length(p.xz);
    var hit=vec2f(4,0);
    for(var i=0;i<3;i++){
        let turn=u+f32(i);
        let center=vec2f(0.111+0.059*turn,-0.148-0.045*turn-0.023*smoothstep(2.72,3.0,turn));
        let radius=0.047-0.045*smoothstep(2.19,3.04,turn);
        let dist=length(vec2f(r,p.y)-center)-radius;
        if dist<hit.x {hit=vec2f(dist,turn);}
    }
    return hit;
}

fn shape(p:vec3f,t:f32) -> vec2f {
    let h=head(p,t);
    let stem=length(p-spine(p.y,t))-0.054;
    let lower=coil(p);
    var hit=vec2f(stem*0.53,1);
    hit=nearer(hit,lower.x,2.0+lower.y);
    let bridge=fxRod(p,spine(-0.18,t),vec3f(0,-0.148,0.111))-0.047;
    hit=nearer(hit,bridge,1);
    let hood=vec3f(h.x*(1.0-1.3*(h.y+0.041)),h.y+0.057,h.z+h.x*h.x*1.37+0.025);
    hit=nearer(hit,oval(hood,vec3f(0.164,0.189,0.028))*0.68,5);
    let skull=oval(h-vec3f(0.0,0.011,0.037),vec3f(0.094,0.074,0.091));
    let snout=oval(h-vec3f(0.0,-0.008,0.111),vec3f(0.065,0.038,0.067));
    hit=nearer(hit,min(skull,snout),6);
    let eye=oval(h-vec3f(0.063,0.031,0.094),vec3f(0.026,0.021,0.023));
    hit=nearer(hit,eye,7);
    let flick=pow(max(0.0,sin(5.8*t+2.4)),2.0);
    let joint=vec3f(0,-0.038,0.148+0.083*flick);
    let end=joint+vec3f(0.029,-0.021-0.008*sin(18.0*t),0.029)*flick;
    let tongue=min(fxRod(h,vec3f(0,-0.029,0.143),joint),fxRod(h,joint,end))-0.0031;
    hit=nearer(hit,tongue,9);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let rot=fxRotate(0.29);
    let e=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(e.x,ro.y-0.313,e.y);
    let d=vec3f(b.x,rd.y,b.y);
    let span=fxBall(o,d,0.60);
    var col=fxFloor(ro,rd,vec3f(0.053,0.26,0.13),0.37);
    let green=vec3f(0.19,0.87,0.43);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if ground>0.0 {col*=0.15+0.85*smoothstep(0.22,0.31,length((ro+rd*ground).xz));}
    let cyan=vec3f(0.043,0.63,0.62);
    let gold=vec3f(1.0,0.76,0.25);
    var t=span.x;
    var last=8.0;
    var aura=0.0;
    for(var i=0;i<121 && t<span.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00042 {
            let h=head(p,time);
            let n=surfaceNormal(p,time);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.6);
            let light=0.49+0.40*max(0.0,dot(n,normalize(vec3f(-0.56,0.83,0.69))));
            last=t;
            if hit.y<5.0 {
                let strand=select((p.y+0.17)*24.0,-(hit.y-2.0)*7.0,hit.y>1.5);
                let pulse=pow(0.5+0.5*cos(strand-4.51*time),4.0);
                let q=select(vec2f(atan2(n.x,n.z)*3.82,p.y*52.0),vec2f(atan2(n.y,dot(n.xz,normalize(p.xz+0.00001)))*4.77465,(hit.y-2.0)*61.0),hit.y>1.5);
                let uv=abs(fract(q+vec2f(0.5*floor(q.y),0.0))-0.5);
                let scales=fxGlow(uv.x+uv.y-0.50,0.041);
                let dye=0.24+0.42*noise3(p*32.0+time*0.84);
                col=(cyan*0.31+green*dye*pulse)*light + green*scales*(0.23+0.30*pulse);
            } else if hit.y==5.0 {
                let uv=vec2f(h.x-0.103,h.y+0.015);
                let r=length(vec2f(uv.x,uv.y*0.61));
                let mark=abs(r-0.031);
                col=mix(vec3f(0.025,0.095,0.14),cyan,smoothstep(0.053,0.10,r))*light;
                col+=gold*fxGlow(mark,0.0034)+green*fxGlow(r,0.014);
                let fan=pow(0.5+0.5*sin(31.0*atan2(h.x,h.y+0.23)),8.0);
                col+=green*0.27*fan;
            } else if hit.y==6.0 {
                let smile=abs(h.y+0.024+0.004*cos(h.x*84.0));
                let seam=select(1.0,0.038+0.96*smoothstep(0.0016,0.0031,smile),h.z>0.124);
                col=cyan*(0.55+0.23*noise3(h*102.0))*light*seam;
            }
            else if hit.y==7.0 {
                let slit=abs(h.x-0.069)+0.25*abs(h.y-0.031);
                col=gold*smoothstep(0.003,0.006,slit)*1.14;
            } else {col=vec3f(1.0,0.13,0.31);}
            let r=reflect(d,n);
            let window=exp(-91.0*pow(abs(r.x+0.39),2.0))*smoothstep(-0.2,0.9,r.y);
            col+=green*rim*0.52+fxBrass(n,d,cyan)*0.40+vec3f(0.53,0.86,0.99)*window*0.72;
            break;
        }
        aura+=exp(-72.0*hit.x)*hit.x*1.18;
        t+=0.80*hit.x;
    }
    col+=green*aura;
    for(var i=0;i<32;i++){
        let k=f32(i);
        let age=fract(0.53*time+k*0.618);
        let pos=fxPolar(k*3.85+2.08*age)*(0.253+0.037*sin(4.1*k));
        let orb=vec3f(pos.x,-0.222+age*0.49,pos.y)-o;
        if dot(orb,d)<last {
            let r=fxRay(orb,d);
            col+=green*fxGlow(r-0.008*sin(3.14159*age),0.0016)*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
