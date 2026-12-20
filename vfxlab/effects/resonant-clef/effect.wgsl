// A continuous ribbon through a set of cubic control points in three
// dimensions. Where the strokes cross the lifted tip is in front of the stem.
const bends = array<vec3f,25>(
    vec3f(-0.073,-0.220,0.003),vec3f(-0.113,-0.284,0.036),vec3f(0.024,-0.335,0.043),vec3f(0.033,-0.248,0.018),
    vec3f(0.049,-0.141,-0.004),vec3f(-0.055,0.101,-0.052),vec3f(-0.035,0.227,-0.031),
    vec3f(-0.028,0.294,-0.019),vec3f(0.002,0.313,-0.001),vec3f(0.034,0.338,0.009),
    vec3f(0.147,0.204,0.070),vec3f(0.016,0.129,0.079),vec3f(-0.091,0.035,0.047),
    vec3f(-0.198,-0.056,0.023),vec3f(-0.124,-0.169,-0.018),vec3f(-0.013,-0.162,-0.025),
    vec3f(0.101,-0.153,-0.039),vec3f(0.153,-0.049,0.010),vec3f(0.091,0.007,0.027),
    vec3f(0.051,0.057,0.052),vec3f(-0.068,0.024,0.066),vec3f(-0.063,-0.040,0.052),
    vec3f(-0.062,-0.070,0.046),vec3f(-0.051,-0.083,0.027),vec3f(-0.034,-0.090,0.017)
);

fn clef(pos: f32) -> vec3f {
    let k=clamp(i32(pos),0,7);
    let h=pos-f32(k);
    let m=1.0-h;
    return m*m*m*bends[3*k] + 3.0*m*m*h*bends[3*k+1] + 3.0*m*h*h*bends[3*k+2] + h*h*h*bends[3*k+3];
}

fn choral(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let center=ro-fxCenter-vec3f(0,0.016*cos(t*2.7),0);
    let turn=fxRotate(0.5*sin(t*1.23));
    let v=turn*center.xz;
    let w=turn*rd.xz;
    let o=vec3f(v.x,center.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    let gold=vec3f(0.98,0.54,0.133);
    let mint=vec3f(0.12,0.93,0.86);
    var col=fxFloor(ro,rd,gold*0.12,0.28);
    var light=0.0;
    var depth=10.0;
    let radius=0.279;
    let b=dot(o.xz,d.xz);
    let aa=max(0.00001,dot(d.xz,d.xz));
    let det=b*b-aa*(dot(o.xz,o.xz)-radius*radius);
    var a=clef(0.0);
    for(var i=1;i<=116;i++) {
        let point=clef(f32(i)*(8.0/116.0));
        let sd=fxTrail(o,d,a,point);
        let h=(f32(i)-1.0+sd.y)/116.0;
        let width=0.008+0.014*pow(0.5+0.5*cos(h*33.0+1.18),1.8)+0.015*exp(-168.0*h);
        let beat=pow(0.5+0.5*sin(23.0*h-4.81*t),7.0);
        light=max(light,exp(-32.0*sd.x)*(0.41+0.69*beat));
        if sd.x<width {
            let z=sd.z-sqrt(max(0.0,width*width-sd.x*sd.x));
            if z<depth {
                let normal=o+d*z-mix(a,point,sd.y);
                let s=h*8.0;
                let tangent=normalize(clef(min(8.0,s+0.019))-clef(max(0.0,s-0.019)));
                let n=normalize(normal-tangent*dot(normal,tangent)*0.94);
                col=fxBrass(n,d,gold)+gold*(0.19+0.24*beat);
                col+=vec3f(0.48,0.77,0.69)*beat;
                depth=z;
            }
        }
        a=point;
    }
    col+=gold*light*0.8;
    let melody=fract(t*0.265);
    let pin=clef(melody*8.0)-o;
    for(var i=0;i<21;i++){
        let age=fract(t*0.76+f32(i)*0.618);
        let seed=hash21(vec2f(f32(i),3.1));
        let fraction=fract((t-age/0.76)*0.265);
        let pos=clef(8.0*fraction)+vec3f(0.2*seed-0.10,0.146,0.13*sin(f32(i)))*age;
        let rel=pos-o;
        if dot(rel,d)<depth {
            col+=gold*fxGlow(fxRay(rel,d),0.0018+0.0023*seed)*sin(3.14159*age);
        }
    }
    if dot(pin,d)<depth+0.033 {
        col+=mint*fxStar(pin,d,0.012)*(1.0-smoothstep(0.93,1.0,melody))*smoothstep(0.0,0.05,melody);
    }
    if det>0.0 {
        for(var j=0;j<2;j++){
            let z=(-b+select(1.0,-1.0,j==0)*sqrt(det))/aa;
            if z<0.0 || z>depth {continue;}
            let p=o+z*d;
            let phase=atan2(p.z,p.x)+0.64*t;
            let y=p.y-0.098*sin(phase)+0.029*cos(phase*3.0);
            let line=round(y/0.031);
            if abs(y)<0.084 {
                let gap=abs(y-clamp(line,-2.0,2.0)*0.031);
                let shimmer=0.29+0.16*cos(3.0*phase+t*2.1);
                col+=mint*fxGlow(gap,0.00135)*shimmer;
            }
            let u=phase/fxTau*15.0;
            let k=round(u)-floor(round(u)/15.0)*15.0;
            let off=vec2f((u-round(u))*fxTau*radius/15.0,y-0.031*(floor(5.0*hash21(vec2f(k,0.73)))-2.0));
            let ell=length(fxRotate(-0.45)*off*vec2f(0.7,1.0))-0.011;
            let stem=fxBox(vec3f(off-vec2f(0.012,0.026),0),vec3f(0.0019,0.027,0.01));
            col+=mix(mint,vec3f(0.81,0.96,1.0),0.52)*fxGlow(max(0.0,min(ell,stem)),0.002);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(choral(ro,normalize(rd+0.23*(du+dv)),time)
             + choral(ro,normalize(rd-0.23*(du+dv)),time));
}
