fn fuse(a: f32,b: f32) -> f32 {
    let h=max(0.0,1.0-abs(a-b)/0.041);
    return min(a,b)-0.01025*h*h;
}

fn swan(p: vec3f,t: f32) -> vec2f {
    let body=length((p-vec3f(-0.049,0.184,0))*vec3f(0.66,1,0.84))-0.116;
    let tail=fxRod(p,vec3f(-0.137,0.21,0),vec3f(-0.286,0.284,0))-0.058-0.161*(p.x+0.084);
    let crop=length((p-vec3f(0.077,0.219,0))*vec3f(1.18,0.97,1.14))-0.089;
    let f=0.014*sin(2.5*t);
    let a=vec3f(0.124,0.294,0);
    let b=vec3f(0.061,0.394,0);
    let c=vec3f(0.067+f,0.469,0);
    let d=vec3f(0.139+f,0.518,0);
    let throat=fxRod(p,vec3f(0.116,0.192,0),a)-0.044;
    let neck=fxRod(p,a,b)-0.031;
    let nape=fxRod(p,b,c)-0.029;
    let head=fxRod(p,c,d)-0.031;
    let skull=length((p-d)*vec3f(0.81,1.0,1.09))-0.053;
    let eye=length(vec3f(p.x-d.x-0.021,p.y-d.y-0.007,abs(p.z)-0.043))-0.011;
    let bill=fxRod(p,d+vec3f(0.035,-0.011,0),d+vec3f(0.131,-0.044,0))-0.037+0.17*(p.x-d.x);
    let wing=vec3f(p.x,p.y,abs(p.z));
    let spread=0.5+0.5*sin(2.99*t+1.46);
    var plume=1.0;
    for(var j=0;j<8;j++) {
        let u=f32(j)/7.0;
        let tip=vec3f(-0.334+0.191*u,0.307+0.201*u+0.045*spread,0.104+0.081*u+0.137*(1.0-spread));
        let root=vec3f(0.037-0.152*(1.0-u),0.204,0.089);
        let f0=clamp(dot(wing-root,tip-root)/dot(tip-root,tip-root),0.0,1.0);
        let q=wing-mix(root,tip,f0);
        let h=length(vec3f(q.x,q.y,1.46*q.z))-mix(0.045,0.005,f0*f0);
        plume=min(plume,h);
    }
    let torso=fuse(fuse(body,tail),fuse(crop,throat));
    let upper=fuse(fuse(neck,nape),fuse(head,skull));
    let silver=fuse(torso,upper);
    var best=select(vec2f(silver,0),vec2f(plume,1),plume<silver);
    if eye<best.x {best=vec2f(eye,2);}
    if bill<best.x {best=vec2f(bill,3);}
    return best;
}

fn purify(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.19+0.21*sin(1.72*t));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.017*cos(t*2.17),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let white=vec3f(0.86,0.956,1.0);
    let blue=vec3f(0.28,0.57,1.0);
    let gold=vec3f(0.96,0.52,0.123);
    var c=fxFloor(ro,rd,blue*0.17,0.38);
    let clip=boxRange(o,d,vec3f(-0.381,0.053,-0.369),vec3f(0.279,0.654,0.369));
    var depth=clip.x;
    var cut=7.0;
    for(var i=0;i<88 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=swan(p,t);
        if h.x<0.0004 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*swan(p+e.xyy,t).x+e.yyx*swan(p+e.yyx,t).x
                            +e.yxy*swan(p+e.yxy,t).x+e.xxx*swan(p+e.xxx,t).x);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let diffuse=0.31+0.53*max(0.0,dot(n,normalize(vec3f(0.49,0.81,0.41))));
            if h.y<1.5 {
                let phase=0.251+0.189*sin(1.61*t-0.97);
                let shade=mix(white,blue,smoothstep(phase,phase+0.34,p.y));
                c=shade*diffuse+fxBrass(n,d,white)*0.22+white*rim*0.36;
                if h.y>0.5 {c+=blue*0.13;}
            } else if h.y<2.5 {c=vec3f(0.026,0.031,0.081)+fxBrass(n,d,blue)*0.22;}
            else {c=fxBrass(n,d,gold)+gold*0.32;}
            break;
        }
        depth+=h.x*0.66;
    }
    let plane=fxPlane(o,d,vec3f(0,1,0),0.113);
    if plane>0.0 && plane<cut {
        let p=o+d*plane;
        let r=length(p.xz);
        let phi=atan2(p.z,p.x);
        let wave=r+0.008*sin(7.0*phi+3.41*t);
        let rim=fxGlow(sin(36.0*wave-4.5*t),0.131);
        c+=blue*(1.0-smoothstep(0.21,0.441,r))*(rim*0.88+0.19);
    }
    for(var j=0;j<49;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f*11.71,3.36));
        let age=fract(f*0.613+t*0.44);
        let side=fxPolar(f*4.169+1.7*age)*(0.259+seed*0.123);
        let q=vec3f(side.x,0.093+(0.212+0.277*seed)*age,side.y);
        if dot(q-o,d)>cut {continue;}
        c+=mix(white,blue,seed)*fxStar(q-o,d,0.0015+0.00141*seed)*sin(3.14159*age);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.229;
    return 0.5*(purify(ro,normalize(rd+delta),time)+purify(ro,normalize(rd-delta),time));
}
