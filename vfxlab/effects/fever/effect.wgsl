fn feverShape(p: vec3f,t: f32) -> vec2f {
    let bulb=length(p-vec3f(0,-0.166,0))-0.092;
    let tube=fxRod(p,vec3f(0,-0.133,0),vec3f(0,0.238,0))-0.046;
    let frame=min(bulb,tube);
    let height=0.103+0.126*sin(3.31*t);
    let line=fxRod(p,vec3f(0,-0.143,0.034),vec3f(0,height,0.034))-0.026;
    let pool=length(p-vec3f(0,-0.166,0.055))-0.067;
    let mercury=min(line,pool);
    let j=clamp(round((p.y+0.043)/0.036),0.0,7.0);
    let tick=fxBox(p-vec3f(0.061,j*0.036-0.043,0),vec3f(0.038-0.014*(j%2.0),0.004,0.007));
    let stud=length(p-vec3f(0,0.255,0))-0.041;
    var hit=vec2f(frame,0);
    if mercury<hit.x {hit=vec2f(mercury,1);}
    if min(tick,stud)<hit.x {hit=vec2f(min(tick,stud),2);}
    return hit;
}

fn feverRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let heat=0.5+0.5*sin(t*3.31);
    let spin=fxRotate(0.43*sin(t*1.98+0.31));
    let tilt=fxRotate(0.336+0.143*sin(t*3.31));
    let o=ro0-vec3f(0,0.307,0);
    let a=vec3f(spin*o.xz,o.y).xzy;
    let b=vec3f(spin*rd0.xz,rd0.y).xzy;
    let ro=vec3f(tilt*a.xy,a.z);
    let rd=vec3f(tilt*b.xy,b.z);
    let red=vec3f(1.17,0.058,0.039);
    let aqua=vec3f(0.237,0.714,1.121);
    var rgb=fxFloor(ro0,rd0,red*(0.116+0.092*heat),0.257);
    var block=8.0;
    let range=boxRange(ro,rd,vec3f(-0.128,-0.281,-0.126),vec3f(0.134,0.31,0.138));
    var d=range.x;
    for(var i=0;i<79;i++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let hit=feverShape(p,t);
        if hit.x<0.00046 {
            let e=vec2f(0.00056,0);
            let n=normalize(vec3f(feverShape(p+e.xyy,t).x,feverShape(p+e.yxy,t).x,feverShape(p+e.yyx,t).x)-hit.x);
            rgb=fxBrass(n,rd,vec3f(1.24,0.691,0.168));
            if hit.y==1.0 {rgb=red*(0.48+0.38*heat)+0.51*fxBrass(n,rd,red);}
            if hit.y==1.0 {rgb+=vec3f(0.786,0.459,0.078)*fxGlow(p.y-0.103-0.126*sin(3.31*t),0.0043);}
            if hit.y==2.0 {rgb=fxBrass(n,rd,vec3f(0.991,0.846,0.581));}
            block=d;
            break;
        }
        d+=hit.x*0.86;
    }
    for(var i=0;i<8;i++){
        let f=f32(i);
        let u=fract(t*0.589+f*0.287);
        let pos=vec3f(fxPolar(f*2.4+t*0.78)*(0.126+0.047*cos(f)),0.193-0.416*u*u).xzy;
        let r=0.018*sin(u*3.14159);
        let bead=fxBall(ro-pos,rd,r);
        if bead.x<bead.y && bead.x<block {
            let n=normalize(ro+rd*bead.x-pos);
            rgb=fxBrass(n,rd,aqua)+aqua*0.32;
            block=bead.x;
        }
    }
    for(var i=0;i<4;i++){
        let f=f32(i);
        let side=select(-1.0,1.0,i%2==0);
        let z=0.074*cos(f*2.41);
        let x=side*(0.156+0.031*f);
        var prev=vec3f(x+0.027*sin(-5.71*t+f),-0.171,z+0.029);
        var light=0.0;
        for(var j=1;j<=26;j++){
            let v=f32(j)/26.0;
            let pos=vec3f(x+0.027*sin(13.71*v-5.71*t+f),-0.171+0.411*v,z+0.029*cos(9.4*v));
            let ray=fxTrail(o,rd0,prev,pos);
            if ray.z<block {light=max(light,fxGlow(ray.x,0.0048)*sin(3.14*v));}
            prev=pos;
        }
        rgb+=red*light*(0.21+0.79*heat);
    }
    for(var i=0;i<17;i++){
        let f=f32(i);
        let u=fract(0.713*t+hash21(vec2f(f,17.83)));
        let pos=vec3f(fxPolar(f*2.4+0.39*t)*(0.186+0.048*cos(f)),0.273-0.488*u).xzy;
        if dot(pos-ro,rd)<block {rgb+=aqua*fxStar(pos-ro,rd,0.00231)*sin(u*3.14159);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (feverRay(ro, normalize(rd + diagonal), time)
                + feverRay(ro, normalize(rd - diagonal), time));
}
