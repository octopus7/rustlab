fn relay(t:f32)->vec3f {
    let stage=floor(t);
    let age=fract(t);
    let a=fxPolar(stage*fxTau/3.0);
    let b=fxPolar((stage+1.0)*fxTau/3.0);
    let v=mix(a,b,age)*0.288+0.057*sin(3.14159*age)*(a+b);
    return vec3f(v.x,0.266+1.32*age*(1.0-age),v.y);
}
fn brazier(p:vec3f)->vec3f{
    let w=fxFold(p.xz,3.0);
    let q=vec2f(w.x-0.288,w.y);
    let k=fxFold(q,7.0);
    let r=length(q);
    let base=max(k.x-0.089,abs(p.y-0.024)-0.019);
    let pillar=max(k.x-0.051,abs(p.y-0.111)-0.074);
    let lip=length(vec2f(r-0.082,p.y-0.224))-0.011;
    let neck=length(vec2f(r-0.051,abs(p.y-0.114)-0.049))-0.007;
    let cup=max(abs(r-0.041-0.69*(p.y-0.161))-0.009,abs(p.y-0.196)-0.039);
    let coal=max(r-0.073,abs(p.y-0.212)-0.008);
    let frame=min(base,pillar);
    let trim=min(neck,min(lip,cup));
    let pan=min(frame,trim);
    return vec3f(min(pan,coal)*0.78,select(select(0.0,1.0,trim<frame),2.0,coal<pan),w.z);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let phase=1.18*time;
    let turn=fxRotate(time*0.211+0.06);
    let q=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(q.x,ro.y,q.y);
    let d=vec3f(v.x,rd.y,v.y);
    let orange=vec3f(1.0,0.165,0.014);
    let gold=vec3f(1.0,0.63,0.117);
    let core=relay(phase);
    let dest=relay(floor(phase));
    var col=fxFloor(ro,rd,orange*0.112,0.391);
    let ground=fxPlane(o,d,vec3f(0,1,0),0);
    if ground>0.0 {
        let p=(o+ground*d).xz;
        let fold=fxFold(p,3.0);
        let dist=length(vec2f(fold.x-0.288,fold.y));
        let heat=exp(-fract((phase-fold.z)/3.0)*5.3)*(1.0-smoothstep(0.115,0.232,dist));
        let arc=fxGlow(dist-0.117,0.0031)+fxGlow(length(p)-0.286,0.0017);
        let brand=fxFold(fxRotate(1.37*time)*p,9.0);
        let knot=abs(abs(brand.x-0.081)+abs(brand.y)*0.78-0.022);
        col+=orange*exp(-dist*10.0)*heat+gold*arc*(0.21+0.68*heat);
        col+=gold*fxGlow(knot,0.0017)*0.47;
    }
    let domain=boxRange(o,d,vec3f(-0.402,0,-0.402),vec3f(0.402,0.27,0.402));
    var limit=8.0;
    var t=domain.x;
    for(var k=0;k<84 && t<domain.y;k++){
        let p=o+d*t;
        let h=brazier(p);
        if h.x<0.00051 {
            limit=t;
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*brazier(p+e.xyy).x+e.yxy*brazier(p+e.yxy).x
                           +e.xxx*brazier(p+e.xxx).x+e.yyx*brazier(p+e.yyx).x);
            let heat=exp(-fract((phase-h.z)/3.0)*5.3);
            let dark=vec3f(0.201,0.147,0.202);
            col=fxBrass(n,d,mix(dark,gold,step(0.5,h.y)))+orange*heat*0.38;
            if h.y>1.5 {col=orange*(0.46+0.83*heat)+gold*heat;}
            if h.y<0.5 {
                let face=fxFold(p.xz,3.0);
                let facet=fxFold(vec2f(face.x-0.288,face.y),7.0);
                let icon=abs(abs(p.y-0.111)+2.75*abs(facet.y)-0.032);
                col+=gold*fxGlow(icon,0.0032)*(0.37+heat);
            }
            break;
        }
        t+=h.x*0.94;
    }
    for(var i=0;i<3;i++){
        let f=f32(i);
        let age=fract((phase-f)/3.0);
        let place=relay(f);
        let heat=exp(-age*4.17);
        let bounds=fxBall(o-place,d,0.159);
        let len=min(bounds.y,limit)-bounds.x;
        if len<=0.0 {continue;}
        let ds=len/36.0;
        for(var j=0;j<36;j++){
            let p=o+d*(bounds.x+(f32(j)+0.5)*ds)-place;
            let turbulence=fbm3(vec3f(p.xz*31.0,p.y*15.0-time*6.1))-0.5;
            let gas=0.038+0.031*heat-length(vec3f(p.xz,p.y*0.59))+0.083*turbulence;
            let a=smoothstep(-0.019,0.039,gas)*smoothstep(-0.061,-0.023,p.y)
                 *(1.0-smoothstep(0.101,0.143,p.y));
            col+=mix(orange,gold,a)*a*ds*14.0*(0.37+heat);
        }
    }
    var trail=vec3f(0);
    for(var k=0;k<48;k++){
        let u=f32(k)/48.0;
        let pos=relay(phase-u*0.479);
        let delta=pos-o;
        if dot(delta,d)<limit {
            let dist=fxRay(delta,d);
            let width=0.047*(1.0-u*u)+0.003;
            let gas=fxGlow(dist,width)*(1.0-u);
            trail=max(trail,mix(orange,vec3f(1.0,1.12,0.55),exp(-u*5.4))*gas*1.22);
        }
    }
    col+=trail;
    col+=gold*fxStar(core-o,d,0.0129);
    for(var i=0;i<101;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,11.83));
        let age=fract(phase+f*0.61803);
        let offset=fxPolar(f*2.398)*0.113*age;
        let castPoint=relay(phase-0.54*age);
        let h=castPoint+vec3f(offset.x,0.078*age*(1.0-age)-0.235*age*age*seed,offset.y);
        let spark=h-o;
        if dot(spark,d)<limit {
            col+=gold*fxGlow(fxRay(spark,d),0.0017+0.0023*seed)*sin(age*3.14);
        }
    }
    let impact=exp(-fract(phase)*7.3);
    if dot(dest-o,d)<limit+0.04 {col+=orange*impact*fxStar(dest-o,d,0.045);}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
