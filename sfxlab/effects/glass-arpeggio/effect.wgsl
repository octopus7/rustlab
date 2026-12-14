// An enchanted glass keyboard. Consecutive jumps share a landing point
// and alternate direction at each end, keeping the sweep continuous.
fn indexOf(n: f32) -> f32 {
    let i=18.0*fract(n/18.0);
    return 9.0-abs(9.0-i);
}

fn keyPos(k: f32) -> vec3f {
    return vec3f((k-4.5)*0.073,0.169+0.024*k+0.032*sin(k*0.82),0.098*cos(k*0.55));
}

fn pitchTint(k: f32) -> vec3f {
    let hue=vec3f(0.0,-2.0944,2.0944)+0.43+k*0.49;
    return vec3f(0.043)+0.88*pow(vec3f(0.5)+0.5*cos(hue),vec3f(1.81));
}

fn bounce(t: f32) -> vec3f {
    let k=floor(t);
    let h=fract(t);
    let bead=mix(keyPos(indexOf(k)),keyPos(indexOf(k+1.0)),h);
    return bead+vec3f(0,0.055+h*(1.0-h)*0.714,0.042*sin(h*3.141593)*cos(k*1.7));
}

fn echo(k: f32, t: f32) -> f32 {
    return min(18.0*fract((t-k)/18.0),18.0*fract((t+k)/18.0));
}

fn glass(p: vec3f, t: f32) -> vec3f {
    let k=clamp(round(p.x/0.073+4.5),0.0,9.0);
    let elapsed=echo(k,t);
    let ripple=sin(elapsed*10.0)*exp(-elapsed*3.2);
    let rel=p-keyPos(k);
    let yz=fxRotate(-0.17-0.098*ripple)*rel.yz;
    let q=vec3f(rel.x,yz.x+0.018*ripple,yz.y);
    let lengthZ=0.167-0.010*k;
    let bar=fxBox(q,vec3f(0.023,0.016,lengthZ))-0.007;
    let stud=length(vec3f(q.x,q.y-0.022,abs(q.z)-lengthZ+0.017))-0.009;
    let metal=fxBox(vec3f(q.x,q.y,abs(q.z)-lengthZ+0.004),vec3f(0.027,0.019,0.003))-0.005;
    return vec3f(min(bar,min(metal,stud)),k,select(0.0,1.0,min(metal,stud)<bar));
}

fn scaleRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tempo=time*3.74;
    let twist=fxRotate(0.08+0.24*sin(time*0.76));
    let r=twist*ro.xz;
    let w=twist*rd.xz;
    let o=vec3f(r.x,ro.y,r.y);
    let d=vec3f(w.x,rd.y,w.y);
    let span=boxRange(o,d,vec3f(-0.39,0.06,-0.31),vec3f(0.39,0.51,0.31));
    var t=span.x;
    var col=fxFloor(ro,rd,vec3f(0.041,0.04,0.086),0.39);
    var depth=5.0;
    for(var i=0;i<72 && t<span.y;i++) {
        let p=o+d*t;
        let s=glass(p,tempo);
        if s.x<0.00038 {
            depth=t;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*glass(p+e.xyy,tempo).x+e.yyx*glass(p+e.yyx,tempo).x
                        +e.yxy*glass(p+e.yxy,tempo).x+e.xxx*glass(p+e.xxx,tempo).x);
            let tone=pitchTint(s.y);
            let flash=exp(-echo(s.y,tempo)*1.04);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let q=p-keyPos(s.y);
            let mark=fxFold(q.xz,4.0);
            let etch=abs(mark.x+abs(mark.y)-0.017);
            let glint=fxGlow(etch,0.00177)*smoothstep(0.04,0.65,n.y);
            col=fxBrass(n,d,tone)*0.8+tone*(0.43+flash+0.46*rim)+0.31*glint;
            if s.z>0.5 {col=fxBrass(n,d,vec3f(1.0,0.69,0.31));}
            break;
        }
        // At a cell boundary, the neighbouring bar may be higher than this one.
        let cellCenter=0.073*(s.y-4.5);
        let farBoundary=cellCenter+sign(d.x)*0.03653;
        let edge=(farBoundary-p.x)/select(0.00001,d.x,abs(d.x)>1e-5);
        t+=min(s.x*0.92,select(999.0,edge,edge>0.00001 && abs(d.x)>1e-5));
    }
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    for(var i=0;i<10;i++){
        let k=f32(i);
        let c=keyPos(k);
        let flash=exp(-echo(k,tempo)*1.42);
        let tint=pitchTint(k);
        if ground>0.0 && ground<depth {
            let q=(o+ground*d).xz-c.xz;
            col+=tint*(0.19+flash*0.46)*exp(-dot(q,q)*94.0);
        }
        let delta=c-o;
        if dot(delta,d)<depth+0.14 {col+=tint*flash*0.44*fxGlow(fxRay(delta,d),0.087);}
        let age=echo(k,tempo);
        if age<1.5 {
            for(var j=0;j<9;j++){
                let f=f32(j);
                let dir=fxPolar(f*2.4)*0.048;
                let pos=c+vec3f(dir.x*age,0.026+age*(1.5-age)*(0.19+0.07*sin(f)),dir.y*age)-o;
                if dot(pos,d)<depth { col+=tint*fxStar(pos,d,0.0033)*(1.0-age/1.5); }
            }
        }
    }
    // The last notes reverberate in the luminous pendants below the keys.
    for(var j=0;j<10;j++){
        let f=f32(j);
        let k=keyPos(f);
        let energy=exp(-echo(f,tempo)*0.69);
        let start=k-vec3f(0,0.026,0);
        let end=start-vec3f(0,(0.034+0.052*energy)*(1.0+0.21*sin(f+time*5.0)),0);
        let s=fxTrail(o,d,start,end);
        let ink=pitchTint(f);
        if s.z<depth {
            col+=ink*fxGlow(s.x,0.0025)*(0.27+0.95*energy);
            col+=ink*fxStar(end-o,d,0.004)*(0.41+0.88*energy);
        }
    }
    let current=bounce(tempo);
    let ray=fxBall(o-current,d,0.032);
    let hue=vec3f(1.0,0.71,0.36);
    if ray.x<ray.y && ray.x<depth {
        let n=normalize(o+d*ray.x-current);
        col=fxBrass(n,d,hue)+0.24*hue;
        depth=ray.x;
    }
    if dot(current-o,d)<depth+0.045 {col+=hue*fxGlow(fxRay(current-o,d),0.024);}
    var last=current;
    var spark=0.0;
    for(var j=1;j<=52;j++){
        let h=f32(j)/52.0;
        let tip=bounce(tempo-2.31*h);
        let s=fxTrail(o,d,last,tip);
        if s.z<depth {spark=max(spark,(1.0-h)*fxGlow(s.x,0.0027));}
        last=tip;
    }
    return col+hue*spark;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(scaleRay(ro,normalize(rd+0.23*(du+dv)),time)
             + scaleRay(ro,normalize(rd-0.23*(du+dv)),time));
}
