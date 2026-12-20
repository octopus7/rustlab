var<private> cheers:f32;
var<private> tip:mat2x2f;

fn mug(p:vec3f)->vec3f {
    let q=vec2f(abs(p.x)-0.201+0.059*cheers,p.y-0.150-0.218*cheers);
    return vec3f(tip*q,p.z);
}

fn toastSurface(p:vec3f)->vec2f {
    let q=mug(p);
    let r=length(q.xz);
    let y=q.y;
    let a=abs(y);
    let staves=max(r-0.104,a-0.133)-0.004;
    let band=max(r-0.111,abs(a-0.108)-0.015)-0.004;
    let lip=length(vec2f(r-0.107,a-0.133))-0.009;
    let tab=fxBox(vec3f(q.x-0.114,a-0.079,q.z),vec3f(0.012,0.011,0.025))-0.005;
    let handle=length(vec2f(length(vec2f(q.x-0.111,q.y*0.83))-0.067,q.z))-0.014;
    var hit=vec2f(staves,1);
    let metal=min(min(lip,band),min(handle,tab));
    if metal<hit.x {hit=vec2f(metal,2);}
    let froth=fxFold(q.xz,9.0);
    let bubbles=length(vec3f(froth.x-0.079,froth.y,y-0.147))-0.038-0.009*cos(froth.z*12.0);
    let cream=length(vec3f(q.x,(y-0.149)*1.66,q.z))-0.083;
    let drip=length(vec3f(froth.x-0.111,froth.y,y-clamp(y,0.127+0.023*sin(froth.z*7.0)-0.037*cheers*pow(max(0.0,cos(froth.z*3.83)),7.0),0.146)))-0.015;
    let foam=min(cream*0.61,min(bubbles,drip));
    if foam<hit.x {hit=vec2f(foam,3);}
    return hit;
}

fn toast(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.25);
    let raise=smoothstep(0.13,0.452,phase);
    cheers=raise*(1.0-smoothstep(0.465,0.81,phase));
    tip=fxRotate(-0.253*cheers);
    let fizz=vec3f(1.0,0.86,0.53);
    let turn=fxRotate(0.36*sin(time*1.78));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,gold*0.15,0.341);

    let span=boxRange(o,d,vec3f(-0.42,0,-0.16),vec3f(0.42,0.65,0.16));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=toastSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*toastSurface(p+e.xyy).x+e.yyx*toastSurface(p+e.yyx).x+
                            e.yxy*toastSurface(p+e.yxy).x+e.xxx*toastSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=mug(p);
            let a=abs(q.y);
            let panel=fxFold(q.xz,14.0);
            if mat==1 {
                let grain=fbm3(vec3f(154.0*panel.y,7.0*q.y,16.0*panel.z));
                let wood=vec3f(0.83,0.33,0.084)*(0.36+0.8*grain);
                let seam=1.0-smoothstep(0.021,0.024,abs(panel.y));
                col=wood*(0.43+0.72*light)*(0.35+0.65*seam)+gold*rim*0.25;
                let mark=fxFold(q.xz,4.0);
                let crest=length(vec2f(mark.y,q.y))-0.065;
                let gem=mark.y*sign(mark.y)*1.34+a-0.052;
                col+=gold*(0.49*fxGlow(crest,0.0015)+0.59*fxGlow(gem,0.002));
                if gem<0.0 {col+=gold*(0.21+cheers*0.41);}
            }
            if mat==2 && abs(a-0.108)<0.015 {
                let row=abs(panel.y)+abs(a-0.108);
                col+=gold*(0.42*fxGlow(row-0.010,0.0014)+0.38*fxGlow(abs(a-0.108)-0.013,0.001));
            }
            if mat==3 {
                let pore=noise3(q*240.0);
                col=vec3f(0.98,0.89,0.68)*(0.69+0.36*light+0.17*pore)+fizz*rim*0.3;
            }
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var j=0;j<58;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,2));
        let jitter=hash21(vec2f(k,3.22));
        let age=clamp((phase-0.424-jitter*0.068)*3.92,0.0,1.0);
        if age==0.0 || age==1.0 {continue;}
        let dir=fxPolar(k*2.39996);
        let q=dir*(age*(0.18+jitter*0.39+seed*0.14));
        let c=vec3f(q.x,0.504+age*(0.27+seed*0.76-1.36*age),q.y);
        let delta=c-o;
        let rad=(0.0032+0.009*seed)*sin(age*3.14159);
        let b=fxBall(-delta,d,rad);
        if b.y>b.x && b.x<last {
            let n=normalize(d*b.x-delta);
            col=fxBrass(n,d,fizz)+fizz*0.55;
            last=b.x;
        }
        if dot(delta,d)<last && j%3==0 {col+=gold*fxStar(delta,d,0.0036)*sin(age*3.14159);}
    }
    let flare=vec3f(0,0.504,0)-o;
    col+=gold*fxStar(flare,d,0.038)*exp(-abs(phase-0.463)*27.0);
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(toast(ro,normalize(rd+footprint),time) + toast(ro,normalize(rd-footprint),time));
}
