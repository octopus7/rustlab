// Six-sided opposing masses leave a moving gap. Every intercepted spell
// travels on a curve whose terminal point coincides with that opening.
fn nullstone(p: vec3f,time: f32) -> vec2f {
    let lower=p.y<0.0;
    let rest=select(0.64,-0.62,lower);
    let q=fxFold(fxRotate(rest*time)*p.xz,6.0);
    let y=abs(p.y)-0.047-0.013*cos(time*7.81);
    let body=max(q.x-0.070-0.344*y,max(-y,y-0.225));
    let slot=abs(q.y)-0.0046;
    let rim=max(abs(y-0.227)-0.008,q.x-0.161)-0.002;
    let flare=max(abs(y-0.052)-0.008,q.x-0.095);
    let shell=max(max(body,slot*-1.0),-q.x+0.042);
    let notch=max(abs(y-0.142)-0.062,abs(q.y)+0.47*abs(y-0.142)-0.029);
    var h=vec2f(max(shell,-notch),1);
    let metal=min(rim,flare);
    if metal<h.x {h=vec2f(metal,2);}
    let panel=max(body+0.007,q.x-0.054-0.345*y);
    if panel<h.x {h=vec2f(panel,3);}
    return h;
}

fn castPath(u: f32, k: f32, time: f32) -> vec3f {
    let r=(1.0-u);
    let theta=k*2.40+time*0.73+0.59*u*u;
    let dir=fxPolar(theta);
    let v=0.274*sin(k*7.17+time*0.87);
    let p=dir*(0.037+0.41*r);
    return vec3f(p.x,v*r+0.081*sin(6.0*u)*r,p.y);
}

fn swallow(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o=ro-fxCenter;
    let violet=vec3f(0.59,0.19,1);
    let ivory=vec3f(0.87,0.94,1.0);
    let peach=vec3f(1,0.39,0.14);
    let teal=vec3f(0.04,0.89,0.77);
    var col=fxFloor(ro,rd,violet*0.10,0.35);
    let clip=boxRange(o,rd,vec3f(-0.19,-0.32,-0.19),vec3f(0.19,0.32,0.19));
    var t=clip.x;
    var stop=6.0;
    var halo=0.0;
    for(var i=0;i<91 && t<clip.y;i++){
        let p=o+rd*t;
        let hit=nullstone(p,time);
        if hit.x<0.0004 {
            stop=t;
            let e=vec2f(0.00057,-0.00057);
            let n=normalize(e.xyy*nullstone(p+e.xyy,time).x+e.yyx*nullstone(p+e.yyx,time).x
                +e.yxy*nullstone(p+e.yxy,time).x+e.xxx*nullstone(p+e.xxx,time).x);
            let shade=0.37+0.63*max(dot(n,normalize(vec3f(-0.68,0.9,0.61))),0.0);
            let grain=noise3(p*157.0);
            let rim=pow(1.0-clamp(-dot(rd,n),0.0,1.0),3.0);
            let base=fxBrass(n,rd,vec3f(0.103,0.112,0.18));
            col=base*(0.77+0.27*grain)+violet*rim*0.17+vec3f(0.062,0.079,0.151)*shade;
            if hit.y>1.5 {
                col=fxBrass(n,rd,vec3f(0.84,0.57,0.31))*(0.72+0.36*shade);
                if abs(n.y)>0.8 && abs(p.y)>0.23 {
                    let k=fxFold(fxRotate(time*0.64)*p.xz,6.0);
                    let r=length(p.xz);
                    let ray=abs(abs(k.y)+abs(k.x-0.082)*0.48-0.023);
                    let line=min(abs(k.x-0.147),min(abs(r-0.041),ray));
                    col=vec3f(0.107,0.080,0.181)*(0.65+0.55*grain);
                    col+=violet*fxGlow(line,0.0021);
                    col+=ivory*fxGlow(r,0.0165);
                }
            }
            if hit.y>2.5 {
                let cycle=0.54+0.46*sin(abs(p.y)*38.0+time*6.9);
                col=violet*(0.71+cycle*0.43)+ivory*cycle*cycle*0.67;
            }
            col+=violet*0.67*exp(-9.3*abs(p.y))*max(0.0,-n.y*sign(p.y));
            break;
        }
        let ds=0.79*hit.x;
        halo+=ds*exp(-74.0*hit.x)*exp(-7.0*abs(p.y));
        t+=ds;
    }
    col+=violet*halo*1.68;
    for(var j=0;j<9;j++){
        let k=f32(j);
        let age=fract(time*0.83+k/9.0);
        let color=select(select(peach,teal,j%3==1),vec3f(0.33,0.58,1),j%3==2);
        let point=castPath(age,k,time);
        let delta=point-o;
        let intensity=smoothstep(0.0,0.19,age)*(1.0-smoothstep(0.86,1.0,age));
        if dot(delta,rd)<stop {
            col+=color*fxStar(delta,rd,0.0065)*intensity;
        }
        var last=point;
        var beam=0.0;
        for(var i=1;i<=10;i++){
            let f=f32(i)/10.0;
            let u=max(0.0,age-0.38*f);
            let tip=castPath(u,k,time-f*0.214);
            let segment=fxTrail(o,rd,last,tip);
            last=tip;
            if segment.z<stop && segment.x<0.052 {
                let energy=fxGlow(segment.x,0.0048-0.0039*f)*(1.0-f)*smoothstep(0.0,0.14,u);
                beam=max(beam,energy);
            }
        }
        col+=color*beam*intensity;
    }
    let centre=fxRay(-o,rd);
    let aperture=0.042+0.014*cos(7.81*time);
    for(var k=0;k<44;k++){
        let seed=f32(k);
        let age=fract(1.77*time+0.618*seed);
        let a=fxPolar(2.41*seed+1.4*age);
        let pair=a*(0.122-0.078*age);
        let offset=vec3f(pair.x,0.041*sin(4.71*seed)*(1.0-age),pair.y)-o;
        if dot(offset,rd)<stop {
            col+=mix(ivory,violet,age)*sin(age*3.141593)*fxGlow(fxRay(offset,rd),0.0019)*0.74;
        }
    }
    if dot(-o,rd)<stop+0.018 {
        col+=ivory*fxGlow(centre-aperture,0.0026)*0.83;
        col+=violet*fxGlow(centre-aperture,0.012)*0.56*smoothstep(-0.018,0.024,stop-dot(-o,rd));
        col*=smoothstep(aperture*0.62,aperture,centre);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (swallow(ro, normalize(rd + diagonal), time)
                + swallow(ro, normalize(rd - diagonal), time));
}
