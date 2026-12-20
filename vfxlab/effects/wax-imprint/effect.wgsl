fn mark(p: vec3f,h: f32,spread: f32) -> vec2f {
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let q=vec2f(r,p.y-h);
    let plate=fxBox(vec3f(q.x,q.y-0.029,0),vec3f(0.162,0.024,0.04))-0.005;
    let fillet=length(vec2f(r-0.141,q.y-0.053))-0.013;
    let boss=length(vec2f(q.x,q.y*2.19-0.084))-0.136;
    let ferrule=length(vec2f(r-0.058,q.y-0.112))-0.013;
    let grip=length(vec2f(q.x+0.013*sin(q.y*32.2),max(0.0,abs(q.y-0.171)-0.066)))-0.045;
    let pommel=length(vec2f(q.x,(q.y-0.249)*1.11))-0.085;
    let bead=length(vec2f(q.x-0.084,q.y-0.24))-0.006;
    let stud=length(vec2f(r,q.y-0.318))-0.02;
    let brass=min(min(min(plate,fillet),min(boss,ferrule)),min(bead,stud));
    let wood=min(grip,pommel);
    let edge=(0.213+0.012*sin(7.0*a)+0.014*cos(5.0*a+0.71)+0.005*sin(14.0*a))*spread;
    let floorD=max(r-edge,abs(p.y+0.002)-0.010)-0.007;
    let rim=length(vec2f(q.x-mix(0.152,edge,0.51),p.y-0.008))-0.023;
    let wax=min(floorD,rim);
    var best=select(vec2f(brass,1),vec2f(wood,2),wood<brass);
    if wax<best.x {best=vec2f(wax,0);}
    return best;
}

fn signet(uv: vec2f) -> f32 {
    let sun=fxFold(uv,10.0);
    let r=length(uv);
    let ring=min(abs(r-0.125),abs(r-0.114))-0.0017;
    let beads=length(fxFold(uv,32).xy-vec2f(0.1195,0))-0.0028;
    let centre=abs(r-0.044)-0.0035;
    let rays=abs(sun.x-0.076)+abs(sun.y)*2.68-0.026;
    let dotR=length(fxFold(fxRotate(0.314)*uv,10).xy-vec2f(0.079,0))-0.0063;
    let centreGem=abs(uv.x)+abs(uv.y)*0.63-0.014;
    return min(min(ring,beads),min(centreGem,min(centre,min(rays,dotR))));
}

fn imprint(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let phase=fract(t*0.356+0.508);
    let lift=smoothstep(0.08,0.28,phase)*(1.0-smoothstep(0.79,1.0,phase));
    let h=0.015+0.267*lift;
    let spread=1.0-0.13*smoothstep(0.57,0.96,phase)*(1.0-smoothstep(0.963,1.0,phase))+0.025*sin(phase*28.0)*exp(-8.0*phase);
    let tilt=fxRotate(-0.39);
    let o=vec3f(ro.x,tilt*(ro.yz-vec2f(0.105,0)));
    let d=vec3f(rd.x,tilt*rd.yz);
    let brass=vec3f(0.89,0.54,0.18);
    let gold=vec3f(1.0,0.61,0.125);
    let crimson=vec3f(0.86,0.036,0.067);
    var c=fxFloor(ro,rd,crimson*0.15,0.29);
    let range=boxRange(o,d,vec3f(-0.27,-0.04,-0.27),vec3f(0.27,h+0.352,0.27));
    var limit=6.0;
    var depth=range.x;
    for(var i=0;i<93 && depth<range.y;i++) {
        let p=o+d*depth;
        let dh=mark(p,h,spread);
        if dh.x<0.00046 {
            limit=depth;
            let e=vec2f(0.00083,-0.00083);
            let n=normalize(e.xyy*mark(p+e.xyy,h,spread).x+e.yyx*mark(p+e.yyx,h,spread).x
                            +e.yxy*mark(p+e.yxy,h,spread).x+e.xxx*mark(p+e.xxx,h,spread).x);
            let shine=fxBrass(n,d,brass);
            let a=atan2(p.z,p.x);
            if dh.y<0.5 {
                let seal=signet(p.xz);
                let power=1.0-smoothstep(0.52,0.93,phase);
                let crust=fbm3(p*22.0);
                c=fxBrass(n,d,crimson)*0.55+crimson*(0.11+0.31*crust);
                c+=gold*(1.0-smoothstep(-0.001,0.001,seal))*(0.52+power*0.68)*max(n.y,0.0);
                c+=gold*fxGlow(seal,0.0019)*power*0.39*max(n.y,0.0);
            } else if dh.y<1.5 {
                let engraving=pow(abs(sin(31.0*a)),6.0);
                c=shine*(1.0-0.38*engraving*smoothstep(0.119,0.14,length(p.xz)));
                c+=crimson*exp(-23.0*(p.y-h))*0.31;
            } else {
                let grain=noise3(vec3f(p.x*110.0,p.y*17.0,p.z*78.0)+t*0.015);
                let wood=vec3f(0.36,0.083,0.046)*(0.65+grain);
                c=fxBrass(n,d,wood)*0.66+wood*max(0.11,dot(n,normalize(vec3f(-0.53,0.8,0.42))));
            }
            break;
        }
        depth+=dh.x*0.58;
    }
    let burst=smoothstep(0.0,0.56,phase);
    for(var j=0;j<72;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f*13.1,4.1));
        let dir=fxPolar(2.39997*f+burst*0.28);
        let rad=0.175+(0.101+0.144*seed)*burst;
        let p=vec3f(dir.x*rad,0.029+0.54*seed*burst*(1.0-burst),dir.y*rad);
        if dot(p-o,d)>limit {continue;}
        let fade=sin(3.14159*burst);
        c+=mix(crimson,gold,seed)*fxStar(p-o,d,0.0017+0.0016*seed)*fade;
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.237;
    return 0.5*(imprint(ro,normalize(rd+delta),time)+imprint(ro,normalize(rd-delta),time));
}
