fn bluff(q:vec2f)->f32{
    let u=clamp(0.5-1.28*q.x,0.0,1.0);
    return 0.051+0.427*u*u;
}

fn bed(p:vec3f)->f32{
    let h=bluff(p.xz);
    let seam=0.028*noise3(vec3f(p.x*15.0,p.z*18.0,0.7));
    let flutes=fxFold(vec2f(p.x+0.008,p.z)*vec2f(0.74,1.0),13.0);
    let striation=0.026*noise3(vec3f(p.x*26.0,24.0*p.y,p.z*23.0));
    let base=smoothstep(0.11,0.28,h-p.y);
    let shoulder=0.201-0.07*p.y+0.028*cos(p.x*27.0+2.0*p.y)+0.047*noise3(vec3f(p.x*12,p.z*1.6,0.0));
    let edge=abs(p.z)-shoulder-0.29*abs(flutes.y)+striation;
    let plateau=max((p.y-h+seam)*0.6,abs(p.x+0.012)-0.37+0.65*striation);
    let taper=h*(0.18+0.17*sin(p.x*24.0+4.9*striation))-p.y;
    return max(max(plateau,edge+0.059*base),taper*0.42);
}

struct Rock {
    at: vec3f,
    size:f32,
    spin:f32,
    spark:f32,
}

fn boulder(k:f32,t:f32)->Rock{
    let n=hash21(vec2f(k,3.42));
    let s=hash21(vec2f(6.8,k));
    let f=fract(0.35*t+0.071*k+0.1*n);
    let size=(0.029+0.063*n*n)*smoothstep(0.0,0.09,f)*(1.0-smoothstep(0.87,1.0,f));
    let x=mix(-0.35,0.41,pow(f,1.5));
    let z=0.294*(s-0.5)+0.039*cos(f*7.0+11.47*k);
    let roll=fract(f*(3.4+s)+n);
    let hop=4.0*roll*(1.0-roll)*(0.051+0.11*(1.0-f));
    let y=bluff(vec2f(x,z))+0.72*size+hop;
    return Rock(vec3f(x,y,z),size,9.7*k-13.1*f,1.0-smoothstep(0.0,0.057,hop));
}

fn rockFace(o:vec3f,d:vec3f,r:f32,k:f32)->vec4f{
    // Front and back intervals of an irregular convex hull.
    var near=-5.0;
    var far=6.0;
    var n=vec3f(0.0);
    for(var i=0;i<15;i++){
        let j=f32(i);
        let y=(j-7.0)/7.5;
        let side=fxPolar(2.39996*j)*sqrt(1.0-y*y);
        let axis=vec3f(side.x,y,side.y);
        let b=dot(d,axis);
        let r0=r*(0.72+0.26*hash21(vec2f(k,j)));
        let depth=(r0-dot(o,axis))/select(b,0.00001,abs(b)<0.00001);
        if b<0.0 {
            if depth>near {near=depth;n=axis;}
        }else{far=min(far,depth);}
    }
    return vec4f(n,select(8.0,near,near<far));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    var col=fxFloor(ro,rd,vec3f(0.15,0.063,0.032),0.44);
    let sun=normalize(vec3f(-0.18,0.78,0.69));
    let bounds=boxRange(ro,rd,vec3f(-0.40,0,-0.29),vec3f(0.41,0.51,0.29));
    let fire=vec3f(1.0,0.52,0.089);
    var depth=7.0;
    var t=bounds.x;
    for(var i=0;i<74 && t<bounds.y;i++){
        let p=ro+rd*t;
        let d=bed(p);
        if d<0.0003 {
            let e=vec2f(0.001,-0.001);
            let n=normalize(e.xyy*bed(p+e.xyy)+e.yyx*bed(p+e.yyx)
                +e.yxy*bed(p+e.yxy)+e.xxx*bed(p+e.xxx));
            let sunlit=0.31+0.68*max(0.0,dot(sun,n));
            let fold=0.021*cos(p.x*10.0+p.y*1.1)+0.008*noise3(p*19.0);
            let band=cos((p.y+fold)*151.0);
            let layer=fbm3(p*vec3f(21.0,86.0,53.0)+vec3f(0,sin(p.x*24.0),0));
            let grain=noise3(p*331);
            let ochre=mix(vec3f(0.23,0.106,0.079),vec3f(0.62,0.42,0.23),layer);
            col=ochre*sunlit*(0.71+0.38*grain+0.18*band);
            col+=fire*0.29*fxGlow(band-1.0,0.093)*(1.0-smoothstep(0.17,0.8,n.y))*(0.66+0.27*sin(time*2.3+p.x*10.0));
            let fault=abs(layer-0.34);
            col+=fire*fxGlow(fault,0.018)*0.29*pow(0.5+0.5*cos(p.x*12.0-3.1*time),3.0);
            depth=t;
            break;
        }
        t+=d*0.78;
    }

    let groundDepth=depth;
    var shade=1.0;
    for(var i=0;i<17;i++){
        let k=f32(i);
        let b=boulder(k,time);
        let delta=ro-b.at;
        let test=fxBall(delta,rd,b.size*1.36);
        let foot=ro+rd*groundDepth-b.at;
        shade*=1.0-0.63*exp(-1.2*dot(foot.xz,foot.xz)/(0.00013+b.size*b.size));
        if test.x>=test.y || test.x>depth || b.size<0.001 {continue;}
        let spin=fxRotate(-b.spin);
        let lean=fxRotate(7.7*k);
        let o=vec3f(spin*delta.xy,delta.z);
        let d=vec3f(spin*rd.xy,rd.z);
        let face=rockFace(vec3f(o.x,lean*o.yz),vec3f(d.x,lean*d.yz),b.size,k);
        if face.w>=depth {continue;}
        let normal=vec3f(face.x,transpose(lean)*face.yz);
        let n=vec3f(transpose(spin)*normal.xy,normal.z);
        let local=o+face.w*d;
        let rough=fbm3(local*102.0);
        let cut=abs(local.y+0.52*local.z+0.022*rough-0.008);
        let light=0.37+0.68*max(0.0,dot(n,sun));
        col=mix(vec3f(0.14,0.12,0.13),vec3f(0.56,0.43,0.39),rough)*light;
        col+=fire*(0.3+1.12*b.spark)*fxGlow(cut,0.0016);
        col+=fire*b.spark*max(0.0,-n.y);
        depth=face.w;
    }
    if depth==groundDepth {col*=shade;}

    for(var j=0;j<110;j++){
        let k=f32(j);
        let f=fract(0.77*time+0.7417*k);
        let b=boulder(f32(j%17),time-0.81*f);
        let a=fxPolar(9.72*k);
        let origin=vec3f(b.at.x,bluff(b.at.xz),b.at.z);
        let u=origin+vec3f(a.x*0.073+0.092,0.42*(1.0-f)+0.025,a.y*0.143)*f;
        let delta=u-ro;
        if dot(delta,rd)>depth {continue;}
        let m=fxRay(delta,rd);
        let w=b.size*(0.27+0.92*f);
        let v=smoothstep(0.0,0.31,f)*(1.0-smoothstep(0.31,1.0,f));
        if m<2.9*w {
            let fog=fbm3((ro+rd*dot(delta,rd)-u)*44.0+vec3f(k,0,0));
            let dust=v*0.37*exp(-0.85*m*m/(w*w+0.00001))*fog;
            col=mix(col,vec3f(0.84,0.55,0.38),dust);
            let tail=u-vec3f(0.046+0.027*a.x,0.092-0.18*f,0.128*a.y)*0.31;
            let spark=fxTrail(ro,rd,tail,u);
            col+=fire*v*fxGlow(spark.x,0.0015+0.0007*sin(k*11.0))*(0.21+spark.y);
        }
    }
    return col;
}
