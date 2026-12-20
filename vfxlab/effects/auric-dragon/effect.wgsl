fn taper(p: vec3f,a: vec3f,b: vec3f,r: f32,w: f32) -> f32 {
    let v=b-a;
    let u=clamp(dot(p-a,v)/dot(v,v),0.0,1.0);
    return length(p-a-v*u)-mix(r,w,u);
}

fn dragon(p: vec3f) -> vec2f {
    let angle=atan2(p.z,p.x);
    let k=round(((p.y-0.368)*31.2-angle+3.14159)/fxTau);
    let u=clamp((angle+k*fxTau-3.14159)/31.2+0.368,0.086,0.368);
    let a=(u-0.368)*31.2+3.14159;
    let w=0.218-u*0.187;
    let coil=vec3f(cos(a)*w,u,sin(a)*w);
    let coilD=length((p-coil)*vec3f(1,0.973,1))-mix(0.018,0.062,smoothstep(0.087,0.24,u));
    let neck=taper(p,vec3f(-0.149,0.368,0),vec3f(-0.101,0.457,-0.061),0.061,0.066);
    let throat=taper(p,vec3f(-0.101,0.457,-0.061),vec3f(0,0.477,-0.018),0.065,0.092);
    let q=vec3f(abs(p.x),p.y-0.486,p.z);
    let cheek=length(q*vec3f(0.834,1,0.97))-0.085;
    let muzzle=length((q-vec3f(0,-0.013,0.091))*vec3f(0.81,1.09,0.78))-0.053;
    let nose=length(q-vec3f(0.024,-0.004,0.149))-0.021;
    let eye=length(q-vec3f(0.057,0.026,0.057))-0.021;
    let brow=taper(q,vec3f(0.021,0.041,0.073),vec3f(0.101,0.071,-0.016),0.018,0.012);
    let horn=taper(q,vec3f(0.054,0.044,-0.031),vec3f(0.119,0.142,-0.102),0.024,0.007);
    let twig=taper(q,vec3f(0.082,0.086,-0.062),vec3f(0.151,0.094,-0.036),0.013,0.004);
    let mane=taper(q,vec3f(0.079,0.016,-0.007),vec3f(0.151,0.046,-0.081),0.029,0.004);
    let jaw=taper(q,vec3f(0.016,-0.056,0.092),vec3f(0.017,-0.092,0.077),0.023,0.005);
    let base=max(fxFold(p.xz,8).x-0.185,abs(p.y-0.047)-0.018)-0.006;
    let step=max(fxFold(p.xz,8).x-0.153,abs(p.y-0.075)-0.013)-0.004;
    let upper=min(min(cheek,muzzle),min(min(nose,brow),min(mane,jaw)));
    let body=min(min(coilD,min(neck,throat)),min(upper,min(horn,twig)));
    var best=select(vec2f(body,0),vec2f(eye,1),eye<body);
    let plinth=min(base,step);
    if plinth<best.x {best=vec2f(plinth,2);}
    return best;
}

fn alchemy(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let sweep=0.31+0.396*sin(t*1.46-1.81);
    let turn=fxRotate(0.79*sin(t*0.89-1.06));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(0.98,0.548,0.077);
    let silver=vec3f(0.28,0.32,0.46);
    let cyan=vec3f(0.13,0.89,1.0);
    let pearl=vec3f(0.0,0.225+0.019*sin(t*2.14),0.236);
    var c=fxFloor(ro,rd,gold*0.13,0.302);
    let range=boxRange(o,d,vec3f(-0.284,0.012,-0.284),vec3f(0.284,0.663,0.284));
    var depth=range.x;
    var cut=6.0;
    for(var i=0;i<128 && depth<range.y;i++) {
        let p=o+d*depth;
        let dh=dragon(p);
        if dh.x<0.0004 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*dragon(p+e.xyy).x+e.yyx*dragon(p+e.yyx).x
                            +e.yxy*dragon(p+e.yxy).x+e.xxx*dragon(p+e.xxx).x);
            let field=fbm3(p*18.0);
            let height=p.y-sweep+0.039*(field-0.5);
            let metal=mix(gold,silver,smoothstep(-0.012,0.012,height));
            c=fxBrass(n,d,metal);
            if dh.y>1.5 {
                c*=vec3f(0.24,0.27,0.28);
                c+=gold*(fxGlow(p.y-0.044,0.0016)+fxGlow(p.y-0.081,0.0021))*0.74;
            } else if dh.y>0.5 {
                c=cyan*(0.57+0.42*n.y+0.45*max(0.0,-dot(n,d)));
            } else {
                let nostril=length(vec3f(abs(p.x)-0.026,p.y-0.487,p.z-0.169));
                if nostril<0.009 {c*=0.093;}
                let scale=0.5+0.5*cos(42.0*atan2(p.z,p.x)+0.82*cos(p.y*174.0));
                c+=metal*(0.071+0.11*field);
                if p.y<0.414 {c*=0.79+0.23*scale;}
                c+=cyan*exp(-17.0*length(pearl-p))*0.61;
            }
            c+=vec3f(1.0,0.81,0.36)*fxGlow(height,0.0054)*0.88;
            break;
        }
        depth+=dh.x*0.57;
    }
    for(var j=0;j<2;j++){
        let eye=vec3f(select(-0.057,0.057,j==1),0.512,0.057);
        if dot(eye-o,d)<cut+0.023 {c+=cyan*fxGlow(fxRay(eye-o,d),0.0151)*0.36;}
    }
    let vis=smoothstep(-0.055,0.044,cut-dot(pearl-o,d));
    if vis>0.0 {
        let r=fxRay(pearl-o,d);
        c+=cyan*vis*(fxStar(pearl-o,d,0.009)+fxGlow(r,0.043));
        c+=vec3f(0.76,0.93,1.0)*vis*fxGlow(r-0.034,0.0028);
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        var prev=vec3f(0.039*side,0.476,0.12);
        var line=vec3f(9,0,0);
        for(var i=1;i<=18;i++) {
            let u=f32(i)/18.0;
            let p=vec3f(side*(0.039+0.269*u),0.476-0.042*sin(5.7*u)+0.022*sin(2.5*t+8.0*u)*u,0.121+0.064*sin(u*5.3));
            let h=fxTrail(o,d,prev,p);
            if h.x<line.x {line=vec3f(h.x,u,h.z);}
            prev=p;
        }
        if line.z<cut {c+=mix(gold,vec3f(1.0,0.87,0.41),line.y)*fxGlow(line.x,0.0039-0.0026*line.y);}
    }
    for(var j=0;j<52;j++){
        let f=f32(j);
        let age=fract(f*0.617+t*0.47);
        let seed=hash21(vec2f(f*9.7,0.47));
        let side=fxPolar(f*2.41+t*1.7)*(0.172+0.12*seed);
        let q=vec3f(side.x,0.036+age*0.604,side.y);
        if dot(q-o,d)>cut {continue;}
        c+=gold*fxStar(q-o,d,0.0021+seed*0.0011)*sin(3.14159*age);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(alchemy(ro,normalize(rd+delta),time)+alchemy(ro,normalize(rd-delta),time));
}
