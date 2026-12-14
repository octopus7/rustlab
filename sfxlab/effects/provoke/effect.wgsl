// A hollow theatrical mask. Laughter lifts the lower rim and opens the
// crescent grin. Each horn follows a quadratic curve across three sections.
fn jester(p: vec3f, laugh: f32) -> vec2f {
    let x=abs(p.x);
    let u=vec3f(x,p.y,p.z);
    let w=length(vec3f(u.x*(1.0-0.72*p.y),p.y*0.83,p.z*0.94))-0.195;
    let bowl=max(abs(w)-0.013,-p.z-0.037);
    let eye=length(vec2f(x-0.075,(p.y-0.033-0.38*(x-0.075))*2.21))-0.055;
    let lip=p.y+0.094+0.011*laugh-x*x*3.62;
    let arch=length(vec2f(x*0.35,lip*1.11))-0.046-0.007*laugh;
    let smile=max(abs(lip)-(0.024+0.023*laugh),arch);
    let face=max(bowl,-min(eye,smile));
    var h=vec2f(face*0.64,1);
    let edge=max(max(abs(w)-0.018,-p.z-0.030),min(abs(p.z+0.012)-0.012,min(abs(eye)-0.004,abs(smile)-0.004)));
    if edge*0.44<h.x {h=vec2f(edge*0.44,2);}
    let socket=max(abs(w+0.018)-0.004,-u.z-0.024);
    if socket<h.x {h=vec2f(socket,3);}
    let stripe=abs(fract(x*33.0+0.5)-0.5);
    let fang=max(max(abs(w+0.005)-0.008,smile-0.002),max(-p.z,(stripe-0.337)*0.03));
    if fang*0.57<h.x {h=vec2f(fang*0.57,4);}
    let horn1=fxRod(u,vec3f(0.121,0.135,-0.004),vec3f(0.214,0.191,-0.031))-0.048;
    let horn2=fxRod(u,vec3f(0.214,0.191,-0.031),vec3f(0.267,0.259,-0.058))
             -0.040+0.33*(p.y-0.191);
    let horn3=fxRod(u,vec3f(0.267,0.259,-0.058),vec3f(0.267,0.308,-0.046))
             -0.018+0.33*(p.y-0.259);
    let h1=max(0.0,0.037-abs(horn1-horn2));
    let join=min(horn1,horn2)-h1*h1/0.148;
    let h2=max(0.0,0.019-abs(join-horn3));
    let horn=(min(join,horn3)-h2*h2/0.076)*0.66;
    if horn<h.x {h=vec2f(horn,5);}
    let nose=max(dot(abs(p-vec3f(0,-0.013,0.205)),vec3f(0.77,0.34,0.6))-0.022,0.192-p.z);
    if nose<h.x {h=vec2f(nose,2);}
    return h;
}

fn challenge(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let laugh=pow(0.5+0.5*sin(10.4*time),2.0);
    let turn=fxRotate(0.55*cos(2.0*time));
    let tilt=fxRotate(0.15*cos(time*3.6)+laugh*0.057);
    let pos=ro-fxCenter-vec3f(0,-0.021+0.035*sin(time*5.2),0);
    let a=turn*pos.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,pos.y),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.58,0.20);
    let red=vec3f(0.88,0.036,0.045);
    var color=fxFloor(ro,rd,red*(0.15+0.13*laugh),0.32);
    let clip=fxBall(o,d,0.46);
    var stop=7.0;
    var t=clip.x;
    for(var i=0;i<117 && t<clip.y;i++){
        let p=o+t*d;
        let h=jester(p,laugh);
        if h.x<0.00038 {
            stop=t;
            let e=vec2f(0.00044,-0.00044);
            let n=normalize(e.xyy*jester(p+e.xyy,laugh).x+e.yyx*jester(p+e.yyx,laugh).x
                +e.yxy*jester(p+e.yxy,laugh).x+e.xxx*jester(p+e.xxx,laugh).x);
            let shine=fxBrass(n,d,red);
            let diffuse=max(0.0,dot(n,normalize(vec3f(-0.42,0.71,0.5))));
            color=red*(0.19+0.47*diffuse)+shine*0.47;
            if h.y==1 {
                let paint=abs(abs(p.x)-0.12+0.026*sin(48.0*p.y));
                let brush=smoothstep(0.071,0.145,p.y)*(1.0-smoothstep(0.136,0.205,p.y));
                color+=gold*(1.0-smoothstep(0.003,0.013,paint))*brush;
                let moon = abs(length(p.xy-vec2f(0,0.131))-0.045);
                if p.z>0.0 {
                    color+=gold*fxGlow(moon,0.0026);
                    color+=gold*fxGlow(abs(p.x)*0.76+abs(p.y-0.131)*0.37-0.013,0.0027);
                }
            }
            if h.y==2 {color=fxBrass(n,d,gold);}
            if h.y==3 {
                let slit=length(vec2f(abs(p.x)-0.075,(p.y-0.033-0.38*(abs(p.x)-0.075))*2.21));
                color=vec3f(0.102,0.027,0.043)*(0.64+0.44*diffuse+0.23*noise3(p*133.0));
                let inside=dot(n,p)<0.0;
                if inside {
                    let ribbon=abs(p.z-0.067+0.007*cos(18.0*atan2(p.y,p.x)));
                    color+=gold*fxGlow(ribbon,0.0028)*0.52;
                }
                if p.z>0.05 && !inside {
                    let glow=(1.0-smoothstep(0.031,0.063,slit));
                    color+=vec3f(1.0,0.56,0.038)*glow;
                    color+=vec3f(0.84,0.70,0.43)*fxGlow(slit,0.018);
                }
            }
            if h.y==4 {color=vec3f(1.0,0.80,0.46)*(0.69+0.28*diffuse);}
            if h.y==5 {
                let band=0.84+0.13*sin(224.0*(p.y+abs(p.x)));
                color=mix(fxBrass(n,d,gold),vec3f(1.0,0.79,0.46)*(0.42+0.65*diffuse),smoothstep(0.19,0.27,p.y))*band;
            }
            break;
        }
        t+=h.x*0.97;
    }
    // Orange voice rings travel away from the mask along the face normal.
    for(var i=0;i<3;i++){
        let f=fract(time*0.81+f32(i)/3.0);
        let z=0.06+f*0.23;
        let depth=fxPlane(o,d,vec3f(0,0,1),z);
        if depth>0.0 && depth<stop {
            let q=(o+d*depth).xy;
            let ring=length(q)-0.215-f*0.147;
            let petals=pow(0.5+0.5*cos(atan2(q.y,q.x)*6.0),3.0);
            color+=mix(red,gold,f)*fxGlow(ring,0.0037)*petals*sin(f*3.141593);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (challenge(ro, normalize(rd + diagonal), time)
                + challenge(ro, normalize(rd - diagonal), time));
}
