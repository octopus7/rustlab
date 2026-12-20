fn atomizer(p: vec3f, squeeze: f32) -> vec2f {
    let z=length(p.xz);
    let sector=fxFold(p.xz,12.0);
    let radi=mix(z,sector.x,0.88);
    let flacon=max(length(vec2f(radi,(p.y-0.199)*1.02))-0.155,0.079-p.y);
    let band=length(vec2f(z-0.099,p.y-0.085))-0.012;
    let base=length(vec2f(max(z-0.099,0.0),p.y-0.071))-0.008;
    let collar=length(vec2f(max(z-0.065,0.0),p.y-0.345))-0.013;
    let neck=length(vec2f(z,max(0.0,abs(p.y-0.378)-0.031)))-0.034;
    let filigree=length(vec2f(z-0.036,p.y-0.385))-0.007;
    let crown=length(vec2f(max(z-0.041,0.0),p.y-0.445))-0.016;
    let stem=fxRod(p,vec3f(-0.087,0.421,0),vec3f(0.16,0.421,0))-0.014;
    let nozzle=fxRod(p,vec3f(-0.095,0.421,0),vec3f(-0.085,0.421,0))-0.022;
    let arch=p.xy-vec2f(0.156,0.363);
    let hose=max(length(vec2f(length(arch)-0.058,p.z))-0.009,max(-arch.x,-arch.y));
    let tip=fxRod(p,vec3f(0.214,0.33,0),vec3f(0.214,0.366,0))-0.011;
    let cuff=fxRod(p,vec3f(0.214,0.323,0),vec3f(0.214,0.339,0))-0.02;
    let rose=min(min(min(band,base),min(collar,neck)),min(min(filigree,crown),min(stem,nozzle)));
    let brass=min(rose,min(hose,min(tip,cuff)));
    let q=p-vec3f(0.214,0.275+0.012*squeeze,0);
    let bulb=length(vec3f(q.x*1.11,q.y*(0.75+0.28*squeeze),q.z*1.19))-0.049;
    let lower=length(vec2f(length(q.xz),q.y+(0.067-0.018*squeeze)))-0.011;
    let metal=min(lower,brass);
    var result=select(vec2f(flacon,0),vec2f(metal,1),metal<flacon);
    if bulb<result.x {result=vec2f(bulb,2);}
    return result;
}

fn fragrance(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let squeeze=pow(0.5+0.5*cos(3.27*t-0.38),2.0);
    let o=ro-vec3f(0.083,0.023+0.011*cos(t*2.18),0.0);
    let aqua=vec3f(0.26,0.57,1.0);
    let violet=vec3f(0.65,0.169,0.93);
    let gold=vec3f(0.97,0.58,0.22);
    var c=fxFloor(ro,rd,violet*0.13,0.29);
    let limits=boxRange(o,rd,vec3f(-0.17,0.052,-0.17),vec3f(0.27,0.472,0.17));
    var depth=limits.x;
    var cut=5.0;
    for(var i=0;i<88 && depth<limits.y;i++) {
        let p=o+rd*depth;
        let h=atomizer(p,squeeze);
        if h.x<0.00032 {
            cut=depth;
            let e=vec2f(0.00075,-0.00075);
            let n=normalize(e.xyy*atomizer(p+e.xyy,squeeze).x+e.yyx*atomizer(p+e.yyx,squeeze).x
                            +e.yxy*atomizer(p+e.yxy,squeeze).x+e.xxx*atomizer(p+e.xxx,squeeze).x);
            let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),1.37);
            if h.y<0.5 {
                let a=atan2(p.z,p.x);
                let y=p.y-0.208+0.006*sin(t*4.5+4.1*p.x);
                let tint=mix(violet,aqua,smoothstep(0.086,0.235,p.y));
                let lace=fxGlow(0.159+0.033*abs(cos(6.0*a))-p.y,0.0023);
                let gem=fxGlow(length(vec2f(p.y-0.145,0.020*sin(6.0*a)))-0.009,0.0026);
                c=fxBrass(n,rd,tint)*0.38+tint*(0.49*rim+0.092);
                c+=violet*(1.0-smoothstep(-0.004,0.0,y))*(0.21+0.31*noise3(p*19.0-t));
                c+=vec3f(0.69,0.71,0.95)*(0.36*fxGlow(y,0.003)+0.45*rim);
                let scallop=fxGlow(p.y-0.307-0.024*abs(sin(6.0*a)),0.0017);
                let stud=length(vec2f(p.y-0.289,0.019*sin(6.0*a)));
                c+=gold*(lace+gem+scallop+fxGlow(stud,0.005))*0.79;
                let ray=reflect(rd,n);
                c+=vec3f(0.72,0.84,1.0)*exp(-59.0*abs(ray.y-0.39))*0.58;
                c+=vec3f(0.38,0.41,0.53)*pow(max(0.0,dot(ray,normalize(vec3f(-0.7,0.55,0.41)))),13.0);
            } else if h.y<1.5 {
                c=fxBrass(n,rd,gold);
            } else {
                let fibre=sin(p.y*840.0+sin(p.x*154.0))*0.07;
                c=vec3f(0.29,0.048,0.26)*(0.3+max(0.0,dot(n,vec3f(0.4,0.81,0.43)))+fibre)+rim*vec3f(0.41,0.1,0.25);
            }
            break;
        }
        depth+=h.x*0.77;
    }
    let spout=vec3f(-0.115,0.421,0);
    let clip=boxRange(o,rd,vec3f(-0.525,0.21,-0.19),vec3f(-0.115,0.72,0.19));
    let ds=(min(clip.y,cut)-clip.x)/31.0;
    if ds>0.0 {
        for(var i=0;i<31;i++){
            let q=o+rd*(clip.x+(f32(i)+0.5)*ds)-spout;
            let u=-q.x*2.48;
            let h=q.yz-vec2f(0.177*u*u,0.031*sin(6.8*u+t*3.7)*u);
            let r=0.006+0.129*u;
            let w=dot(h,h)/(r*r);
            if w<4.8 {
                let cloud=fbm3(q*21.0+vec3f(5.1*t,-2.31*t,0));
                let k=exp(-w*1.31)*(1.0-smoothstep(0.39,1.0,u));
                let pulse=0.51+0.31*cos(t*3.27-u*5.36);
                c+=mix(violet,vec3f(1.0,0.54,0.67),u)*ds/r*k*pulse*cloud*1.81;
            }
        }
    }
    for(var j=0;j<66;j++){
        let f=f32(j);
        let seed=hash21(vec2f(13.76*f,2.2));
        let a=fract(t*(0.39+0.27*seed)+f*0.618);
        let l=fxPolar(f*2.4+a*3.0)*a*(0.03+0.126*seed);
        let q=spout+vec3f(-0.354*a,l.x+0.155*a*a,l.y);
        let delta=q-o;
        if dot(delta,rd)>cut {continue;}
        let glow=sin(3.14159*a);
        if j%5==0 {
            let rot=fxRotate(f+t*2.8);
            let normal=vec3f(0.62*cos(f+t),0.42*sin(f+2.0*t),0.70);
            let h=fxPlane(-delta,rd,normal,0.0);
            if h<0.0 {continue;}
            let b=rd*h-delta;
            let uv=rot*vec2f(dot(b,normalize(cross(normal,vec3f(0,1,0)))),b.y);
            let v=fxFold(uv,5.0);
            let size=(0.019+0.022*seed)*a;
            let petal=length(vec2f(v.x-size*0.61,v.y*1.89))-size*0.53;
            c+=vec3f(1.0,0.71,0.84)*(1.0-smoothstep(-0.0006,0.0009,petal))*glow;
            c+=gold*fxGlow(length(uv),0.0041)*glow;
        } else {
            c+=mix(gold,aqua,seed)*fxStar(delta,rd,0.0018)*glow;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.232;
    return 0.5*(fragrance(ro,normalize(rd+delta),time)+fragrance(ro,normalize(rd-delta),time));
}
