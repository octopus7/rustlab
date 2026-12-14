const amber=vec3f(0.98,0.59,0.096);
const wine=vec3f(0.97,0.034,0.057);
const iron=vec3f(0.16,0.079,0.084);

fn braid(p:vec3f,phase:f32)->vec3f {
    let angle=atan2(p.z,p.x);
    let radius=length(p.xz);
    var hit=vec3f(1,0,0);
    for(var i=0;i<3;i++){
        let offset=fxTau*f32(i)/3.0;
        let a=angle*7.0+offset;
        let center=vec2f(0.257+0.029*cos(a),0.037*sin(a));
        let q=vec2f(radius,p.y)-center;
        let rope=length(q)-0.0195-0.0026*sin(angle*41.0+offset+4.0*atan2(q.y,q.x));
        if rope<hit.x {hit=vec3f(rope,1,offset);}
        let v=fxFold(fxRotate(offset/7.0)*p.xz,7.0);
        let dir=select(1.0,-1.0,i==1);
        let h=clamp((v.x-0.283)*10.5,0.0,1.0);
        let size=select(0.084,0.105,i==0)*(1.0+0.08*cos(phase-angle*2.0));
        let drop=vec2f(v.y-0.033*h*h,p.y-dir*(0.061*h+0.038*h*h));
        let point=max(length(drop)-0.018*(1.0-h),max(0.27-v.x,v.x-0.283-size));
        if point<hit.x {hit=vec3f(point,2,offset);}
        let reverse=max(length(vec2f(v.y+0.021*h,p.y+dir*0.076*h))-0.014*(1.0-h),max(0.276-v.x,v.x-0.36));
        if reverse<hit.x {hit=vec3f(reverse,2,offset);}
        let bead=length(vec3f(v.x-0.285,p.y-0.004,v.y))-0.025;
        if bead<hit.x {hit=vec3f(bead,3,offset);}
    }
    return vec3f(hit.x*0.51,hit.yz);
}

fn wreath(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let pin=fxRotate(0.21+0.47*cos(1.39*t));
    let yaw=fxRotate(0.36*t);
    let pitch=fxRotate(0.98+0.17*sin(1.09*t));
    let x=pin*ro.xz;
    let y=pin*rd.xz;
    let a=pitch*vec2f(ro.y-0.32-0.018*cos(2.79*t),x.y);
    let b=pitch*vec2f(rd.y,y.y);
    let q=yaw*vec2f(x.x,a.y);
    let s=yaw*vec2f(y.x,b.y);
    let o=vec3f(q.x,a.x,q.y);
    let d=vec3f(s.x,b.x,s.y);
    let phase=2.18*t;
    var col=fxFloor(ro,rd,wine*0.18,0.295);
    let range=boxRange(o,d,vec3f(-0.413,-0.131,-0.413),vec3f(0.413,0.131,0.413));
    var k=range.x;
    var depth=7.0;
    var fog=vec3f(0);
    for(var j=0;j<124 && k<range.y;j++){
        let p=o+d*k;
        let h=braid(p,phase);
        let theta=atan2(p.z,p.x);
        let gold=0.5+0.5*cos(theta-phase);
        let hot=pow(gold,7.0);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*braid(p+e.xyy,phase).x+e.yyx*braid(p+e.yyx,phase).x
                           +e.yxy*braid(p+e.yxy,phase).x+e.xxx*braid(p+e.xxx,phase).x);
            let patina=0.73+0.42*noise3(p*154.0);
            let tint=mix(iron,amber,smoothstep(0.19,0.74,gold));
            col=fxBrass(n,d,tint)*patina+tint*0.083;
            if h.y>1.5 {col=fxBrass(n,d,mix(iron,amber,0.32+0.68*gold));}
            if h.y>2.5 {
                let radial=length(p.xz);
                let seam=abs(abs(p.y)-0.015);
                col=fxBrass(n,d,wine)+wine*(0.26+0.53*gold);
                if seam<0.003 || radial<0.268 {col=fxBrass(n,d,amber);}
            }
            col+=amber*hot*0.48+wine*(1.0-gold)*0.053;
            break;
        }
        let ds=0.82*h.x;
        fog+=mix(wine,amber,hot)*exp(-139.0*h.x)*ds*(1.0+11.0*hot);
        k+=ds;
    }
    for(var j=0;j<21;j++){
        let theta=fxTau*f32(j)/21.0;
        let v=fxPolar(theta)*0.292;
        let p=vec3f(v.x,0.015,v.y);
        let glow=pow(0.5+0.5*cos(theta-phase),13.0);
        if dot(p-o,d)<depth+0.026 {
            col+=mix(wine,amber,glow)*fxStar(p-o,d,0.0024+0.0034*glow);
        }
        let u=fract(t*0.54+f32(j)*0.618);
        let w=fxPolar(theta+1.102*u)*(0.234-0.161*u);
        let spark=vec3f(w.x,0.16*u,w.y);
        if dot(spark-o,d)<depth {
            col+=mix(wine,amber,u)*fxGlow(fxRay(spark-o,d),0.0032)*sin(3.14159*u);
        }
    }
    let gem=vec3f(0,0.062*sin(t*2.7),0);
    if dot(gem-o,d)<depth {
        col+=wine*fxStar(gem-o,d,0.0082);
        let cap=gem+vec3f(0,0,0.069);
        let tip=gem-vec3f(0,0,0.084);
        for(var m=0;m<6;m++){
            let v=fxPolar(f32(m)*1.047197+t*0.66);
            let mid=gem+vec3f(v*0.036,0.015);
            let a=fxTrail(o,d,cap,mid);
            let b=fxTrail(o,d,mid,tip);
            col+=amber*0.47*fxGlow(a.x,0.0017)+wine*0.59*fxGlow(b.x,0.0019);
        }
    }
    return col+fog;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(wreath(ro,normalize(rd+v),time)+wreath(ro,normalize(rd-v),time));
}
