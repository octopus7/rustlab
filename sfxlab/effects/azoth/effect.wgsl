fn signOfMercury(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let ring=length(vec2f(length(p.xy)-0.117,p.z))-0.014;
    let crescent=max(length(vec2f(length(p.xy-vec2f(0,0.241))-0.113,p.z))-0.014,p.y-0.242);
    let stem=fxRod(p,vec3f(0,-0.114,0),vec3f(0,-0.278,0))-0.014;
    let crossbar=fxRod(p,vec3f(-0.086,-0.196,0),vec3f(0.086,-0.196,0))-0.013;
    let jewel=length(p+vec3f(0,0.278,0))-0.027;
    let terminal=length(q-vec3f(0.113,0.235,0))-0.019;
    let hinge=length(vec3f(q.x-0.119,p.y*0.51,p.z-0.008))-0.031;
    let metal=min(hinge,min(min(ring,crescent),min(min(terminal,jewel),min(stem,crossbar))));
    let flap=0.41*sin(t*3.43);
    let wing=fxRotate(flap)*(q.xz-vec2f(0.103,0));
    var feathers=1.0;
    for(var j=0;j<6;j++){
        let u=f32(j)/5.0;
        let a=vec3f(0.024,0.051-0.098*u,0.004);
        let b=vec3f(0.261-0.119*u,0.151-0.312*u,-0.041+0.076*u);
        let v=vec3f(wing.x,q.y,wing.y);
        let h=clamp(dot(v-a,b-a)/dot(b-a,b-a),0.0,1.0);
        let local=v-mix(a,b,h)-vec3f(0,-0.021*sin(3.14*h),0);
        let plume=length(local*vec3f(1,1,1.72))-0.028+0.026*h*h;
        feathers=min(feathers,plume);
    }
    let crystal=length(p*vec3f(1.0,0.82,1.0))-0.072-0.006*cos(t*4.13);
    var best=select(vec2f(metal,0),vec2f(feathers,1),feathers<metal);
    if crystal<best.x {best=vec2f(crystal,2);}
    return best;
}

fn quintessence(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.39*cos(t*1.22-0.84));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.329-0.017*cos(2.73*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(0.978,0.641,0.173);
    let pale=vec3f(0.76,0.87,1.0);
    let jade=vec3f(0.06,0.877,0.746);
    let inks=array<vec3f,4>(vec3f(0.408,0.227,0.82),pale,gold,vec3f(0.98,0.071,0.164));
    var c=fxFloor(ro,rd,jade*0.14,0.35);
    let box=boxRange(o,d,vec3f(-0.401,-0.326,-0.228),vec3f(0.401,0.276,0.228));
    var cut=6.0;
    var depth=box.x;
    for(var i=0;i<112 && depth<box.y;i++){
        let p=o+d*depth;
        let h=signOfMercury(p,t);
        if h.x<0.00033 {
            cut=depth;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*signOfMercury(p+e.xyy,t).x+e.yyx*signOfMercury(p+e.yyx,t).x
                            +e.yxy*signOfMercury(p+e.yxy,t).x+e.xxx*signOfMercury(p+e.xxx,t).x);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),1.87);
            if h.y<0.5 {c=fxBrass(n,d,gold)+gold*0.134;}
            else if h.y<1.5 {
                let stripe=smoothstep(0.05,0.31,abs(p.x));
                c=fxBrass(n,d,pale)*0.41+mix(pale,jade,stripe)*(0.43+0.52*edge);
            } else {
                let noise=fbm3(p*29.41-t*0.61);
                c=fxBrass(n,d,jade)*0.61+jade*(0.12+0.47*noise+0.33*edge);
            }
            break;
        }
        depth+=h.x*0.486;
    }
    for(var j=0;j<4;j++){
        let f=f32(j);
        let colour=inks[j];
        for(var k=0;k<18;k++){
            let age=fract(f32(k)/18.0+t*0.427);
            let side=fxPolar(f*1.57079+age*3.7-t*0.61)*(0.32-0.29*age);
            let q=vec3f(side.x,-0.286*(1.0-age),side.y);
            let delta=q-o;
            if dot(delta,d)>cut {continue;}
            c+=colour*fxStar(delta,d,0.00131+0.00162*sin(3.14*age))*sin(3.14159*age);
        }
    }
    c+=jade*fxGlow(fxRay(-o,d),0.083)*0.36+pale*fxStar(-o,d,0.009)*0.81;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.224;
    return 0.5*(quintessence(ro,normalize(rd+delta),time)+quintessence(ro,normalize(rd-delta),time));
}
