// One beat covers descent, contact, and the slower recovery. The press
// cannot pass through the billet, including during squash.
fn hammerHeight(phase: f32) -> f32 {
    let rise=smoothstep(0.018,0.38,phase);
    let fall=1.0-smoothstep(0.82,1.0,phase);
    return 0.196*rise*fall;
}

fn smith(p:vec3f, phase:f32) -> vec2f {
    let lift=hammerHeight(phase);
    let base=fxBox(p-vec3f(0,0.031,0),vec3f(0.225,0.024,0.141))-0.007;
    let ledge=fxBox(p-vec3f(0,0.061,0),vec3f(0.183,0.012,0.121))-0.004;
    let waist=fxBox(p-vec3f(0,0.141,0),vec3f(0.099+0.051*pow(abs((p.y-0.138)/0.081),2.0),0.081,0.082))-0.009;
    let table=fxBox(p-vec3f(-0.017,0.239,0),vec3f(0.202,0.037,0.094))-0.006;
    let shoulder=max(abs(p.z)-0.083,max(-p.x-0.348,p.x+0.145));
    let heel=max(shoulder,max(p.y-0.281,0.111-0.463*p.x-p.y));
    let taper=clamp((p.x-0.171)*4.9,0.0,1.0);
    let cone=length(vec2f(p.z,p.y-0.207-0.047*taper))-0.068+0.059*taper;
    let horn=max(cone,max(0.155-p.x,p.x-0.377));
    let iron=min(min(table,min(heel,horn)),min(base,waist));
    let thickness=0.014+0.008*smoothstep(0.0,0.37,phase)*(1.0-smoothstep(0.967,1.0,phase));
    let bar=fxBox(p-vec3f(0.003,0.288+thickness,0.004),
        vec3f(0.206-1.7*thickness,thickness,0.042))-0.005;
    let joint=vec3f(p.x,p.y-0.295-2.0*thickness-lift,p.z);
    let piston=fxBox(joint-vec3f(0,0.063,0),vec3f(0.115,0.054,0.087))-0.008;
    let bands=fxBox(vec3f(joint.x,abs(joint.y-0.063)-0.043,joint.z),
                        vec3f(0.125,0.008,0.096))-0.003;
    let stem=max(length(joint.xz)-0.041,abs(joint.y-0.154)-0.031);
    let top=length(vec2f(length(joint.xz)-0.044,joint.y-0.179))-0.012;
    let cut=fxFold(vec2f(p.x,joint.y-0.062),6.0);
    let jewel=max(cut.x-0.027+0.65*abs(abs(p.z)-0.097),abs(abs(p.z)-0.096)-0.016);
    let ring=length(vec2f(length(vec2f(p.x,p.y-0.139))-0.048,abs(p.z)-0.091))-0.007;
    var hit=vec2f(min(iron,min(piston,stem)),1.0);
    let trim=min(min(ledge,bands),min(ring,top));
    if trim<hit.x {hit=vec2f(trim,2);}
    if bar<hit.x {hit=vec2f(bar,3);}
    if jewel<hit.x {hit=vec2f(jewel,4);}
    return hit;
}

fn stamp(ro:vec3f, rd:vec3f,time:f32) -> vec3f {
    let phase=fract(0.91*time+0.39);
    let flare=0.84*exp(-phase*8.0)+0.64*smoothstep(0.972,1.0,phase);
    let angle=fxRotate(0.33);
    let xz=angle*ro.xz;
    let v=angle*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(v.x,rd.y,v.y);
    let hot=vec3f(1.0,0.46,0.056);
    let gold=vec3f(0.88,0.50,0.15);
    let center=vec3f(0,0.308,0);
    let bounds=boxRange(o,d,vec3f(-0.38,0,-0.18),vec3f(0.40,0.75,0.18));
    var col=fxFloor(ro,rd,vec3f(0.16,0.064,0.032)*(0.73+flare),0.40);
    var depth=9.0;
    var t=bounds.x;
    for(var i=0;i<100 && t<bounds.y;i++){
        let p=o+d*t;
        let hit=smith(p,phase);
        if hit.x<0.0004 {
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*smith(p+e.xyy,phase).x+e.yyx*smith(p+e.yyx,phase).x
                +e.yxy*smith(p+e.yxy,phase).x+e.xxx*smith(p+e.xxx,phase).x);
            depth=t;
            let grain=noise3(p*139.0);
            let plate=select(vec3f(0.24,0.292,0.371),gold,hit.y>1.5);
            col=fxBrass(n,d,plate)*(0.74+0.24*grain);
            let steelLamp=normalize(vec3f(-0.53,0.75,-0.38));
            col+=plate*max(dot(n,steelLamp),0.0)*0.32;
            let bounce=max(0.0,dot(n,normalize(center-p)));
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(center-p))),8.0);
            col+=vec3f(1.0,0.224,0.017)*(bounce+shine)*exp(-length(p-center)*6.1)*(0.59+1.72*flare);
            if hit.y>2.5 && hit.y<3.5 {
                let heat=1.0-smoothstep(0.010,0.18,abs(p.x));
                col=vec3f(1.0,0.081,0.012)+vec3f(0.66,0.64,0.24)*heat*(0.72+0.37*grain);
                let fold=fxFold(p.xz,12.0);
                let mark=min(abs(length(p.xz)-0.022),abs(fold.y)+abs(fold.x-0.031)*0.43);
                if p.y>0.314 {col*=0.52+0.48*smoothstep(0.0014,0.0036,mark);}
            }
            if hit.y>3.5 {
                col=vec3f(0.025,0.57,0.72)*(0.46+0.45*n.y+0.48*abs(n.z)-0.33*n.x);
                col+=vec3f(0.48,0.85,0.94)*flare;
                col+=vec3f(0.51,0.64,0.67)*pow(abs(dot(n,normalize(vec3f(-0.53,0.71,0.59)))),9.0);
            }
            if length(vec2f(p.x,p.y-0.139))<0.039 && abs(p.z)>0.088 {
                let u=fxFold(vec2f(p.x,p.y-0.139),8.0);
                let seal=abs(abs(u.y)+0.41*abs(u.x-0.019)-0.006);
                col+=hot*(1.0+0.84*flare)*fxGlow(seal,0.0019);
            }
            break;
        }
        t+=hit.x*0.77;
    }
    for(var j=0;j<104;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,9.2));
        let speed=1.32+1.13*hash21(vec2f(f,3.12));
        let u=phase*speed;
        if u>1.0 {continue;}
        let a=fxTau*hash21(vec2f(f,8.1));
        let dir=fxPolar(a);
        let q=dir*(0.085+u*(0.24+seed*0.16));
        let velocity=0.06+0.71*seed;
        let height=0.312+velocity*u-1.237*u*u;
        if height<=0.0 {continue;}
        let pos=vec3f(q.x,height,q.y);
        let v0=vec3f(dir.x*0.34,velocity-2.474*u,dir.y*0.34);
        let trail=fxTrail(o,d,pos,pos-v0*min(u,0.061));
        if trail.z<depth && trail.x<0.047 {
            let arc=fxGlow(trail.x,0.0018+0.0024*seed);
            col+=mix(hot,vec3f(1,0.91,0.49),seed)*arc*(1.0-trail.y*0.91)*(1.0-u);
        }
    }
    let delta=center-o;
    col+=hot*fxStar(delta,d,0.018)*flare;
    col+=hot*(0.26+flare)*exp(-pow(fxRay(delta,d)/0.173,2.0));
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (stamp(ro, normalize(rd + offset), time)
                + stamp(ro, normalize(rd - offset), time));
}
