// An asymmetric, five-lobed apple. Gold propagates through the same material
// coordinates as the skin so a frozen frame can be inspected from behind.
fn orchardShape(p: vec3f) -> vec2f {
    let a=atan2(p.z,p.x);
    let r=length(p.xz);
    let dimple=exp(-146.0*r*r);
    let rib=cos(5.0*a+1.3*p.y)*smoothstep(0.009,0.09,r);
    let radius=0.215+0.091*p.y+(0.005+0.009*abs(p.y))*rib;
    let fruit=0.63*(length(vec3f(p.x,p.y*1.067,p.z))-radius+0.061*dimple);
    let stem=fxRod(p,vec3f(0,0.14,0),vec3f(-0.037,0.279,0.017))-0.011;
    let q=p-vec3f(-0.031,0.245,0.012);
    let u=clamp(q.x/0.216,0.0,1.0);
    let blade=sin(3.14159*u);
    let span=abs(q.z+0.024*u);
    let plane=q.y-0.041*u-0.043*blade+0.38*span+q.z*0.44;
    let leaf=max(max(-q.x,q.x-0.216),max(abs(plane)-0.0036,span-0.057*blade))*0.59;
    var res=vec2f(fruit,1);
    if stem<res.x {res=vec2f(stem,2);}
    if leaf<res.x {res=vec2f(leaf,3);}
    return res;
}

fn gilt(p: vec3f, t: f32) -> f32 {
    return p.y+0.27*p.x+0.08*p.z+0.053*(fbm3(p*17.0+vec3f(t*0.3))-0.5)
           +0.34*sin(1.41*t-2.85);
}

fn fruitRay(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.32*sin(0.85*t)-0.13);
    let lift=0.29+0.024*sin(2.11*t);
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-lift,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let sun=vec3f(1.0,0.67,0.19);
    let domain=boxRange(o,d,vec3f(-0.24,-0.24,-0.24),vec3f(0.25,0.35,0.24));
    var s=domain.x;
    var dist=8.0;
    var color=fxFloor(ro,rd,vec3f(0.20,0.092,0.012),0.32);
    if rd.y<0.0 {
        let ground=(ro-rd*ro.y/rd.y).xz;
        let r=length(ground);
        color*=0.16+0.84*smoothstep(0.044,0.25,r);
        let angle=atan2(ground.y,ground.x);
        let ripple=0.204+0.071*(0.5+0.5*sin(3.0*t));
        color+=sun*0.23*fxGlow(r-ripple,0.0022)*(0.61+0.35*sin(6.0*angle+3.5*t));
    }
    for(var i=0;i<96 && s<domain.y;i++) {
        let p=o+d*s;
        let h=orchardShape(p);
        if h.x<0.00040 {
            dist=s;
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*orchardShape(p+e.xyy).x + e.yyx*orchardShape(p+e.yyx).x
                     +e.yxy*orchardShape(p+e.yxy).x+e.xxx*orchardShape(p+e.xxx).x);
            let key=normalize(vec3f(-0.8,1.12,0.65));
            let lambert=max(0.0,dot(n,key));
            let reflection=reflect(d,n);
            let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),3.0);
            let spec=pow(max(dot(reflection,key),0.0),43.0);
            let tone=noise3(p*283.0);
            let grain=fbm3(p*vec3f(46,8,46));
            var natural=mix(vec3f(0.69,0.006,0.017),vec3f(0.99,0.137,0.032),grain);
            natural+=vec3f(1.0,0.64,0.3)*smoothstep(0.78,0.96,tone)*0.44;
            if h.y>1.5 {natural=vec3f(0.35,0.16,0.055)*(0.7+0.7*grain);}
            if h.y>2.5 {
                let z=p.z-0.012+0.024*(p.x+0.031)/0.216;
                let vein=abs(sin(138.0*(p.x-0.65*abs(z))));
                natural=vec3f(0.16,0.55,0.037)+vec3f(0.32,0.30,0.05)*(0.32*exp(-vein*5.0)+exp(-abs(z)*460.0));
            }
            let light=0.36+0.69*lambert;
            natural=natural*light+vec3f(0.46,0.33,0.29)*spec+vec3f(0.15,0.079,0.12)*rim;
            let hammered=normalize(n+0.038*(vec3f(grain,tone,0.5)-0.5));
            var metal=fxBrass(hammered,d,sun)*(0.91+0.13*tone);
            metal+=sun*(0.28*lambert+0.41*exp(-abs(reflection.y+0.32)*17.0));
            let cut=gilt(p,t);
            let fire=fxGlow(cut,0.0038);
            color=mix(metal,natural,smoothstep(-0.006,0.006,cut));
            color+=vec3f(1.0,0.82,0.27)*fire*1.27+vec3f(1.0,0.41,0.01)*exp(-31.0*abs(cut))*0.64;
            break;
        }
        s+=h.x*0.87;
    }
    for(var j=0;j<62;j++) {
        let f=f32(j);
        let phase=fract(f*0.6137+0.94*t);
        let shift=hash21(vec2f(f,14.37));
        let u=fxPolar(f*2.403+0.53*phase+2.07*shift);
        let y=-0.34*sin(1.41*t-2.85-0.31*phase);
        let r=sqrt(max(0.0,0.049-y*y))+0.14*phase*shift;
        let p=vec3f(r*u.x,y-0.25*r*u.x+0.113*phase*shift,r*u.y);
        let delta=p-o;
        if dot(delta,d)<dist {
            let fade=sin(phase*3.14159)*(1.0-smoothstep(0.184,0.239,abs(y)));
            let width=0.0011+0.0025*pow(hash21(vec2f(f,3.1)),3.0);
            color+=sun*fxStar(delta,d,width)*fade;
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=(dpdx(rd)-dpdy(rd))*0.23;
    return 0.5*(fruitRay(ro,normalize(rd+shift),time)+fruitRay(ro,normalize(rd-shift),time));
}
