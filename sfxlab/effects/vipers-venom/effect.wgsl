fn sway(y: f32, t: f32) -> vec2f {
    let h=clamp((y-0.11)*2.36,0.0,1.0);
    return vec2f(0.068*sin(1.72*t-4.2*y), 0.027*cos(2.1*t-9.3*y) - 0.111*sin(3.14*h));
}

fn venomHead(p: vec3f,t: f32) -> vec3f {
    let neck=sway(0.54,t);
    return p-vec3f(neck.x,0.541+0.018*sin(2.67*t),neck.y+0.066);
}

fn serpent(p: vec3f,t: f32) -> vec2f {
    let spine=p.xz-sway(p.y,t);
    let radius=0.047+0.031*max(0.0,0.6-p.y);
    let body=max(length(spine)-radius,abs(p.y-0.303)-0.229)*0.55;
    let turn=atan2(p.z,p.x);
    let radial=length(p.xz);
    let ring=length(vec2f(radial-(0.201+0.02*sin(turn*2.0+t)),
            p.y-0.064-0.009*sin(3.0*turn-1.4*t)))-0.052;
    let inner=length(vec2f(radial-0.104,p.y-0.103-0.014*sin(turn*2.0+t)))-0.059;
    let h=venomHead(p,t);
    let q=vec3f(abs(h.x),h.y,h.z);
    let width=0.444+0.41*smoothstep(0.098,0.253,-h.y);
    let crest=length(vec3f(h.x*width,h.y*0.465+0.055,(h.z+0.104-0.47*h.y)*1.31))-0.086;
    let hood=crest*0.52;
    let neck=length(vec3f(h.x,h.y*0.41+0.027,h.z+0.064-0.63*h.y))-0.059;
    let skull=length(vec3f(h.x,h.y*1.36,h.z*0.72))-0.093+max(0.0,h.z*0.29);
    let jaw=length(vec3f(q.x,q.y*2.23+0.131,(q.z-0.01)*0.61))-0.060;
    let eye=length(vec3f(q.x-0.062,1.1*(q.y-0.008),q.z-0.061))-0.019;
    let f=clamp((-h.y-0.022)/0.075,0.0,1.0);
    let fang=fxRod(q,vec3f(0.042,-0.022,0.067),vec3f(0.036,-0.097,0.101))-0.011*(1.04-f);
    let flick=0.63+0.33*sin(t*5.73);
    let tip=vec3f(0.0,-0.049,0.057);
    let fork=tip+vec3f(0.0,-0.031,0.108)*flick;
    let tongue=min(fxRod(h,tip,fork)-0.004,
                   fxRod(q,fork,fork+vec3f(0.017,-0.04,0.035)*flick)-0.002);
    let skin=min(min(min(0.68*skull,0.42*jaw),min(hood,0.68*neck)),min(body,min(ring,inner)));
    var hit=vec2f(skin,1);
    if eye<hit.x {hit=vec2f(eye,2);}
    if fang<hit.x {hit=vec2f(fang,3);}
    if tongue<hit.x {hit=vec2f(tongue,4);}
    return hit;
}

fn venomRay(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let venom=vec3f(0.69,1.0,0.064);
    var c=fxFloor(ro,rd,venom*0.086,0.37);
    let box=boxRange(ro,rd,vec3f(-0.33,0.0,-0.33),vec3f(0.33,0.68,0.33));
    var s=box.x;
    var limit=10.0;
    if rd.y<0.0 {
        let p=ro-rd*(ro.y/rd.y);
        let pool=length(p.xz)+0.061*(fbm3(p*15.0+vec3f(0,t,0))-0.5);
        let ripple=fxGlow(pool-0.324,0.002);
        let swirl=0.5+0.5*sin(147.0*pool-7.34*t+fbm3(p*18.0)*5.3);
        c+=venom*(0.68*ripple+(0.081+0.29*swirl)*(1.0-smoothstep(0.31,0.326,pool)));
    }
    for(var i=0;i<122 && s<box.y;i++){
        let p=ro+rd*s;
        let d=serpent(p,t);
        if d.x<0.00044 {
            limit=s;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*serpent(p+e.xyy,t).x+e.yyx*serpent(p+e.yyx,t).x
                          +e.yxy*serpent(p+e.yxy,t).x+e.xxx*serpent(p+e.xxx,t).x);
            let h=venomHead(p,t);
            let head=vec3f(abs(h.x),h.y,h.z);
            let fresnel=pow(1.0-clamp(-dot(rd,n),0.0,1.0),2.2);
            let light=0.54+0.46*dot(n,normalize(vec3f(-0.37,0.92,0.43)));
            let key=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(0.23,0.81,0.52)))),21.0);
            let col=vec3f(0.11,0.48,0.20);
            let ridge=abs(sin(137.0*p.x+92.0*p.z)*sin(167.0*p.y-36.0*p.z+sin(p.x*135.0)));
            c=mix(vec3f(0.022,0.104,0.13),col,ridge*0.78+0.19);
            if p.y<0.17 && length(p.xz)>0.044 {
                let loops=pow(abs(cos(atan2(p.z,p.x)*14.0+14.0*p.y)),8.0);
                c+=vec3f(0.41,0.53,0.025)*loops;
            }
            if h.y< -0.037 && h.y> -0.24 && head.x>0.069 {
                let seal=length(vec2f(head.x-0.129,0.81*(head.y+0.104)));
                c+=venom*0.74*fxGlow(seal-0.029,0.0034);
                c+=venom*exp(-3120.0*seal*seal);
            }
            let bellyAnchor=mix(sway(p.y,t).x,sway(0.54,t).x,smoothstep(0.29,0.46,p.y));
            let belly=smoothstep(0.14,0.19,p.y)*(1.0-smoothstep(-0.079,-0.044,h.y))
                *smoothstep(0.24,0.88,n.z)*(1.0-smoothstep(0.030,0.053,abs(p.x-bellyAnchor)));
            c=mix(c,vec3f(0.75,0.8,0.12)*(0.64+0.17*sin(p.y*253.0)),belly);
            c=c*(0.24+light)+vec3f(0.38)*key+venom*0.39*fresnel;
            if d.y>1.5 {
                let pupil=abs(head.x-0.067)+abs(head.y-0.01)*0.16;
                c=vec3f(1.55,0.53,0.036)*smoothstep(0.003,0.005,pupil)+key+fresnel*0.31;
            }
            if d.y>2.5 {c=vec3f(1.0,0.93,0.68)*(0.65+0.5*light);}
            if d.y>3.5 {c=vec3f(1.0,0.11,0.18)*(0.69+0.31*light);}
            break;
        }
        s+=d.x*0.91;
    }
    for(var k=0;k<2;k++){
        let side=select(-1.0,1.0,k==1);
        let age=fract(t*1.84+f32(k)*0.45);
        let delay=max(0.0,age-0.32)*0.54;
        let center=-venomHead(vec3f(0.0),t-delay)+vec3f(0.036*side,-0.095-3.56*delay*delay,0.1+delay*0.26);
        let delta=center-ro;
        if dot(delta,rd)<limit {
            let glow=fxGlow(fxRay(delta,rd),0.009*smoothstep(-0.07,0.34,age));
            c+=venom*glow*1.21*(1.0-smoothstep(0.83,1.0,age));
        }
    }
    for(var j=0;j<48;j++){
        let f=f32(j);
        let age=fract(f*0.618+0.51*t);
        let q=fxPolar(f*2.41+age*0.88)*(0.24+0.072*hash21(vec2f(f,9.4)));
        let delta=vec3f(q.x,age*(0.24+0.29*hash21(q)),q.y)-ro;
        if dot(delta,rd)<limit {
            c+=venom*fxGlow(fxRay(delta,rd),0.0034)*sin(3.14*age)*0.84;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.235*(dpdx(rd)+dpdy(rd));
    return 0.5*(venomRay(ro,normalize(rd+shift),time)+venomRay(ro,normalize(rd-shift),time));
}
