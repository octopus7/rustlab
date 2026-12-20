// A boot in mid-step. Each feather pivots about the pin on the outside
// of the ankle. Absolute Z mirrors the wing onto the opposite side.
fn bootShape(p: vec3f, beat: f32) -> vec2f {
    let leg = p-vec3f(0.071,0.0,0);
    let radius = length(leg.xz);
    let cuff = max(radius-0.082-0.12*leg.y,abs(leg.y-0.033)-0.122)-0.009;
    let heel = fxBox(p-vec3f(0.068,-0.158,0),vec3f(0.073,0.011,0.066))-0.010;
    let toe = length(vec3f((p.x+0.064)*0.402,(p.y+0.105)*0.81,p.z*0.89))-0.085;
    let sole = max(abs(p.y+0.144)-0.009,length(vec2f(max(abs(p.x+0.065)-0.125,0.0),p.z))-0.081)-0.004;
    let leather=min(cuff,max(toe,-0.144-p.y));
    var h=vec2f(min(heel,leather),1);
    let cap=max(toe-0.004,max(p.x+0.168,-0.14-p.y));
    let folded=max(radius-0.113,abs(leg.y-0.118)-0.034)-0.004;
    let trim=min(length(vec2f(radius-0.115,abs(leg.y-0.118)-0.031))-0.006,
                 length(vec2f(radius-0.093,leg.y-0.033))-0.009);
    if folded<h.x {h=vec2f(folded,4);}
    let gold=min(min(cap,sole),trim);
    if gold<h.x {h=vec2f(gold,2);}
    // A recessed opening under the rolled cuff.
    let shaft=max(radius-0.082,0.067-p.y);
    if -shaft>h.x {h=vec2f(-shaft,11);}
    for(var i=0;i<3;i++){
        let x=-0.113+f32(i)*0.038;
        let y=0.0018-0.0012*f32(2-i);
        let lace = fxRod(vec3f(p.x,p.y+abs(p.z)*abs(p.z)*6.7,abs(p.z)),
                         vec3f(x,y,0),vec3f(x+0.023,y,0.053))-0.0055;
        let stud=length(vec3f(p.x-x-0.023,p.y-y+0.019,abs(p.z)-0.053))-0.008;
        if lace*0.61<h.x {h=vec2f(lace*0.61,4);}
        if stud<h.x {h=vec2f(stud,2);}
    }
    let q=vec3f(leg.x,leg.y+0.034,abs(p.z)-0.097);
    let disk=max(length(q.xy)-0.047,abs(q.z)-0.018)-0.004;
    if disk<h.x {h=vec2f(disk,2);}
    let pupil=length(q.xy)+0.58*abs(q.z-0.018)-0.029;
    if pupil<h.x {h=vec2f(pupil,3);}
    for (var j=0;j<6;j++){
        let k=f32(j);
        let angle=0.22+0.195*k+0.14*beat;
        let uv=fxRotate(-angle)*q.xy;
        let span=0.192+0.029*k;
        let along=uv.x/span;
        let local=vec2f(uv.y+0.026*sin(clamp(along,0.0,1.0)*3.141593),
                        (q.z-uv.x*(0.22+0.11*beat)-k*0.003)*1.75);
        let width=0.028-0.002*k+0.010*along;
        let tip=0.82*(span-uv.x);
        let blade=max(length(local)-min(width,tip),-uv.x);
        let dist=0.48*blade;
        if dist<h.x {h=vec2f(dist,5.0+k);}
    }
    return h;
}

fn wingBoot(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let phase=4.5*time;
    let beat=sin(phase);
    let center=vec3f(-0.035+0.032*cos(phase),0.247+0.047*beat,0.0);
    let rot=fxRotate(0.19+0.20*sin(time*1.1));
    let tilt=fxRotate(-0.12+0.19*cos(phase));
    let a=rot*(ro-center).xz;
    let b=rot*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-center.y),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let mint=vec3f(0.12,0.94,0.74);
    let sun=vec3f(1.0,0.66,0.22);
    var col=fxFloor(ro,rd,mint*0.11,0.34);
    let bounds=boxRange(o,d,vec3f(-0.32,-0.22,-0.29),vec3f(0.41,0.36,0.29));
    var t=bounds.x;
    var limit=10.0;
    for(var i=0;i<117 && t<bounds.y;i++){
        let p=o+d*t;
        let h=bootShape(p,beat);
        if h.x<0.00048 {
            limit=t;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*bootShape(p+e.xyy,beat).x+e.yyx*bootShape(p+e.yyx,beat).x
                    +e.yxy*bootShape(p+e.yxy,beat).x+e.xxx*bootShape(p+e.xxx,beat).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.52,0.81,0.5))));
            let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.4);
            let grain=0.79+0.32*noise3(p*231.0);
            col=vec3f(0.38,0.14,0.073)*(0.44+light)*grain+vec3f(0.24,0.22,0.16)*rim;
            if h.y==2.0 {col=fxBrass(n,d,sun)*grain;}
            if h.y==3.0 {col=mint*(0.76+0.38*light)+0.31*rim;}
            if h.y==4.0 {col=vec3f(0.045,0.36,0.29)*(0.63+light)*grain;}
            if h.y==11 {col=vec3f(0.079,0.041,0.032)*grain*(0.31+0.68*smoothstep(0.110,0.17,p.y));}
            if h.y>4.5 && h.y<10.5 {
                let k=h.y-5.0;
                let uv=fxRotate(-0.22-0.195*k-0.14*beat)*(p.xy-vec2f(0.071,-0.034));
                let f=clamp(uv.x/(0.192+0.029*k),0.0,1.0);
                let axis=abs(uv.y+0.026*sin(3.141593*f));
                let vane=0.90+0.073*sin(310.0*(uv.x-axis*0.67));
                let bright=smoothstep(0.16,0.96,f);
                col=mix(vec3f(0.018,0.32,0.31),vec3f(0.71,1.0,0.95),bright)*(0.55+0.56*light)*vane;
                col+=mint*(0.52*rim+0.35*fxGlow(axis,0.0016));
            }
            break;
        }
        t+=0.93*h.x;
    }
    for(var j=0;j<42;j++){
        let seed=f32(j);
        let f=fract(seed*0.618+time*(1.21+hash21(vec2f(seed,2.7))*0.54));
        let height=hash21(vec2f(seed,7))*0.47;
        let xy=vec2f(-0.35+0.67*f,0.054+height+0.048*f*f);
        let pos=vec3f(xy,0.39*hash21(vec2f(seed,13))-0.195);
        let q=fxTrail(ro,rd,pos,pos-vec3f(0.061+height*0.17,0.012*f,0));
        if q.z<limit && q.x<0.029 {
            col+=mint*fxGlow(q.x,0.0018)*sin(f*3.14159)*(1.0-q.y);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (wingBoot(ro, normalize(rd + diagonal), time)
                + wingBoot(ro, normalize(rd - diagonal), time));
}
