fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn face(p: vec3f,t: f32) -> vec3f {
    let a=fxRotate(0.49*sin(t*1.25+0.64))*(p.xz-vec2f(0,0.029));
    let q=fxRotate(0.17*cos(2.3*t))*vec2f(a.x,p.y-0.101);
    return vec3f(abs(q.x),q.y,a.y);
}

fn feather(q: vec3f,t: f32) -> vec3f {
    let hinge=vec3f(abs(q.x),q.yz)-vec3f(0.107,0.014,0.0);
    let plane=fxRotate(-0.34-0.13*sin(t*3.0))*hinge.xy;
    return vec3f(plane.x,plane.y,hinge.z-0.38*plane.y);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let h=face(p,t);
    var hit=vec2f(oval(p+vec3f(0,0.074,0.0),vec3f(0.128,0.161,0.109)),1);
    let wing=feather(q,t);
    hit=nearer(hit,oval(wing+vec3f(0,0.094,0),vec3f(0.049,0.163,0.080)),2);
    let tail=vec3f(p.x,fxRotate(0.62)*(p.yz+vec2f(0.16,0.13)));
    hit=nearer(hit,oval(tail,vec3f(0.087,0.026,0.136)),2);
    hit=nearer(hit,oval(h,vec3f(0.167,0.132,0.135)),3);
    let tuft=fxRod(h,vec3f(0.101,0.058,0),vec3f(0.158,0.164,0.008))-0.042+0.35*(h.y-0.055);
    hit=nearer(hit,tuft,3);
    let socket=h-vec3f(0.069,0.0,0.093);
    hit=nearer(hit,oval(socket,vec3f(0.078,0.080,0.053)),4);
    hit=nearer(hit,length(socket-vec3f(0.0,0,0.038))-0.052,5);
    let brow=fxRod(h,vec3f(0.012,0.044,0.149),vec3f(0.159,0.105,0.064))-0.019+0.108*h.x;
    hit=nearer(hit,brow,6);
    let beak=length(vec2f(h.x,h.z-0.144+0.16*(h.y+0.03)))-0.020-0.27*(h.y+0.025);
    let tip=max(h.y+0.012+0.40*h.x,-h.y-0.084);
    hit=nearer(hit,max(tip,beak),8);
    let gem=dot(abs(h-vec3f(0,0.075,0.119)),vec3f(1.0,0.63,0.84))-0.021;
    hit=nearer(hit,gem,7);
    let arch=length(vec2f(length(p.xy)-0.275,p.z+0.031));
    hit=nearer(hit,max(arch-0.014,p.y+0.202),6);
    let claw=length(vec2f(length(vec2f(q.y+0.261,q.z+0.031))-0.021,q.x-0.064))-0.013;
    hit=nearer(hit,min(claw,fxRod(q,vec3f(0.063,-0.17,0.0),vec3f(0.064,-0.24,-0.024))-0.018),6);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o=ro-fxCenter-vec3f(0,0.037+0.016*sin(1.8*time),0);
    let d=rd;
    let span=boxRange(o,d,vec3f(-0.32,-0.33,-0.33),vec3f(0.32,0.33,0.28));
    let amber=vec3f(1.0,0.63,0.19);
    let mint=vec3f(0.24,0.93,1.0);
    var col=fxFloor(ro,rd,vec3f(0.046,0.073,0.22),0.31);
    var t=span.x;
    var last=4.0;
    let blink=1.0-pow(max(0.0,cos(time*1.93+0.53)),83.0);
    for(var i=0;i<95 && t<span.y;i++){
        let p=o+t*d;
        let hit=shape(p,time);
        if hit.x<0.00036 {
            let n=surfaceNormal(p,time);
            let h=face(p,time);
            let rim=1.0-clamp(-dot(n,d),0.0,1.0);
            let sun=max(0.0,dot(n,normalize(vec3f(-0.38,0.83,0.64))));
            let grain=noise3(p*243.0);
            let light=(0.52+0.49*sun)*(0.79+grain*0.30);
            last=t;
            let feathers=vec3f(0.14,0.16,0.38);
            var sheen=vec3f(0.26,0.38,0.58);
            col=feathers*light;
            if hit.y==1.0 {
                let chest=smoothstep(0.026,0.060,p.z);
                let xz=vec2f(atan2(p.x,p.z)*3.8,p.y*29.0);
                let u=fract(xz.x+0.5*floor(xz.y))-0.5;
                let tip=abs(fract(xz.y)-0.35-abs(u)*0.8);
                let trim=1.0-smoothstep(0.05,0.12,tip);
                col=mix(feathers,vec3f(0.98,0.81,0.53),chest)*light*(1.0-0.54*trim);
            } else if hit.y==2.0 {
                let q=feather(p,time);
                let arc=sin(112.0*q.z+4.1*q.x);
                let edge=fxGlow(q.y+0.18-1.2*abs(q.z),0.004);
                col=(feathers+vec3f(0.16,0.33,0.45)*(0.36+0.26*arc))*light+edge*amber*0.73;
            } else if hit.y==3.0 {
                let etch=abs(h.y-0.065-0.67*h.x);
                col+=vec3f(0.65,0.49,0.27)*fxGlow(etch,0.0027)*smoothstep(0.06,0.12,h.z);
            } else if hit.y==4.0 {
                col=vec3f(0.94,0.83,0.65)*light;
            } else if hit.y==5.0 {
                let uv=h.xy-vec2f(0.069,0);
                let r=length(uv);
                let iris=fxGlow(r-0.036,0.006)+0.42*fxGlow(r-0.031,0.015);
                let glare=fxGlow(length(uv-vec2f(-0.012,0.014)),0.006);
                let lid=smoothstep(0.051*blink,0.051*blink+0.004,abs(uv.y));
                col=mix(vec3f(0.015,0.022,0.058)+amber*iris+vec3f(1)*glare,feathers*light,lid);
            } else if hit.y==6.0 {
                col=fxBrass(n,d,amber);
            } else if hit.y==7.0 {
                col=mint*(0.91+0.51*sin(time*3.0))+vec3f(0.27)*n.y;
            } else if hit.y==8.0 {
                col=amber*(0.69+0.21*n.x+0.26*n.y);
            }
            col+=sheen*rim*rim*0.81;
            let gem=h-vec3f(0,0.075,0.125);
            col+=mint*exp(-length(gem)*31.0)*(0.52+0.35*sin(time*3.0));
            break;
        }
        t+=hit.x*0.74;
    }
    // A constellation of tiny moons, each lit by the same moving sun.
    let halo=fxPlane(o,d,vec3f(0,0,1),-0.144);
    if halo>0.0 && halo<last {
        let p=(o+halo*d).xy;
        let r=length(p);
        let gap=0.64+0.29*cos(24.0*atan2(p.y,p.x)-5.28*time);
        col+=vec3f(0.17,0.44,0.79)*(fxGlow(r-0.365,0.0017)*gap+0.64*fxGlow(r-0.310,0.0018))*smoothstep(0.025,0.18,abs(d.z));
    }
    for(var k=0;k<12;k++){
        let phase=f32(k)*fxTau/12.0+0.22*time;
        let pos=vec3f(0.337*fxPolar(phase),-0.144);
        let q=o-pos;
        let moon=fxBall(q,d,0.021);
        if moon.y>moon.x && moon.x<last {
            let n=normalize(q+d*moon.x);
            let light=max(0.0,dot(n,normalize(vec3f(cos(phase-time*0.57),0.26,sin(phase-time*0.57)))));
            col=vec3f(0.08,0.09,0.22)+amber*sqrt(light);
        } else if dot(-q,d)<last {
            col+=amber*0.21*exp(-fxRay(q,d)*36.0);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
