const gold=vec3f(0.99,0.61,0.19);
const enamel=vec3f(0.035,0.48,0.52);

fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    return (length(q)-1.0)*min(r.x,min(r.y,r.z));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn shield(p: vec3f, t: f32) -> vec3f {
    let base=p-vec3f(0.049,0.049,0.058);
    return vec3f(fxRotate(-0.54-0.34*sin(t*2.7))*base.xy,base.z);
}

fn shape(q: vec3f, t: f32) -> vec2f {
    let p=vec3f(abs(q.x),q.yz);
    let shell=oval(p-vec3f(0,-0.060,0),vec3f(0.095,0.145,0.066));
    var h=vec2f(shell,1);
    h=nearer(h,oval(p-vec3f(0,0.069,0.017),vec3f(0.109,0.066,0.072)),2);
    h=nearer(h,oval(p-vec3f(0,0.133,0.021),vec3f(0.061,0.051,0.054)),1);
    h=nearer(h,length(p-vec3f(0.044,0.147,0.052))-0.021,3);
    h=nearer(h,oval(p-vec3f(0.0,0.071,0.085),vec3f(0.029,0.041,0.014)),5);
    let horn=vec3f(0.079,0.211,0.038);
    let tip=vec3f(0.07+0.022*sin(t*2.7),0.281,0.024);
    h=nearer(h,fxRod(p,vec3f(0.032,0.155,0.033),horn)-0.014,2);
    h=nearer(h,fxRod(p,horn,tip)-0.011+0.083*(p.y-0.211),2);
    let u=shield(p,t);
    let lid=oval(u-vec3f(0.031,-0.125,0),vec3f(0.064,0.142,0.034));
    h=nearer(h,lid,4);
    // Three pairs of legs grasp and release in sequence.
    for(var i=0;i<3;i++){
        let k=f32(i)-1.0;
        let knee=vec3f(0.14+0.016*sin(2.7*t+k),0.008+k*0.11,-0.031);
        let toe=knee+vec3f(0.047,0.085*k-0.016,0.013*sin(4.6*t+2.8*k));
        let foot=toe+vec3f(-0.021,0.029*k-0.023,0.035);
        let thigh=fxRod(p,vec3f(0.042,0.012+k*0.068,-0.012),knee)-0.0105;
        let shin=fxRod(p,knee,toe)-0.008;
        h=nearer(h,min(thigh,shin),2);
        h=nearer(h,fxRod(p,toe,foot)-0.004,2);
        h=nearer(h,length(p-knee)-0.014,1);
    }
    return h;
}

fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=ro-fxCenter-vec3f(0,0.021*sin(3.2*time),0);
    let turn=fxRotate(0.29*sin(1.29*time));
    let a=turn*eye.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,eye.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.41,-0.31,-0.14),vec3f(0.41,0.34,0.17));
    var col=fxFloor(ro,rd,vec3f(0.18,0.081,0.014),0.30);
    var near=10.0;
    var t=span.x;
    for(var i=0;i<92 && t<span.y;i++){
        let p=o+t*d;
        let hit=shape(p,time);
        if hit.x<0.00038 {
            near=t;
            let n=surfaceNormal(p,time);
            let rim=1.0-clamp(-dot(n,d),0.0,1.0);
            let q=vec3f(abs(p.x),p.yz);
            col=fxBrass(n,d,gold);
            if hit.y==1.0 {
                let seam=abs(fract(q.y*32.0+q.x*q.x*40.0)-0.5);
                let bands=select(0.0,0.92,seam<0.09 && p.y<0.04);
                col=fxBrass(n,d,mix(enamel,gold,bands));
            } else if hit.y==2.0 && p.y>0.028 && p.y<0.114 && q.x<0.094 && p.z>0.045 {
                let collar=abs(fract(q.x*16.0+abs(q.y-0.072)*21.0)-0.5);
                col=mix(col,vec3f(0.04,0.16,0.13),1.0-smoothstep(0.035,0.068,collar));
            } else if hit.y==5.0 {
                col=vec3f(0.06,0.47,0.53)*(0.84+0.3*sin(4.6*time))+vec3f(0.27,1.0,0.96)*rim;
                col+=vec3f(0.69,0.96,1.0)*fxGlow(abs(p.x)+abs(p.y-0.071)*0.43,0.003);
            } else if hit.y==3.0 {
                col=vec3f(0.95,0.29,0.02)+vec3f(1.0,0.78,0.09)*pow(1.0-rim,4.0);
            } else if hit.y==4.0 {
                let uv=(shield(q,time).xy-vec2f(0.031,-0.125))/vec2f(0.064,0.142);
                let trim=abs(length(uv)-0.87);
                let ribs=abs(fract(uv.y*3.0+0.51*abs(uv.x))-0.5);
                let gild=1.0-smoothstep(0.034,0.06,min(trim,min(abs(uv.x),ribs)));
                col=fxBrass(n,d,mix(vec3f(0.023,0.30,0.54),gold,gild));
                col+=vec3f(0.12,0.92,0.94)*fxGlow(trim,0.024)*0.63;
            }
            col+=gold*0.29*rim*rim+gold*max(0.0,n.y)*smoothstep(0.10,0.25,p.y)*0.63;
            break;
        }
        t+=hit.x*0.89;
    }

    // Three swept facets of each luminous membranous wing hinge in depth.
    for(var i=0;i<2;i++){
        let signX=select(-1.0,1.0,i==1);
        let hinge=vec3f(0.06*signX,0.066,-0.009);
        let flutter=0.47*sin(12.0*time);
        let across=vec3f(cos(flutter)*signX,0,sin(flutter));
        let normal=cross(across,vec3f(0,1,0));
        let plane=fxPlane(o-hinge,d,normal,0.0);
        if plane<0.0 || plane>=near {continue;}
        let p=o+plane*d-hinge;
        for(var k=0;k<3;k++){
            let f=f32(k);
            let uv=fxRotate(0.40*f-0.51)*vec2f(dot(across,p),p.y);
            let size=0.348-0.029*f;
            let s=uv.x/size;
            let width=0.043*sin(3.14159*clamp(s,0.0,1.0));
            if abs(uv.y)>width || s<=0.0 || s>=1.0 {continue;}
            let edge=fxGlow(abs(uv.y)-width,0.0021);
            let rib=fxGlow(uv.y,0.0018);
            let vein=pow(0.5+0.5*sin(412.0*(uv.x-abs(uv.y))),7.0);
            col=col*0.39+mix(enamel,vec3f(0.27,0.85,0.96),s)*(0.63+0.31*vein)+gold*(0.79*edge+0.54*rib);
        }
    }
    let sun=vec3f(0,0.253+0.016*sin(time*2.7),0.035)-o;
    let r=fxRay(sun,d);
    col+=gold*(0.35*exp(-r*11.0)+0.92*fxGlow(r-0.046,0.0021));
    if dot(sun,d)<near {
        col+=vec3f(1.0,0.64,0.15)*fxGlow(r,0.032)+vec3f(1.0,0.83,0.43)*fxStar(sun,d,0.009);
    }
    // Gather a shower of cinders towards the little sun instead of
    // emitting them. Each mote is occluded by the body in front of it.
    for(var k=0;k<41;k++){
        let index=f32(k);
        let u=fract(0.4*time+index*0.618);
        let dir=fxPolar(index*2.4+u*3.4);
        let radius=0.372*(1.0-u)+0.03;
        let delta=vec3f(dir.x*radius,mix(-0.24,0.248,u),dir.y*radius)-o;
        if dot(delta,d)<near {
            col+=gold*fxGlow(fxRay(delta,d),0.0029)*sin(3.14159*u)*(0.7+0.34*sin(index+7.3*time));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
