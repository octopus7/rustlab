// Enchanted boots alternate heel strikes and kicks on a two-beat cycle.
fn boot(p: vec3f) -> vec2f {
    let sole=fxBox(p-vec3f(0,0.022,0.033),vec3f(0.069,0.005,0.117))-0.014;
    let shaft=length(p.xz)-0.066-0.061*p.y;
    let leather=max(shaft,abs(p.y-0.182)-0.141);
    let toe=0.55*(length((p-vec3f(0,0.064,0.044))*vec3f(1,1.33,0.65))-0.083);
    let r=length(p.xz);
    let cuff=length(vec2f(r-0.082,abs(p.y-0.304)-0.017))-0.011;
    let band=max(r-0.084,abs(p.y-0.304)-0.017);
    let belt=max(r-0.079,abs(p.y-0.126)-0.019);
    let buckle=fxBox(p-vec3f(0,0.126,0.078),vec3f(0.031,0.017,0.003))-0.004;
    let stud=length(vec3f(abs(p.x)-0.079,p.y-0.128,p.z))-0.021;
    var h=vec2f(min(leather,toe),1);
    if sole<h.x {h=vec2f(sole,2);}
    if min(band,belt)<h.x {h=vec2f(min(band,belt),3);}
    let trim=min(cuff,min(buckle,stud));
    if trim<h.x {h=vec2f(trim,4);}
    h.x=max(h.x,-max(r-0.066,0.238-p.y));
    return h;
}
fn stomp(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let red=vec3f(0.968,0.052,0.019);
    let gold=vec3f(1,0.611,0.138);
    var rgb=fxFloor(ro,rd,red*0.126,0.341);
    var depth=10.0;
    for(var i=0;i<2;i++){
        let k=f32(i);
        let side=2.0*k-1.0;
        let age=fract(time*1.234+0.5*k);
        let kick=pow(max(0.0,sin(3.14159*smoothstep(0.28,1.0,age))),0.72);
        let center=vec3f(side*0.133,0.24*kick,0.064*side+0.091*kick);
        let spin=fxRotate(side*(0.43+0.21*kick));
        let tilt=fxRotate(0.48*kick);
        let q=ro-center;
        let a=vec3f(spin*q.xz,q.y).xzy;
        let b=vec3f(spin*rd.xz,rd.y).xzy;
        let o=vec3f(a.x,tilt*a.yz);
        let d=vec3f(b.x,tilt*b.yz);
        let box=boxRange(o,d,vec3f(-0.105,-0.014,-0.104),vec3f(0.105,0.341,0.178));
        var z=box.x;
        for(var j=0;j<89 && z<min(depth,box.y);j++){
            let p=o+d*z;
            let h=boot(p);
            if h.x<0.0004 {
                let e=vec2f(0.00047,-0.00047);
                let n=normalize(e.xxx*boot(p+e.xxx).x+e.xyy*boot(p+e.xyy).x+e.yxy*boot(p+e.yxy).x+e.yyx*boot(p+e.yyx).x);
                let lit=0.66+0.34*dot(n,normalize(vec3f(-0.51,0.77,0.53)));
                rgb=vec3f(0.51,0.087,0.033)*(0.79+0.36*noise3(p*179.0))*lit;
                if h.y==2.0 {rgb=vec3f(0.087,0.037,0.013)*lit;
                    if abs(p.y-0.027)<0.0032 {rgb=gold*lit;}
                }
                if h.y==3.0 {rgb=vec3f(0.119,0.014,0.021)*lit;}
                if h.y==4.0 {rgb=fxBrass(n,d,gold);}
                if p.y>0.154 && p.y<0.272 && abs(p.x)<0.036 && p.z>0.0 {
                    let lace=abs(fract(19.0*p.y)-0.5)*0.052;
                    if abs(lace-0.62*abs(p.x))<0.0036 {rgb=gold*lit;}
                }
                if p.y>0.234 && length(p.xz)<0.069 {rgb*=0.21;}
                depth=z;
                break;
            }
            z+=0.869*h.x;
        }
    }
    for(var i=0;i<2;i++){
        let k=f32(i);
        let dir=vec3f(0.133,0,0.064)*(2.0*k-1.0);
        let age=fract(time*1.234+0.5*k);
        let y=fxPlane(ro,rd,vec3f(0,1,0),0.005);
        if y>0.0 && y<depth {
            let q=(ro+rd*y-dir).xz;
            let wave=length(q)-0.107-0.379*age;
            let f=fxFold(q,20.0);
            rgb+=exp(-4.16*age)*(red*1.61*fxGlow(wave,0.014)+gold*fxGlow(wave+0.04,0.005));
            rgb+=gold*exp(-4.88*age)*fxGlow(abs(f.y)+abs(wave-0.035)*0.52,0.0091);
        }
        for(var j=0;j<57;j++){
            let w=f32(j);
            let u=min(1.0,age*1.91);
            let d=fxPolar(w*2.4)*(0.082+0.224*u);
            let p=dir+vec3f(d.x,(0.52+0.49*cos(w*2.17))*u*(1.0-u)+0.046,d.y);
            if dot(p-ro,rd)<depth {rgb+=gold*(1.0-u)*fxStar(p-ro,rd,0.0038);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(stomp(ro,normalize(rd+0.23*(du+dv)),time)
             + stomp(ro,normalize(rd-0.23*(du+dv)),time));
}
