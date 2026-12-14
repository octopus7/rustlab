// Curved arms and a row of recessed studs follow a continuous U-section.
fn horseshoe(p: vec3f, unfurl: f32, t: f32) -> vec2f {
    let a=abs(p.x);
    let h=p.y;
    let bend=min(0.0,h);
    let radius=length(vec2f(a,bend))-0.255+0.069*max(h,0.0);
    let side=abs(radius)-0.042;
    let segment=max(side,max(abs(p.z)-0.026,h-0.171))-0.006;
    let groove=max(abs(radius)-0.019,0.027-abs(p.z));
    let end=fxBox(vec3f(a-0.243,h-0.186,p.z),vec3f(0.057,0.029,0.034))-0.008;
    let iron=min(end,max(segment,-groove));
    let lower=fxFold(vec2f(-p.y,p.x),14.0);
    let stud=length(vec3f(lower.x-0.255,lower.y,abs(p.z)-0.023))-0.015;
    let upper=length(vec3f(radius,h-0.086,abs(p.z)-0.023))-0.015;
    var hit=vec2f(iron,1);
    let rivet=min(max(stud,h-0.031),upper);
    if rivet<hit.x {hit=vec2f(rivet,2);}
    let xy=fxRotate(0.69+0.27*sin(t*1.46))*vec2f(p.x,p.y-0.027);
    let leaf=fxFold(xy,4.0);
    let q=fxRotate(-0.64*(1.0-unfurl))*vec2f(leaf.x,p.z);
    let breadth=0.036+unfurl*0.050;
    let stem=max(abs(leaf.y)-0.77*q.x,q.x-0.103);
    let lobe=min(stem,length(vec2f(abs(leaf.y)-0.034,q.x-0.119))-0.049);
    let distance=max(lobe, abs(q.y+0.031*sin(q.x*23.0)-abs(leaf.y)*0.4)-0.009);
    let green=max(max(distance,-q.x),abs(leaf.y)-breadth)*0.67;
    let hold=length(vec3f(xy,p.z))-0.027;
    if green<hit.x {hit=vec2f(green,3);}
    if hold<hit.x {hit=vec2f(hold,4);}
    return hit;
}

fn fortunate(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract(time*0.242);
    let unfold=smoothstep(0.15,0.46,phase)*(1.0-smoothstep(0.718,0.94,phase));
    let tilt=fxRotate(0.114*cos(1.86*time));
    let yaw=fxRotate(0.34*sin(time*1.92)+6.283185*smoothstep(0.70,0.99,phase));
    let eye=ro-vec3f(0,0.384+0.026*sin(time*2.79),0);
    let u=yaw*eye.xz;
    let v=yaw*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,eye.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let gold=vec3f(1.0,0.68,0.19);
    let jade=vec3f(0.058,0.91,0.36);
    var col=fxFloor(ro,rd,jade*0.17,0.32);
    let span=boxRange(o,d,vec3f(-0.337,-0.331,-0.11),vec3f(0.337,0.258,0.11));
    var t=span.x;
    var last=7.0;
    for(var i=0;i<94 && t<span.y;i++) {
        let p=o+d*t;
        let hit=horseshoe(p,unfold,time);
        if hit.x<0.00038 {
            last=t;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*horseshoe(p+e.xyy,unfold,time).x+e.yyx*horseshoe(p+e.yyx,unfold,time).x+
                 e.yxy*horseshoe(p+e.yxy,unfold,time).x+e.xxx*horseshoe(p+e.xxx,unfold,time).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.63,0.86,0.41))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let k=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.13+0.26*light);
            if k==1 && abs(p.z)<0.029 {
                col*=vec3f(0.29,0.36,0.18);
            }
            if k==1 {
                let band=abs(length(vec2f(p.x,min(0.0,p.y)))-0.255+0.069*max(p.y,0.0));
                col+=gold*(0.096+0.43*fxGlow(band-0.033,0.0016));
                if p.y>0.155 {col+=gold*fxGlow(p.y-0.172,0.0018);}
            }
            if k==2 {col=fxBrass(n,d,vec3f(0.86,0.94,0.99));}
            if k==3 {
                let xy=fxRotate(0.69+0.27*sin(time*1.46))*vec2f(p.x,p.y-0.027);
                let leaf=fxFold(xy,4.0);
                let stripe=abs(fract(27.0*(leaf.x-abs(leaf.y)*0.83))-0.49);
                let lines=1.0-smoothstep(0.011,0.081,stripe);
                col=jade*(0.27+0.36*light+0.15*unfold+0.13*lines+0.11*sin(48.6*leaf.x))+gold*rim*0.35;
                col+=gold*fxGlow(leaf.y,0.0017)*0.33;
            }
            if k==4 {col+=gold*0.59;}
            break;
        }
        t+=hit.x*0.93;
    }
    let star=vec3f(0,0.027,0)-o;
    if dot(star,d)<last+0.036 {col+=gold*fxStar(star,d,0.014)*unfold;}
    let disk=fxPlane(ro,rd,vec3f(0,1,0),0.014);
    if disk>0.0 && disk<last {
        let q=(ro+disk*rd).xz;
        let r=length(q);
        let color=0.57+0.43*cos(vec3f(0.0,2.09,4.19)+r*51.0-time*3.4);
        let ring=exp(-231.0*(r-0.279)*(r-0.279));
        col+=color*ring*(0.19+0.41*unfold);
        col+=gold*fxGlow(abs(r-0.279)-0.063,0.002);
    }
    for(var j=0;j<55;j++){
        let k=f32(j);
        let seed=hash21(vec2f(1,k));
        let age=fract(time*0.44+seed);
        let angle=k*2.39996+1.9*age;
        let p=fxPolar(angle)*(0.25+0.13*hash21(vec2f(k,14)));
        let center=vec3f(p.x,0.071+age*0.608,p.y);
        let delta=center-ro;
        if dot(delta,rd)<last {
            col+=mix(gold,jade,seed)*fxStar(delta,rd,0.0018+0.003*seed)*sin(age*3.14159);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(fortunate(ro,normalize(rd+footprint),time) + fortunate(ro,normalize(rd-footprint),time));
}
