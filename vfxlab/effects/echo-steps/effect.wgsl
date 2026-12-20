// Alternating footsteps across six floating tiles. The board rocks as
// a whole, while each pad drops and springs back independently.
fn cadence(k: f32, tempo: f32) -> f32 {
    // Steps alternate between opposite sides of the court.
    let order=array<f32,6>(0,4,2,1,5,3);
    return 6.0*fract((tempo-order[i32(k)])/6.0);
}

fn hexagon(p: vec2f) -> f32 {
    return max(abs(p.x),dot(abs(p),vec2f(0.5,0.8660254)));
}

fn stepShape(p: vec2f, side: f32) -> f32 {
    let q=fxRotate(0.23*side)*(p*vec2f(side,1.0));
    let heel=length((q-vec2f(0.005,-0.046))*vec2f(0.86,1.0))-0.021;
    let sole=length((q-vec2f(-0.004,0.027))*vec2f(1.0,0.69))-0.029;
    let arch=length((q-vec2f(0.010,0.003))*vec2f(1.0,0.62))-0.018;
    let cut=abs(q.y-0.046-abs(q.x)*0.31)-0.0025;
    return min(heel,max(-cut,min(sole,arch)));
}

fn pad(p: vec3f, tempo: f32) -> vec3f {
    let sector=fxFold(p.xz,6.0);
    let age=cadence(sector.z,tempo);
    let onset=exp(-age*2.44);
    let drop=0.043*onset*sin(6.93*age);
    let q=sector.xy-vec2f(0.23,0.0);
    let y=p.y+drop;
    let h=hexagon(q);
    let slab=max(h-0.093,abs(y)-0.029)-0.004;
    let trim=max(h-0.099,abs(y+0.016)-0.003);
    var s=vec3f(slab,1,sector.z);
    if trim<s.x {s=vec3f(trim,2,sector.z);}
    let stamping=stepShape(q.yx,select(1.0,-1.0,sector.z>2.5));
    let shoe=max(stamping*0.64,abs(y-0.032)-0.004);
    if shoe<s.x {s=vec3f(shoe,3,sector.z);}
    return s;
}

fn court(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tempo=time*2.37;
    let spin=fxRotate(-time*0.29);
    let tilt=fxRotate(-0.69-0.13*cos(time*1.3));
    let view=ro-fxCenter;
    let a=tilt*view.yz;
    let b=tilt*rd.yz;
    let u=spin*vec2f(view.x,a.y);
    let v=spin*vec2f(rd.x,b.y);
    let o=vec3f(u.x,a.x,u.y);
    let d=vec3f(v.x,b.x,v.y);
    let mint=vec3f(0.051,0.93,0.86);
    let pink=vec3f(1.0,0.14,0.43);
    let brass=vec3f(1.0,0.62,0.18);
    var col=fxFloor(ro,rd,vec3f(0.064,0.041,0.117),0.35);
    let bounds=boxRange(o,d,vec3f(-0.373,-0.09,-0.373),vec3f(0.373,0.090,0.373));
    var t=bounds.x;
    var depth=9.0;
    for(var k=0;k<79 && t<bounds.y;k++){
        let p=o+d*t;
        let s=pad(p,tempo);
        if s.x<0.00044 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*pad(p+e.xyy,tempo).x+e.yyx*pad(p+e.yyx,tempo).x
                    +e.yxy*pad(p+e.yxy,tempo).x+e.xxx*pad(p+e.xxx,tempo).x);
            let age=cadence(s.z,tempo);
            let tint=select(mint,pink,s.z>2.5);
            let flash=exp(-age*1.42);
            let q=fxFold(p.xz,6.0).xy-vec2f(0.23,0);
            let trim=abs(hexagon(q)-0.084);
            let crest=fxFold(q,6.0);
            let pin=length(crest.xy-vec2f(0.081,0.0));
            col=fxBrass(n,d,vec3f(0.093,0.097,0.167))*0.71+tint*flash*0.27;
            col+=tint*(0.44+flash)*fxGlow(trim,0.0021);
            col+=brass*0.77*fxGlow(pin,0.0039);
            if n.y< -0.61 {
                let arch=abs(abs(q.x)-0.36*q.y-0.022);
                col+=tint*fxGlow(arch,0.0025)*(1.0-smoothstep(0.045,0.054,length(q)));
            }
            if s.y>1.5 {col=fxBrass(n,d,brass);}
            if s.y>2.5 {col=tint*(0.59+flash)+0.18*fxBrass(n,d,brass);}
            depth=t;
            break;
        }
        t+=s.x*0.8;
    }
    for(var i=0;i<6;i++){
        let k=f32(i);
        let age=cadence(k,tempo);
        let dir=fxPolar(k*fxTau/6.0);
        let base=vec3f(dir.x,0,dir.y)*0.23;
        let tint=select(mint,pink,k>2.5);
        let rise=age*0.073;
        let z=fxPlane(o,d,vec3f(0,1,0),0.053+rise);
        if age<1.72 && z>0.0 && z<depth {
            let q=(o+d*z-base).xz;
            let radius=0.064+0.089*age;
            col+=tint*fxGlow(length(q)-radius,0.0039)*exp(-1.62*age);
        }
        if age<1.48 {
            for(var j=0;j<18;j++){
                let f=f32(j);
                let bias=hash21(vec2f(f,k));
                let offset=fxPolar(f*2.4)*(0.021+0.066*age);
                let point=base+vec3f(offset.x,0.038+age*(1.48-age)*(0.17+0.25*bias),offset.y);
                if dot(point-o,d)<depth {
                    col+=mix(tint,brass,bias)*fxStar(point-o,d,0.0028)*(1.0-age/1.48);
                }
            }
        }
    }
    // A bleached gold sphere lands on the currently sounding key, then
    // traces a continuous arc to the next tile along the waltz sequence.
    let next=array<f32,6>(0,3,2,5,1,4);
    let n=i32(floor(fract(tempo/6.0)*6.0));
    let h=fract(tempo);
    let a0=fxPolar(next[n]*fxTau/6.0)*0.23;
    let a1=fxPolar(next[(n+1)%6]*fxTau/6.0)*0.23;
    let horizontal=mix(a0,a1,h);
    let p=vec3f(horizontal.x,0.063+0.706*h*(1.0-h),horizontal.y);
    let sphere=fxBall(o-p,d,0.027);
    if sphere.x<sphere.y && sphere.x<depth {
        let normal=normalize(o-p+d*sphere.x);
        col=fxBrass(normal,d,brass)+brass*0.41;
        depth=sphere.x;
    }
    let pos=p-o;
    if dot(pos,d)<depth+0.038 {col+=brass*fxGlow(fxRay(pos,d),0.031)*0.67;}
    var previous=vec3f(0);
    var influence=0.0;
    for(var j=0;j<=24;j++){
        let u=f32(j)/24.0;
        let path=mix(a0,a1,u);
        let q=vec3f(path.x,0.063+0.706*u*(1.0-u),path.y);
        if j>0 {
            let segment=fxTrail(o,d,previous,q);
            if segment.z<depth {influence=max(influence,fxGlow(segment.x,0.0026));}
        }
        previous=q;
    }
    col+=brass*influence*sin(h*3.14159)*0.74;
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(court(ro,normalize(rd+0.23*(du+dv)),time)
             + court(ro,normalize(rd-0.23*(du+dv)),time));
}
