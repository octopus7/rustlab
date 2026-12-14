fn summit(q:vec2f)->f32{
    let p=fxRotate(0.53)*q;
    let ridge=0.25-length(vec2f(0.73,1.35)*(p+vec2f(0.05,0.025)));
    let peak=0.329-1.46*length(p+vec2f(0.094,0.02));
    let crag=0.256-1.27*length(p-vec2f(0.144,-0.038));
    let base=0.14-0.38*length(q);
    let rough=fbm3(vec3f(q*11.0,7.32));
    let folds=abs(noise3(vec3f(p*vec2f(32.0,16.0),3.7))-0.51);
    return 0.202+max(max(ridge,peak),max(base,crag))+0.11*(rough-0.41)+0.058*folds;
}

fn stratum(p:vec3f)->f32{
    let top=p.y-summit(p.xz);
    let lower=0.058+0.32*length(p.xz)+0.023*sin(p.x*27.0)*cos(p.z*19.0)-p.y;
    return max(max(0.37*top,lower*0.8),length(p.xz)-0.386);
}

fn pulse(q:vec2f,t:f32)->f32{
    return fract((1.65*t-atan2(q.y,q.x))/fxTau);
}

fn grade(p:vec3f,rd:vec3f,t:f32)->vec3f{
    let e=vec2f(0.001,-0.001);
    let n=normalize(e.xyy*stratum(p+e.xyy)+e.yyx*stratum(p+e.yyx)
        +e.yxy*stratum(p+e.yxy)+e.xxx*stratum(p+e.xxx));
    let r=length(p.xz);
    let shade=0.45+0.48*dot(n,normalize(vec3f(-0.73,0.69,0.32)));
    let contour=abs(fract(46.0*p.y)-0.5)/46.0;
    let contourWidth=mix(0.00172,0.00099,smoothstep(0.05,0.55,abs(dot(rd,n))));
    let on=exp(-4.37*pulse(p.xz,t));
    let row=0.43+0.57*on;
    let teal=vec3f(0.05,0.86,0.79);
    let base=mix(vec3f(0.032,0.074,0.16),vec3f(0.37,0.67,0.79),smoothstep(0.24,0.62,p.y));
    let diag=abs(fract(r*18.0)-0.5)/18.0;
    let layer=fxGlow(contour,contourWidth)*row+fxGlow(diag,0.001)*0.32*on;
    let flash=fxGlow(min(pulse(p.xz,t),1.0-pulse(p.xz,t))*fxTau*r,0.005);
    let fres=pow(1.0-abs(dot(rd,n)),2.7);
    var light=base*shade*(0.44+row);
    light+=teal*(layer*(0.28+shade)+0.45*fres);
    light+=vec3f(1.0,0.82,0.43)*flash*1.2;
    let side=1.0-smoothstep(0.141,0.244,p.y);
    let flint=fbm3(p*vec3f(28,149,28));
    return mix(light,vec3f(0.17,0.23,0.37)*flint+light*0.1,side);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    var col=fxFloor(ro,rd,vec3f(0.026,0.103,0.14),0.31);
    let bounds=boxRange(ro,rd,vec3f(-0.39,0,-0.39),vec3f(0.39,0.68,0.39));
    var depth=6.0;
    var z=bounds.x;
    for(var i=0;i<119 && z<bounds.y;i++){
        let p=ro+z*rd;
        let d=stratum(p);
        if d<0.00028 {
            col=grade(p,rd,time);
            depth=z;
            break;
        }
        z+=0.78*d;
    }
    let brass=vec3f(1.0,0.61,0.23);
    let mint=vec3f(0.1,0.83,0.76);
    let heading=fxPolar(1.65*time);
    let scan=fxPlane(ro,rd,vec3f(-heading.y,0,heading.x),0.0);
    if scan>0.0 && scan<depth {
        let p=ro+rd*scan;
        let x=dot(p.xz,heading);
        let h=p.y-0.62+0.72*x;
        if x>0.0 && x<0.39 && p.y>0.22 {
            col+=brass*(0.07+0.12*noise3(vec3f(x*150,1.0,time)))*(1.0-smoothstep(-0.06,0.0,h));
            col+=brass*0.76*fxGlow(h,0.0012);
        }
    }
    let plate=fxPlane(ro,rd,vec3f(0,1,0),0.201);
    if plate>0.0 && plate<depth {
        let q=(ro+rd*plate).xz;
        let r=length(q);
        let ticks=fxFold(q,72.0);
        let width=select(0.008,0.016,i32(ticks.z)%6==0);
        let mark=fxGlow(ticks.y,0.0015)*smoothstep(0.000,0.003,width-abs(r-0.417));
        col+=mint*fxGlow(r-0.396,0.002)+brass*mark;
    }
    let core=vec3f(0,0.62,0);
    if dot(core-ro,rd)<depth {col+=brass*fxStar(core-ro,rd,0.009);}
    for(var i=0;i<8;i++){
        let k=f32(i);
        let q=fxPolar(1.69*k)*(0.218+0.086*sin(4.77*k));
        let age=pulse(q,time);
        let show=smoothstep(0.0,0.045,age)*(1.0-smoothstep(0.43,0.82,age));
        let origin=vec3f(q.x,summit(q),q.y);
        let point=origin+vec3f(0,(0.104+0.034*sin(7.18*k))*show,0);
        let ray=fxTrail(ro,rd,origin,point);
        if ray.z<depth+0.002 {
            col+=brass*fxGlow(ray.x,0.0015)*show;
        }
        if dot(point-ro,rd)<depth {
            col+=brass*fxStar(point-ro,rd,0.0049)*show;
            let flag=fxTrail(ro,rd,point,point+vec3f(0.032,0,0.014*sin(9.0*time+k)));
            let w=0.012*show*(1.0-flag.y);
            col+=brass*(1.0-smoothstep(w,w+0.0015,flag.x))*show*0.87;
        }
    }
    return col;
}
