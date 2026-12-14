// The wing is built in a hinged frame. Feathers fan out one by one
// along a circle centred on the shoulder rather than lying in a flat card.
fn feathers(p:vec3f, t:f32)->vec2f {
    let angle=0.27+0.84*sin(4.2*t);
    let q=fxRotate(-angle)*(vec2f(abs(p.x),p.y)-vec2f(0.09,0.018));
    let alpha=clamp(round((atan2(q.y,q.x)+1.07)/0.168),0.0,7.0);
    let blade=fxRotate(1.07-0.168*alpha)*q;
    let lengthF=0.23+alpha*0.014;
    let bulge=sin(2.8*clamp(blade.x/lengthF,0.0,1.0));
    let w=vec3f(blade.x-0.54*lengthF,blade.y,p.z+0.024-0.009*alpha+blade.y*0.35);
    let shell=fxBox(w,vec3f(0.39*lengthF,0.012*bulge+0.006,0.005))-0.005;
    let tip=max(max(abs(w.x-0.416*lengthF)-0.064*lengthF, abs(w.y)+0.52*(w.x-0.48*lengthF)),abs(w.z)-0.005);
    let edge=length(vec2f(w.y,w.z-0.008))-0.0025;
    let strip=max(edge,abs(w.x)-lengthF*0.41);
    let shoulder=length(vec3f(q,p.z))-0.052;
    let main=min(shoulder,min(shell,tip));
    return select(vec2f(main,1),vec2f(strip,2),strip<main);
}

fn bird(p:vec3f,t:f32)->vec2f {
    let headTurn=fxRotate(0.54*sin(1.7*t+0.1));
    let b=headTurn*p.xz;
    let face=vec3f(abs(b.x),p.y-0.111,b.y);
    let head=length(vec3f(face.x*0.80,face.y,face.z))-0.11;
    let eye=vec3f(face.x-0.066,face.y-0.001,face.z-0.091);
    let hood=length(eye)-0.067;
    let bead=length(eye-vec3f(0,0,0.033))-0.043;
    let ring=length(vec2f(length(eye.xy)-0.055,eye.z-0.042))-0.009;
    let beak=dot(abs(face-vec3f(0,-0.049,0.139)),vec3f(1.12,0.67,0.83))-0.037;
    let ear=fxRod(face,vec3f(0.058,0.064,0),vec3f(0.144,0.142,-0.009))-0.076+0.49*face.y;
    let body=length(vec3f(p.x,(p.y+0.064)*0.71,p.z))-0.11;
    let breast=length(p-vec3f(0,-0.061,0.043))-0.079;
    let waist=length(vec2f(length(p.xz)-0.092,p.y+0.136))-0.009;
    let claw=length(vec3f(abs(p.x)-0.061,p.y+0.187,p.z-0.041))-0.028;
    let wing=feathers(p,t);
    let shell=min(min(min(head,hood),min(body,breast)),ear*0.70);
    let trim=min(min(ring,beak*0.61),min(claw,waist));
    var hit=select(vec2f(shell,1),vec2f(trim,2),trim<shell);
    if bead<hit.x {hit=vec2f(bead,3);}
    if wing.x<hit.x {hit=wing;}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let center=fxCenter+vec3f(0,0.038+0.034*cos(4.2*t),0);
    let o=(ro-center)*1.045;
    let d=rd;
    let span=boxRange(o,d,vec3f(-0.44,-0.405,-0.16),vec3f(0.44,0.43,0.193));
    var depth=span.x;
    var limit=50.0;
    let amber=vec3f(1.0,0.57,0.11);
    let dusk=vec3f(0.067,0.26,0.45);
    var col=fxFloor(ro,rd,amber*0.12,0.29);
    for(var i=0;i<109 && depth<span.y;i++){
        let p=o+depth*d;
        let shape=bird(p,t);
        if shape.x<0.00054 {
            let e=vec2f(0.00082,-0.00082);
            let n=normalize(e.xyy*bird(p+e.xyy,t).x+e.yxy*bird(p+e.yxy,t).x
                   +e.yyx*bird(p+e.yyx,t).x+e.xxx*bird(p+e.xxx,t).x);
            let metal=select(dusk,amber,shape.y==2);
            col=fxBrass(n,d,metal)*(0.76+0.26*max(0.0,n.y));
            let q=fxRotate(0.54*sin(1.7*t+0.1))*p.xz;
            if p.y>0.135 && abs(q.x)<0.112 && shape.y==1 {
                let g=abs(abs(q.x)*0.67+p.y-0.197);
                col+=amber*fxGlow(g,0.0022);
            }
            if shape.y==3 {
                let r=length(vec2f(abs(q.x)-0.066,p.y-0.112));
                col=vec3f(0.019,0.021,0.055)+amber*fxGlow(r-0.024,0.008);
                col+=vec3f(1.0,0.96,0.73)*pow(max(0.0,dot(n,normalize(vec3f(-0.2,0.38,0.91)))),43);
            }
            if shape.y==1 && abs(p.z)>0.062 && p.y<0.0 && abs(p.x)<0.102 {
                let crest=length(vec2f(p.x,p.y+0.066));
                col+=amber*fxGlow(crest-0.042,0.0023);
                col+=amber*fxGlow(crest,0.012)*(0.74+0.24*cos(t*5.0));
            }
            if abs(p.x)>0.147 && shape.y==1 {
                let r=length(vec2f(abs(p.x)-0.09,p.y-0.018));
                let rim=abs(r-0.193+0.016*sin(t*4.2));
                col+=amber*fxGlow(rim,0.0023)*0.8;
                col+=vec3f(0.086,0.66,0.97)*fxGlow(r-0.171+0.024*sin(t*4.2),0.0045);
            }
            limit=depth;
            break;
        }
        depth+=shape.x*0.61;
    }
    for(var i=0;i<48;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,0.4));
        let age=fract(0.69*t+f*0.618);
        let s=select(-1.0,1.0,i%2==0);
        let angle=0.27+0.84*sin(4.2*(t-age*1.45));
        let tip=fxPolar(angle-0.75*seed)*(0.23+0.074*seed);
        let pos=vec3f(s*(0.09+tip.x-age*0.09),tip.y+0.018-age*0.43,0.14*age*cos(f));
        let delta=pos-o;
        if dot(delta,d)<limit {
            let fade=smoothstep(0.0,0.08,age)*(1.0-smoothstep(0.11,0.72,age));
            col+=amber*fade*fxStar(delta,d,0.002+0.0028*seed);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
