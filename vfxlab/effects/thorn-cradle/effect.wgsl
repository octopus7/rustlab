// Growing briars are swept along five helices. Each instance has a staggered
// tip, thorn spacing and phase. The radial offset weaves between neighbours.
fn cage(p: vec3f, t: f32) -> vec2f {
    let h=clamp(p.y/0.694,0.0,1.0);
    let open=0.5+0.5*sin(t*1.94);
    let rise=0.90+0.10*cos(t*1.94);
    let base=fxRotate(-h*2.86+0.23*sin(4.3*h-1.94*t))*p.xz;
    let section=fxFold(base,5.0);
    let seed=section.z*2.4;
    let s=0.5+0.5*sin(7.0*h+seed);
    let radius=0.064+0.20*sin(h*3.14)+0.17*open*h*h+0.027*s;
    let knot=vec2f(section.x-radius,section.y);
    let tip=0.69*rise-0.011*sin(seed);
    let girth=max(0.0,(0.037-0.027*h+0.005*s)*smoothstep(0.0,0.069,tip-p.y));
    let stalk=max(length(knot)-girth, max(-p.y,p.y-tip));
    let brace=length(knot-fxPolar(22.0*h+seed)*girth*0.83)-0.28*girth;
    var body=vec2f(min(stalk,max(brace, max(-p.y,p.y-tip))),1.0);
    let node=round((p.y-0.083)/0.082-seed*0.06);
    let anchor=(node+seed*0.06)*0.082+0.058;
    if anchor>0.060 && anchor<tip-0.065 {
        let nh=anchor/0.694;
        let theta=nh*2.86-0.23*sin(4.3*nh-1.94*t)+fxTau*section.z/5.0;
        let na=0.064+0.20*sin(nh*3.14)+0.17*open*nh*nh+0.0135*(1.0+sin(7.0*nh+seed));
        let delta=fxRotate(-theta)*p.xz-vec2f(na,0.0);
        let pos=vec3f(delta.x,p.y-anchor,delta.y);
        let wind=vec3f(0.067+0.014*s,0.051,0.030*cos(3.14*node));
        let f=clamp(dot(pos,wind)/dot(wind,wind),0.0,1.0);
        let barb=length(pos-wind*f)-0.025*pow(1.0-f,1.14);
        if barb<body.x {body=vec2f(barb,2.0+f);}
    }
    let q=p-vec3f(0,0.357+0.033*sin(t*2.62),0);
    let rhomb=fxFold(fxRotate(-0.58*t-0.6*q.y)*q.xz,7.0);
    let pulse=0.022*pow(0.5+0.5*sin(t*5.3),4.0);
    let ruby=max(rhomb.x-0.103-pulse, rhomb.x+abs(q.y-0.015)*0.71-0.116-pulse);
    if ruby<body.x {body=vec2f(ruby,4.0);}
    let bud=fxFold(p.xz,11.0);
    let cap=length(vec3f(0.136*abs(bud.x-0.108),p.y-0.009-1.9*(bud.x-0.044)*(bud.x-0.044),0.65*bud.y))-0.017;
    let soil=length(vec2f(length(p.xz),p.y*2.7))-0.132;
    if cap<body.x {body=vec2f(cap,5.0);}
    if soil*0.35<body.x {body=vec2f(soil*0.35,6.0);}
    return vec2f(body.x*0.46,body.y);
}

fn thicket(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let warm=vec3f(1.0,0.15,0.065);
    let eye=vec3f(0,0.357+0.033*sin(t*2.62),0);
    let pulse=0.70+0.40*pow(0.5+0.5*sin(5.3*t),4.0);
    let bounds=boxRange(ro,rd,vec3f(-0.49,0,-0.49),vec3f(0.49,0.75,0.49));
    var distance=bounds.x;
    var stop=10.0;
    var rgb=fxFloor(ro,rd,warm*0.18,0.37);
    for(var i=0; i<132 && distance<bounds.y;i++){
        let p=ro+rd*distance;
        let m=cage(p,t);
        if m.x<0.00032 {
            stop=distance;
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*cage(p+e.xyy,t).x+e.yyx*cage(p+e.yyx,t).x
                    +e.yxy*cage(p+e.yxy,t).x+e.xxx*cage(p+e.xxx,t).x);
            let diffuse=max(0.0,dot(n,normalize(vec3f(-0.8,0.72,0.45))));
            let edge=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.4);
            let caustic=max(0.0,dot(n,normalize(eye-p)));
            let grain=noise3(p*164.0);
            let tendril=mix(vec3f(0.031,0.14,0.106),vec3f(0.38,0.67,0.22),grain*diffuse);
            rgb=tendril + vec3f(0.46,0.75,0.42)*edge + warm*caustic*0.79*pulse;
            rgb+=vec3f(0.68,0.93,0.17)*exp(-288.0*abs(p.y-0.694*fract(t*0.54)));
            if m.y>1.5 {
                rgb=fxBrass(n,rd,mix(vec3f(0.72,0.28,0.12),vec3f(1.0,0.80,0.41),clamp(m.y-2.0,0.0,1.0)));
            }
            if m.y>3.5 {
                let gem=fxBrass(n,rd,vec3f(0.93,0.029,0.084));
                let dust=fbm3(64.0*p+vec3f(0,-t,0));
                rgb=gem+vec3f(0.88,0.045,0.13)*(dust+edge)*pulse;
                rgb+=vec3f(0.84,0.20,0.075)*fxGlow(abs(p.y-eye.y-0.015)-0.017,0.0018);
            }
            if m.y>4.5 {
                let veins=fxFold(p.xz,11.0);
                rgb=tendril*(0.46+0.49*diffuse)+vec3f(0.53,0.68,0.12)*fxGlow(veins.y,0.0017)*0.56;
                if m.y>5.5 {rgb=tendril*0.38;}
            }
            break;
        }
        distance+=m.x;
    }
    let heart=fxRay(eye-ro,rd);
    rgb+=warm*0.33*pulse*exp(-heart*heart*32.0)*smoothstep(-0.32,0.0,stop-dot(eye-ro,rd));
    for (var i=0; i<43; i++){
        let f=f32(i);
        let a=fract(f*0.58+t*0.28);
        let xz=fxPolar(7.22*f+3.1*a)*(0.14+0.23*hash21(vec2f(f,1.9)));
        let delta=vec3f(xz.x,a*0.71,xz.y)-ro;
        if dot(delta,rd)<stop {
            rgb+=vec3f(1.0,0.47,0.10)*fxGlow(fxRay(delta,rd),0.0029)*sin(a*3.14159);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=(dpdx(rd)-dpdy(rd))*0.23;
    return 0.5*(thicket(ro,normalize(rd+delta),time)+thicket(ro,normalize(rd-delta),time));
}
