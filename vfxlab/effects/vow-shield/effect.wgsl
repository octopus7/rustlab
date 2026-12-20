const gold=vec3f(0.98,0.65,0.19);
const froth=vec3f(0.24,0.94,0.96);
const ink=vec3f(0.52,0.07,0.73);

// Straight shoulders, scalloped top, a bowed field and a recessed boss.
fn rim(q:vec2f)->f32 {
    let x=abs(q.x);
    let crown=0.242-0.054*smoothstep(0.0,0.181,x);
    let point=-0.304+0.56*x+2.7*x*x;
    return max(x-0.213,max(q.y-crown,(point-q.y)*0.56));
}
fn shape(p:vec3f)->vec2f {
    let z=p.z+p.x*p.x*1.32;
    let outer=rim(p.xy);
    let face=max(outer,abs(z)-0.011);
    let frameD=max(abs(outer+0.011)-0.011,abs(z)-0.022);
    let symbol=vec2f(abs(p.x),p.y-0.037);
    let chevron=max(abs(symbol.y+0.192-symbol.x*0.89)-0.009,symbol.x-0.122);
    let tail=symbol.x+0.49*abs(symbol.y+0.096)-0.052;
    let bar=min(chevron,tail);
    let raised=max(bar,abs(z)-0.022);
    let sun=fxFold(symbol,12.0);
    let rays=max(0.045-sun.x,abs(sun.y)+0.46*(sun.x-0.133));
    let crest=max(rays,abs(z)-0.018);
    let band=length(vec2f(length(symbol)-0.064,abs(z)-0.023))-0.008;
    let boss=length(vec3f(symbol,abs(z)-0.012))-0.059;
    let goldD=min(frameD,min(raised,min(crest,band)));
    var hit=vec2f(face,1.0);
    if goldD<hit.x {hit=vec2f(goldD,2.0);}
    if boss<hit.x {hit=vec2f(boss,3.0);}
    return vec2f(0.72*hit.x,hit.y);
}

fn resolve(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let age=fract((t+0.29)/1.91)*1.91;
    let blast=smoothstep(0.0,0.052,age)*(1.0-smoothstep(0.082,0.77,age));
    let orient=fxRotate(0.44+0.14*cos(1.7*t)-0.092*blast);
    let v=ro-fxCenter-vec3f(0,0.047+0.015*sin(3.3*t),0);
    let u=orient*v.xz;
    let r=orient*rd.xz;
    let o=vec3f(u.x,v.y,u.y+0.046+blast*0.052);
    let d=vec3f(r.x,rd.y,r.y);
    var col=fxFloor(ro,rd,froth*(0.073+0.147*blast),0.31);
    var depth=9.0;
    let box=boxRange(o,d,vec3f(-0.24,-0.32,-0.13),vec3f(0.24,0.26,0.13));
    var k=box.x;
    for(var i=0;i<88 && k<box.y;i++){
        let p=o+k*d;
        let h=shape(p);
        if h.x<0.00042 {
            depth=k;
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*shape(p+e.xyy).x+e.yyx*shape(p+e.yyx).x+e.yxy*shape(p+e.yxy).x+e.xxx*shape(p+e.xxx).x);
            let lacquer=vec3f(0.047,0.162,0.49);
            let dist=rim(p.xy);
            let braid=0.74+0.23*cos(64.0*p.x)*sin(54.0*p.y);
            col=fxBrass(n,d,lacquer)*0.64+lacquer*0.27*braid;
            if h.y>1.5 {col=fxBrass(n,d,gold)*(0.75+0.46*noise3(p*120.0));}
            if h.y>2.5 {
                col=fxBrass(n,d,froth*0.57)+froth*(0.36+0.5*blast);
            }
            let etch=abs(dist+0.032);
            col+=froth*fxGlow(etch,0.00155)*(0.46+0.41*sin(6.0*t+10.0*p.x));
            col+=gold*fxGlow(dist+0.010,0.006)*(0.22+blast);
            break;
        }
        k+=0.84*h.x;
    }
    let center=vec3f(0,0.015,-0.30);
    let radius=0.48;
    let cap=fxBall(o-center,d,radius);
    let spot=vec3f(0.091,0.09,0.165);
    for(var i=0;i<2;i++){
        let depthHere=cap[i];
        if cap.x>cap.y || depthHere>depth {continue;}
        let p=o+d*depthHere;
        let edge=length((p-center).xy);
        if p.z<0.002 || edge>0.375 {continue;}
        let packet=length(p-spot);
        let pulse=fxGlow(packet-0.52*age,0.0065);
        let sector=fxFold(fxRotate(0.46*t)*(p-center).xy,24.0);
        let mark=abs(abs(sector.x-0.325)+abs(sector.y)*0.84-0.011);
        let sheen=fxGlow(edge-0.348,0.003)*0.66+0.22*fxGlow(edge-0.325,0.0019);
        col+=gold*fxGlow(mark,0.0017)*(0.6+0.27*sin(sector.z*1.0472+t*1.73));
        let ripple=pow(0.5+0.5*cos(84.0*packet-age*31.0),5.0);
        let fade=1.0-smoothstep(0.352,0.373,edge);
        col+=froth*fade*(sheen+0.73*pulse+0.14*ripple*blast);
        col+=vec3f(0.08,0.16,0.66)*0.29*fade*exp(-12.0*packet);
    }
    for(var i=0;i<31;i++){
        let f=f32(i);
        let rate=hash21(vec2f(f,6.71));
        let dir=fxPolar(2.40*f+t*0.27);
        let l=age*(1.04+0.47*rate);
        let burst=dir*l*(0.195+rate*0.123);
        let p=spot+vec3f(burst,0.163*l);
        let b=fxTrail(o,d,p,mix(spot,p,0.85));
        if b.z<depth && l<1.0 {
            col+=mix(froth,gold,rate)*fxGlow(b.x,0.0029)*(1.0-b.y*0.86)*(1.0-l)*smoothstep(0.0,0.25,l);
        }
        let approach=1.91-age;
        if approach<0.85 {
            let radial=0.092*sqrt(approach);
            let axis=spot+vec3f(0.078,-0.032,0.219)*approach;
            let incoming=axis+vec3f(dir*radial,0.0);
            let s=fxTrail(o,d,incoming,incoming+vec3f(0.011,-0.004,0.027));
            if s.z<depth {
                col+=ink*(1.0-smoothstep(0.46,0.85,approach))*fxGlow(s.x,0.0045)*(1.0-0.66*s.y)*0.55;
            }
        }
    }
    let approach=1.91-age;
    if approach<0.85 {
        let axis=spot+vec3f(0.078,-0.032,0.219)*approach;
        let spark=vec3f(0.86,0.28,0.97);
        let fade=1.0-smoothstep(0.46,0.85,approach);
        if dot(axis-o,d)<depth {
            col+=spark*fxStar(axis-o,d,0.0065)*fade;
            col+=ink*fxGlow(fxRay(axis-o,d),0.022)*fade;
        }
    }
    if dot(spot-o,d)<depth {
        col+=vec3f(0.67,0.94,1.0)*blast*fxStar(spot-o,d,0.026);
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let x=dpdx(rd);
    let y=dpdy(rd);
    return (resolve(ro,normalize(rd+0.29*x+0.13*y),time)
          + resolve(ro,normalize(rd-0.21*x+0.22*y),time)
          + resolve(ro,normalize(rd-0.16*x-0.32*y),time))/3.0;
}
