// Two winged quavers answer one another in complementary phrases.
fn spritePos(time: f32, side: f32) -> vec3f {
    let a=1.96*time-4.08;
    return vec3f(0.222*cos(a)*side,0.28+0.108*sin(a*2.0+side*1.09),0.208*sin(a)*side);
}

fn spriteMap(q: vec3f, time: f32) -> vec2f {
    let body=length(q*vec3f(0.923,1.036,1.0))-0.078;
    let stem=fxRod(q,vec3f(0.068,0,0),vec3f(0.068,0.191,0))-0.009;
    let bend=q-vec3f(0.049,0.115,0);
    let flag=max(max(abs(length(bend.xy)-0.071)-0.013,abs(bend.z)-0.009),max(0.068-q.x,0.094-q.y));
    let foot=length(q-vec3f(0.068,0.191,0))-0.012;
    var h=vec2f(body,1);
    if min(min(stem,foot),flag)<h.x {h=vec2f(min(min(stem,foot),flag),2);}
    let face=q-vec3f(0,0,0.071);
    let lids=0.43+0.57*abs(cos(1.9*time));
    let eye=length(vec3f(abs(face.x)-0.026,(face.y-0.009)*0.59/lids,face.z))-0.0075;
    let smile=max(max(abs(length(face.xy)-0.021)-0.003,abs(face.z-0.004)-0.003),face.y+0.013);
    if min(smile,eye)<h.x {h=vec2f(min(smile,eye),3);}
    let beat=sin(16.0*time);
    let offset=vec3f(abs(q.x)-0.047,q.y+0.005,q.z+0.034);
    let wing=fxRotate(-0.72+0.37*beat)*offset.xy;
    let winglet=fxRotate(-0.18+0.27*beat)*offset.xy;
    let feather=0.51*(length(vec3f((wing-vec2f(0.069,0))*vec2f(0.48,1.0),2.0*(offset.z+wing.x*0.43)))-0.037);
    let tip=0.55*(length(vec3f((winglet-vec2f(0.051,0))*vec2f(0.55,1.0),1.91*(offset.z+winglet.x*0.426)))-0.029);
    if min(feather,tip)<h.x {h=vec2f(min(feather,tip),4);}
    return h;
}

fn doubleSong(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let blue=vec3f(0.021,0.722,1.0);
    let red=vec3f(1.0,0.094,0.23);
    let gold=vec3f(1.0,0.62,0.12);
    var rgb=fxFloor(ro,rd,mix(blue,red,0.65)*0.15,0.376);
    var depth=10.0;
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let tint=select(blue,red,j==0);
        let center=spritePos(time,side);
        let angle=fxRotate(-2.2*center.x+side*0.16*sin(3.36*time));
        let tilt=fxRotate(side*(0.19*cos(time*4.72)+0.136));
        let q=ro-center;
        let a=vec3f(angle*q.xz,q.y).xzy;
        let b=vec3f(angle*rd.xz,rd.y).xzy;
        let o=vec3f(tilt*a.xy,a.z);
        let d=vec3f(tilt*b.xy,b.z);
        let box=boxRange(o,d,vec3f(-0.205,-0.107,-0.137),vec3f(0.205,0.209,0.089));
        var t=box.x;
        for(var i=0;i<109 && t<min(box.y,depth);i++){
            let p=o+d*t;
            let h=spriteMap(p,time+side*0.61);
            if h.x<0.00035 {
                let e=vec2f(0.00041,-0.00041);
                let n=normalize(e.xxx*spriteMap(p+e.xxx,time+side*0.61).x+e.xyy*spriteMap(p+e.xyy,time+side*0.61).x+
                    e.yxy*spriteMap(p+e.yxy,time+side*0.61).x+e.yyx*spriteMap(p+e.yyx,time+side*0.61).x);
                let lit=0.71+0.29*dot(n,normalize(vec3f(-0.5,0.88,0.57)));
                rgb=fxBrass(n,d,tint)*0.68+tint*lit*0.58;
                if h.y==2.0 {rgb=fxBrass(n,d,gold)+tint*0.356;}
                if h.y==3.0 {rgb=vec3f(0.029,0.016,0.031);}
                if h.y==4.0 {
                    let edge=1.0-abs(dot(n,d));
                    rgb=mix(tint,vec3f(1),lit*0.68)+tint*edge*0.39;
                }
                depth=t;
                break;
            }
            t+=0.92*h.x;
        }
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let tint=select(blue,red,j==0);
        let center=spritePos(time,side);
        for(var lane=0;lane<3;lane++){
            let k=f32(lane)-1.0;
            var prior=center;
            var nearest=10.0;
            var gain=0.0;
            for(var i=1;i<=42;i++){
                let u=f32(i)/42.0;
                let v=1.3*u;
                let c=spritePos(time-v,side)+vec3f(0,0.021*k,0);
                let h=fxTrail(ro,rd,prior,c);
                if h.z<depth && h.x<nearest {
                    nearest=h.x;
                    gain=1.0-u;
                }
                prior=c;
            }
            rgb+=tint*gain*fxGlow(nearest,0.0034);
        }
        for(var i=0;i<43;i++){
            let k=f32(i);
            let age=fract(0.67*time+k*0.618034);
            let off=vec3f(cos(k*3.6),sin(k*2.7),cos(k*1.51));
            let c=spritePos(time-1.37*age,side)+0.086*sqrt(age)*off;
            if dot(c-ro,rd)<depth && fxRay(center-ro,rd)>0.067 {
                rgb+=mix(tint,gold,0.48)*(1.0-age)*fxStar(c-ro,rd,0.0038);
            }
        }
        let delta=center-ro;
        if dot(delta,rd)<depth+0.062 {rgb+=0.171*tint*exp(-82.0*pow(fxRay(delta,rd),2.0));}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(doubleSong(ro,normalize(rd+0.23*(du+dv)),time)
             + doubleSong(ro,normalize(rd-0.23*(du+dv)),time));
}
