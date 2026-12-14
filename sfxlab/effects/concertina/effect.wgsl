// Folding bellows push a pair of gold sound rings out of the end boards.
fn squeezebox(p: vec3f, span: f32, time: f32) -> vec2f {
    let x=abs(p.x);
    let f=fxFold(p.yz,6.0);
    let r=f.x;
    let board=max(abs(x-span-0.034)-0.031,r-0.175)-0.006;
    let corner=length(vec2f(abs(x-span-0.034)-0.028,r-0.181))-0.007;
    let flute=abs(fract(7.0*p.x/span+0.5)-0.5);
    let fold=0.36*max(x-span,r-0.153+0.045*flute);
    let strap=fxBox(vec3f(x-span-0.127,p.y,p.z),vec3f(0.012,0.101,0.022))-0.009;
    let tie=fxBox(vec3f(x-span-0.094,abs(p.y)-0.098,p.z),vec3f(0.036,0.012,0.023))-0.007;
    let handle=min(strap,tie);
    var h=vec2f(board,1);
    if fold<h.x {h=vec2f(fold,2);}
    if corner<h.x {h=vec2f(corner,3);}
    if handle<h.x {h=vec2f(handle,4);}
    let socket=vec2f(abs(p.z)-0.098,p.y);
    let row=clamp(round(socket.y/0.041),-2.0,2.0);
    let accent=0.007*cos(5.41*row+8.81*time+sign(p.z));
    let button=max(abs(x-span-0.074-accent)-0.007,length(socket-vec2f(0,0.041*row))-0.014);
    let cap=length(vec3f(x-span-0.111,abs(p.y)-0.091,p.z))-0.018;
    if button<h.x {h=vec2f(button,5);}
    if cap<h.x {h=vec2f(cap,3);}
    return h;
}

fn ballad(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let beat=time*0.886+0.087;
    let span=0.153+0.062*cos(fxTau*beat);
    let az=fxRotate(0.83+0.27*sin(1.93*time));
    let roll=fxRotate(-0.19+0.12*sin(time*3.21));
    let q=(ro-vec3f(0,0.309+0.036*cos(2.94*time),0))/0.882;
    let a=vec3f(az*q.xz,q.y).xzy;
    let b=vec3f(az*rd.xz,rd.y).xzy;
    let o=vec3f(roll*a.xy,a.z);
    let d=vec3f(roll*b.xy,b.z);
    let gold=vec3f(1.0,0.653,0.204);
    let red=vec3f(0.73,0.045,0.062);
    let leather=vec3f(0.104,0.03,0.013);
    var rgb=fxFloor(ro,rd,red*0.23,0.355);
    let box=boxRange(o,d,vec3f(-span-0.159,-0.225,-0.225),vec3f(span+0.159,0.225,0.225));
    var z=box.x;
    var depth=10.0;
    for(var i=0;i<137 && z<box.y;i++){
        let p=o+d*z;
        let h=squeezebox(p,span,time);
        if h.x<0.00035 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xxx*squeezebox(p+e.xxx,span,time).x+e.xyy*squeezebox(p+e.xyy,span,time).x+
                e.yxy*squeezebox(p+e.yxy,span,time).x+e.yyx*squeezebox(p+e.yyx,span,time).x);
            let lit=0.58+0.42*dot(n,normalize(vec3f(-0.32,0.64,0.86)));
            let grain=0.79+0.39*noise3(p*vec3f(126,31,227));
            rgb=vec3f(0.304,0.096,0.034)*grain*lit;
            if h.y==1.0 {
                let f=fxFold(p.yz,6.0);
                let thread=abs(abs(f.y)+0.91*abs(f.x-0.127)-0.029);
                if thread<0.004 || abs(f.x-0.16)<0.004 {rgb=gold*lit;}
            }
            if h.y==2.0 {
                let fold=abs(fract(7.0*p.x/span+0.5)-0.5);
                let piping=smoothstep(0.076,0.103,fold);
                rgb=mix(gold*lit,red*(1.1-1.18*fold)*lit,piping);
            }
            if h.y==3.0 {rgb=fxBrass(n,d,gold);}
            if h.y==4.0 {rgb=leather*grain*lit;}
            if h.y==5.0 {rgb=vec3f(1,0.854,0.703)*lit;}
            depth=z;
            break;
        }
        z+=h.x*0.927;
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==1);
        for(var k=0;k<3;k++){
            let u=fract(beat+f32(k)/3.0);
            let x=side*(span+0.081+0.142*u);
            let t=fxPlane(o,d,vec3f(1,0,0),x);
            if t>0.0 && t<depth {
                let p=o+t*d;
                let f=fxFold(fxRotate(time*1.5*side)*p.yz,6.0);
                let r=0.153+0.081*u;
                rgb+=mix(gold,red,u)*(1.0-u)*(0.26+0.74*u)*fxGlow(f.x-r,0.0056);
            }
        }
        for(var k=0;k<31;k++){
            let i=f32(k);
            let u=fract(beat+i*0.61803);
            let dir=fxPolar(i*3.81+time*1.39*side);
            let p=vec3f(side*(span+0.086+0.135*u),dir*(0.142+0.124*u));
            if dot(p-o,d)<depth {rgb+=gold*(1.0-u)*fxStar(p-o,d,0.0049);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(ballad(ro,normalize(rd+0.23*(du+dv)),time)
             + ballad(ro,normalize(rd-0.23*(du+dv)),time));
}
