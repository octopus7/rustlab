fn gate(p:vec3f,t:f32)->vec3f{
    let sector=fxFold(p.xz,5.0);
    let q=vec3f(sector.x-0.308,p.y,sector.y);
    let f=sector.z;
    let lift=0.5+0.5*sin(1.77*t+f*fxTau/5.0);
    let h=0.164+0.123*lift;
    let swell=0.005*sin(q.y*46.0+f);
    let upright=fxBox(vec3f(q.x+0.052*q.y,q.y-0.5*h,abs(q.z)-0.102+0.033*q.y),
        vec3f(0.040,0.5*h,0.036)-vec3f(q.y*0.023-swell,0,0))-0.009;
    let top=vec3f(q.x,q.y-h-0.041-0.044*lift*lift*lift,q.z);
    let cap=fxBox(top,vec3f(0.054,0.022,0.144))-0.012;
    let detail=noise3(p*vec3f(42,28,43)+vec3f(f))*0.011;
    return vec3f(min(cap,upright)+detail,select(0.0,1.0,cap<upright),lift);
}

fn rockShade(p:vec3f,rd:vec3f,mat:vec3f,t:f32)->vec3f{
    let e=vec2f(0.00086,-0.00086);
    let n=normalize(e.xyy*gate(p+e.xyy,t).x+e.yyx*gate(p+e.yyx,t).x
        +e.yxy*gate(p+e.yxy,t).x+e.xxx*gate(p+e.xxx,t).x);
    let d=fxFold(p.xz,5.0);
    let q=vec3f(d.x-0.308,p.y,d.y);
    let h=0.164+0.123*mat.z;
    let sky=max(0.0,dot(n,normalize(vec3f(-0.15,0.73,0.46))));
    let moss=fbm3(p*23.0)*0.68+n.y*0.34;
    let rough=fbm3(p*vec3f(55,89,77));
    let base=mix(vec3f(0.32,0.34,0.39),vec3f(0.24,0.41,0.13),smoothstep(0.45,0.62,moss));
    var col=base*(0.54+0.83*rough)*(0.32+0.76*sky);
    let incand=vec3f(0.63,1.0,0.24);
    let reflected=max(0.0,dot(n,normalize(vec3f(0,0.37,0)-p)));
    col+=incand*(0.27+mat.z*0.21)*reflected;
    let lift=mat.z*mat.z*mat.z;
    if mat.y>0.5 {
        let y=p.y-h-0.041-0.044*lift;
        let chevron=abs(abs(fract(q.z*21.0+0.5)-0.5)/21.0-abs(y));
        let band=fxGlow(chevron,0.002)*(1.0-smoothstep(0.015,0.025,abs(y)));
        col+=incand*band*(0.23+0.77*lift)*smoothstep(0.036,0.054,abs(q.x));
    }else{
        let u=vec2f(abs(q.z)-0.099,p.y-0.65*h);
        let branch=fxRod(vec3f(u,0),vec3f(0,-0.039,0),vec3f(0,0.04,0));
        let crossbar=fxRod(vec3f(abs(u.x),u.y,0),vec3f(0,0,0),vec3f(0.019,0.022,0));
        let rune=min(branch,min(crossbar,abs(length(u+vec2f(0,0.016))-0.013)));
        col+=incand*fxGlow(rune,0.0023)*smoothstep(0.018,0.028,abs(q.x))*(0.29+0.84*lift);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let leaf=vec3f(0.71,1.0,0.25);
    let mint=vec3f(0.03,0.81,0.65);
    var col=studio(rd);
    var depth=6.0;
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if g>0.0 {
        depth=g;
        let p=ro+rd*g;
        let r=length(p.xz);
        let blade=fbm3(p*78.0);
        let pool=smoothstep(0.16,0.46,r);
        col=mix(vec3f(0.15,0.26,0.089)*(0.38+blade),col,pool);
        let glow=fxGlow(r-0.186,0.0032)+0.53*fxGlow(r-0.214,0.0021);
        col+=leaf*(glow*0.68+0.21*exp(-38.0*r*r));
    }
    let box=boxRange(ro,rd,vec3f(-0.42,0,-0.42),vec3f(0.42,0.415,0.42));
    var z=box.x;
    for(var j=0;j<92 && z<min(box.y,depth);j++){
        let p=ro+z*rd;
        let hit=gate(p,time);
        if hit.x<0.00029 {
            depth=z;
            col=rockShade(p,rd,hit,time);
            break;
        }
        z+=0.69*hit.x;
    }
    let cloud=boxRange(ro,rd,vec3f(-0.31,0,-0.31),vec3f(0.31,0.76,0.31));
    let top=min(depth,cloud.y);
    let step=(top-cloud.x)/69.0;
    let dither=hash21(floor(rd.xy*1425.0));
    var glow=vec3f(0);
    if step>0.0 {
        for(var j=0;j<69;j++){
            let p=ro+rd*(cloud.x+(f32(j)+dither)*step);
            let xz=fxRotate(time*0.49-1.28*p.y)*p.xz;
            let theta=atan2(xz.y,xz.x);
            let ridge=length(xz)-0.136-0.044*sin(theta*5.0+1.22*time)-0.027*cos(theta*8.0-0.75*time);
            let wave=0.023*noise3(vec3f(xz*16.0,p.y*4.0));
            let r=abs(ridge+wave);
            let fiber=noise3(vec3f(71.0*xz,time));
            let h=0.472+0.18*fiber+0.059*sin(2.0*theta+time);
            let base=0.208+0.083*sin(17.0*xz.x-time)+0.076*wave;
            let a=smoothstep(base-0.08,base,p.y)*(1.0-smoothstep(base,h+0.075,p.y));
            glow+=mix(leaf,mint,smoothstep(base,0.56,p.y))*a*step*(3.1+11.0*fiber)*exp(-r*46.0);
        }
    }
    col+=glow;
    for(var i=0;i<56;i++){
        let k=f32(i);
        let f=fract(time*(0.15+0.12*hash21(vec2f(8,k)))+hash21(vec2f(k,171)));
        let a=fxPolar(2.34*k+0.9*time)*(0.185+0.073*sin(7.17*k)+0.062*f*f);
        let particle=vec3f(a.x,0.72*f,a.y);
        let delta=particle-ro;
        if dot(delta,rd)<depth {
            col+=mix(leaf,mint,f)*fxGlow(fxRay(delta,rd),0.0027)*sin(f*3.14159);
        }
    }
    let star=vec3f(0,0.387+0.065*cos(time*1.77),0);
    if dot(star-ro,rd)<depth {col+=leaf*fxStar(star-ro,rd,0.015);}
    return col;
}
