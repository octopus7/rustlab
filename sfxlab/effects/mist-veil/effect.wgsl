// Cloth is a thin hollow shell. Shape and dissolution travel in separate
// coordinate systems so the embroidery stays attached to the fluttering hem.
fn cloakSpace(p: vec3f,time: f32) -> vec3f {
    let f=1.0-smoothstep(-0.25,0.11,p.y);
    return p+f*vec3f(0.038*sin(4.7*p.x+9.0*p.y-time*2.2),0.0,
                     0.04*cos(-time*2.4+11.0*p.y)-0.029*sin(time*1.2+8.0*p.x));
}

fn cloak(p: vec3f,time: f32) -> vec2f {
    let q=cloakSpace(p,time);
    let a=atan2(q.z,q.x);
    let f=1.0-smoothstep(-0.28,-0.01,q.y);
    let pleat=0.018*(0.41+f)*sin(11.0*a+q.y*4.5);
    let r=length(q.xz);
    let profile=0.094-0.41*q.y+0.047*sin(clamp(-q.y*18.0,0.0,3.14159));
    let hem=q.y+0.238+0.064*sin(a*5.0)+0.034*sin(a*8.0)+0.091*f*cos(a-1.57);
    let coat=max(abs(r+pleat-profile)-0.009,max(-hem,q.y+0.012));
    let crown=vec3f(q.x*1.03,max(0.0,(q.y-0.145)*0.85),q.z-0.009);
    let bowl=length(crown)-0.141+0.24*min(0.0,q.y-0.145)
            +0.008*cos(7.0*a+q.y*12.0)*smoothstep(0.02,0.14,r);
    let slit=q.z-0.075-0.034*smoothstep(0.05,0.19,q.y)+0.15*abs(q.x);
    let hood=max(abs(bowl)-0.010,max(slit,-q.y-0.007));
    let edge=max(abs(bowl)-0.013,max(abs(slit)-0.008,-q.y-0.01));
    let neck=length(vec2f(r-0.145,q.y+0.009+0.22*q.z))-0.025;
    let lining=max(length(vec3f(q.x,0.83*(q.y-0.112),q.z))-0.135,slit+0.016);
    let face=vec3f(abs(q.x)-0.048,q.y-0.125-(abs(q.x)-0.048)*0.34,q.z-0.078);
    let eye=length(face*vec3f(0.23,1.0,0.65))-0.008;
    var h=vec2f(min(min(coat,hood),neck)*0.48,1.0);
    if lining<h.x {h=vec2f(lining,2);}
    if edge*0.5<h.x {h=vec2f(edge*0.5,3);}
    if eye<h.x {h=vec2f(eye,4);}
    let clasp=dot(abs(q-vec3f(0,-0.039,0.164)),vec3f(0.61,0.44,0.65))-0.021;
    if clasp<h.x {h=vec2f(clasp,5);}
    return h;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let rot=fxRotate(0.49*cos(time*0.99)+0.1);
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y-0.337-0.018*sin(time*2.6),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let cyan=vec3f(0.08,0.90,0.97);
    let azure=vec3f(0.14,0.39,0.97);
    let wave=-0.128+0.142*sin(time*1.82);
    let bounds=fxBall(o,d,0.54);
    var t=bounds.x;
    var stop=4.0;
    var color=fxFloor(ro,rd,azure*0.15,0.30);
    var aura=0.0;
    for(var i=0;i<125 && t<bounds.y;i++){
        let p=o+d*t;
        let h=cloak(p,time);
        if h.x<0.00059 {
            let q=cloakSpace(p,time);
            let fade=p.y-wave+0.23*(fbm3(p*13.2-vec3f(0,time*0.73,0))-0.5);
            if fade<0.0 { t+=max(0.004,-fade*0.24); continue; }
            stop=t;
            let e=vec2f(0.00077,-0.00077);
            let n=normalize(e.xyy*cloak(p+e.xyy,time).x+e.yyx*cloak(p+e.yyx,time).x
                +e.yxy*cloak(p+e.yxy,time).x+e.xxx*cloak(p+e.xxx,time).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.5,0.7,0.6))));
            let rim=pow(1.0-clamp(dot(-d,n),0.0,1.0),2.4);
            let weave=0.78+0.24*noise3(q*210.0);
            color=vec3f(0.123,0.165,0.31)*(0.36+light)*weave+azure*0.32*rim;
            if h.y==2 {color=vec3f(0.007,0.013,0.041);}
            if h.y==3 {
                let engraving = abs(abs(q.x)+abs(q.y-0.239)*0.5-0.027);
                color=fxBrass(n,d,vec3f(0.52,0.73,0.98));
                color+=cyan*fxGlow(engraving,0.0019);
            }
            if h.y==4 {color=cyan+0.36;}
            if h.y==5 {color=fxBrass(n,d,cyan)+cyan*0.54;}
            color+=cyan*fxGlow(fade,0.009)*0.98;
            break;
        }
        let step=h.x*0.79;
        aura+=exp(-58.0*h.x)*step*smoothstep(-0.071,0.06,p.y-wave);
        t+=step;
    }
    color+=azure*aura*1.47;
    for(var j=0;j<2;j++){
        let eye=vec3f(select(-0.048,0.048,j==0),0.125,0.081)-o;
        let lit=smoothstep(-0.043,0.012,stop-dot(eye,d));
        color+=cyan*fxGlow(fxRay(eye,d),0.023)*lit*0.51;
    }
    // Integration through a blue, curling volume follows the dissolving front.
    let path=min(bounds.y,stop)-bounds.x;
    if path>0.0 {
        let stride=path/48.0;
        for (var n=0;n<48;n++) {
            let p=o+d*(bounds.x+(f32(n)+0.5)*stride);
            let height=p.y-wave;
            let dist=length(p.xz);
            let body=(1.0-smoothstep(0.18,0.42,dist))*(1.0-smoothstep(0.04,0.28,abs(height)));
            if body>0.0 {
                let uv=vec3f(fxRotate(height*4.0-time*0.36)*p.xz,p.y-time*0.10);
                let vapour=fbm3(uv*8.4+vec3f(0,noise3(uv*6.1),0));
                color+=mix(azure,cyan,vapour)*smoothstep(0.48,0.86,vapour)*body*stride*3.6;
            }
        }
    }
    for (var j=0;j<73;j++){
        let f=f32(j);
        let age=fract(time*0.53+f*0.618);
        let seed=hash21(vec2f(7.0,f));
        let pos=fxPolar(f*2.38+age)*(0.16+age*0.20+0.074*(seed-0.5));
        let delta=vec3f(pos.x,wave+age*0.21+0.18*(seed-0.5)-0.06,pos.y)-o;
        if dot(delta,d)<stop {color+=cyan*fxGlow(fxRay(delta,d),0.0024)*sin(age*3.14159);}
    }
    return color;
}
