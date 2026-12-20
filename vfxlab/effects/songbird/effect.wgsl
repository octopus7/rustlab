// A little firecrest beats both wings around the shoulder joints. The
// chirp is emitted from the moving beak, then drifts in world space.
fn bob(t: f32) -> vec3f {
    return vec3f(-0.094+0.017*sin(t*1.62),0.314+0.044*sin(t*3.74),0.026*cos(t*2.61));
}

fn feather(p: vec3f, t: f32) -> vec2f {
    let body=length((p+vec3f(0.021,0.027,0))*vec3f(0.68,0.98,1.0))-0.109;
    let q=p-vec3f(0.076,0.066,0);
    let head=length(q)-0.094;
    var hit=vec2f(min(body*0.68,head),1);
    let face=vec3f(q.x,q.y,abs(q.z));
    let eye=length(face-vec3f(0.027,0.012,0.084))-0.020;
    if eye<hit.x {hit=vec2f(eye,2);}
    let crest0=fxRod(face,vec3f(0.019,0.081,0.011),vec3f(-0.061,0.142,0.016));
    let crest1=fxRod(face,vec3f(-0.010,0.077,0.022),vec3f(-0.087,0.113,0.023));
    let tuft=min(crest0,crest1)-clamp(0.061-0.39*q.y,0.002,0.022);
    if tuft<hit.x {hit=vec2f(tuft,3);}
    let chirp=0.10+0.47*pow(max(0.0,cos(8.4*t)),2.0);
    let mouth=q-vec3f(0.076,-0.013,0);
    let bill=fxRotate(-chirp)*vec2f(mouth.x,abs(mouth.y));
    let beak=max(abs(bill.x-0.034)-0.036, max(abs(mouth.z)*0.86,abs(bill.y-0.009))+0.28*bill.x-0.021);
    if beak<hit.x {hit=vec2f(beak,4);}
    let flight=0.18+0.92*sin(11.1*t);
    let wing=fxRotate(flight)*vec2f(p.y-0.009,abs(p.z)-0.076);
    let root=vec3f(p.x+0.007,wing.x,wing.y);
    let cover=length((root-vec3f(-0.031,0,0.059))*vec3f(0.78,1.7,0.73))-0.059;
    if cover*0.58<hit.x {hit=vec2f(cover*0.58,5);}
    if root.z> -0.064 {
        for(var j=0;j<7;j++) {
            let f=f32(j)/6.0;
            let end=vec3f(-0.253+0.249*f,0.031*sin(4.2*f),0.088+0.173*sin(1.83*f));
            let start=vec3f(-0.079+0.094*f,0,0.042);
            let axis=end-start;
            let along=clamp(dot(root-start,axis)/dot(axis,axis),0.0,1.0);
            let qf=root-mix(start,end,along);
            let blade=length(vec3f(qf.x,qf.y*2.41,qf.z));
            let width=0.008+0.032*(1.0-pow(along,2.8));
            let vane=(blade-width)*0.408;
            if vane<hit.x {hit=vec2f(vane,6+f);}
        }
    }
    let tip=vec3f(-0.277,-0.123+0.031*sin(4.1*t),0.046);
    let tail=fxRod(vec3f(p.x,p.y,abs(p.z)),vec3f(-0.126,-0.032,0.01),tip)-0.024;
    if tail<hit.x {hit=vec2f(tail,3);}
    return hit;
}

fn warble(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let rot=fxRotate(-0.37);
    let eye=ro-bob(time);
    let a=rot*eye.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,eye.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.344,-0.27,-0.371),vec3f(0.249,0.34,0.371));
    let gold=vec3f(1.0,0.71,0.17);
    let red=vec3f(0.86,0.14,0.028);
    let blue=vec3f(0.023,0.13,0.31);
    var col=fxFloor(ro,rd,vec3f(0.064,0.082,0.119),0.32);
    var t=span.x;
    var nearest=9.0;
    for(var i=0;i<106 && t<span.y;i++){
        let p=o+t*d;
        let hit=feather(p,time);
        if hit.x<0.00040 {
            nearest=t;
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*feather(p+e.xyy,time).x+e.yyx*feather(p+e.yyx,time).x+
                  e.yxy*feather(p+e.yxy,time).x+e.xxx*feather(p+e.xxx,time).x);
            let light=0.49+0.59*max(0.0,dot(n,normalize(vec3f(0.52,0.81,0.51))));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let grain=0.89+0.17*noise3(p*vec3f(36,167,143));
            var ink=mix(red,gold,smoothstep(0.036,0.14,p.y));
            let belly=length((p.xy-vec2f(0.026,-0.102))*vec2f(0.77,1.0));
            ink=mix(ink,vec3f(1.0,0.90,0.67),0.94*(1.0-smoothstep(0.084,0.102,belly)));
            let cheek=length((p.xy-vec2f(0.082,0.041))*vec2f(0.78,1.0));
            ink=mix(ink,vec3f(1.0,0.88,0.54),0.71*(1.0-smoothstep(0.014,0.033,cheek)));
            if hit.y>2.5 {ink=red;}
            if hit.y>3.5 {ink=gold;}
            if hit.y>4.5 {
                ink=mix(blue,vec3f(0.04,0.91,0.88),clamp(hit.y-6.0,0.0,1.0));
                let radius=length(p-vec3f(0.0,0.009,sign(p.z)*0.076));
                ink+=gold*fxGlow(radius-0.216,0.0029)*0.54;
                ink+=vec3f(0.06,0.39,0.63)*fxGlow(radius-0.126,0.016);
            }
            col=ink*light*grain+edge*vec3f(0.34,0.38,0.47);
            if hit.y==2.0 {
                let shine=pow(max(0.0,dot(n,normalize(vec3f(0.22,0.53,0.80*sign(p.z))))),26.0);
                col=vec3f(0.024,0.036,0.071)+shine+0.19*edge;
            }
            break;
        }
        t+=hit.x*0.94;
    }
    for(var i=0;i<4;i++){
        let age=fract((time*8.4/fxTau+f32(i))*0.25);
        let anchor=bob(time-age*4.0*fxTau/8.4);
        let point=anchor+vec3f(0.199+0.264*age,0.066+0.174*age+0.055*sin(age*12.0),0.074+0.076*sin(age*8.0));
        let tone=mix(gold,vec3f(1.0,0.37,0.31),age);
        let tip=point+vec3f(0.016,0.058,0);
        let stem=fxTrail(ro,rd,point+vec3f(0.016,0,0),tip);
        let flag=fxTrail(ro,rd,tip,tip+vec3f(0.027,-0.018,0.012));
        let glow=fxGlow(fxRay(point-ro,rd),0.014)+fxGlow(stem.x,0.0032)+fxGlow(flag.x,0.0045);
        if stem.z<nearest {col+=tone*glow*sin(3.14159*age);}
    }
    // Lingering feathers trace the last few beats of the wings.
    for(var i=0;i<36;i++){
        let k=f32(i);
        let age=fract(0.53*time+0.618*k);
        let seed=hash21(vec2f(k,1));
        let side=select(-1.0,1.0,i%2==0);
        let f=vec3f(-0.083-seed*0.091-0.086*age,0.083-0.267*age,side*(0.151+seed*0.15+0.028*sin(age*12.0)));
        let delta=f-o;
        if dot(delta,d)<nearest {
            let tint=mix(vec3f(0.16,0.79,0.98),gold,seed*seed);
            col+=tint*fxGlow(fxRay(delta,d),0.00186+0.00167*seed)*sin(age*3.14159);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(warble(ro,normalize(rd+0.23*(du+dv)),time)
             + warble(ro,normalize(rd-0.23*(du+dv)),time));
}
