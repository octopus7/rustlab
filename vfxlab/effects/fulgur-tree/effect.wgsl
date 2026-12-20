struct State {
    depth: f32,
    color: vec3f,
    aura: vec3f
}

// Taper a trunk or branch toward its bud. The current moves through height
// rather than local segment coordinates to stay continuous at every fork.
fn wood(s:ptr<function,State>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,r1:f32,r2:f32,t:f32) {
    let ray=fxTrail(o,d,a,b);
    if ray.x>r1+0.044 || ray.z>(*s).depth+r1 {return;}
    let r=mix(r1,r2,ray.y);
    let height=mix(a.y,b.y,ray.y);
    let front=exp(-125.0*pow(abs(fract(height*1.16-timeOffset(t))-0.5),2.0));
    let distal=smoothstep(0.17,0.64,height);
    let ink=mix(vec3f(0.65,0.11,0.014),vec3f(0.12,0.71,0.99),distal);
    let charge=front+distal*0.66;
    let edge=ray.x-r;
    let bloom=ink*charge*(0.18+0.32*front)*exp(-abs(edge)*119.0);
    (*s).aura+=bloom;
    if ray.x<r {
        let distance=ray.z-sqrt(max(0.0,r*r-ray.x*ray.x));
        if distance<(*s).depth {
            let normal=normalize(o+d*distance-mix(a,b,ray.y));
            let rim=pow(1.0-clamp(dot(-d,normal),0.0,1.0),1.8);
            let bark=0.55+0.45*noise3(vec3f(normal.x*5.0,height*38.0,normal.z*5.0));
            let coat=fxBrass(normal,d,vec3f(0.42,0.22,0.09))*bark+vec3f(0.12,0.046,0.03)*bark;
            (*s).color=coat+ink*charge*(0.48+0.97*rim)+vec3f(1.0,0.71,0.21)*front*0.39;
            (*s).depth=distance;
        }
    }
}

fn timeOffset(t:f32)->f32 {return 0.70*t+0.71;}

fn bud(s:ptr<function,State>,o:vec3f,d:vec3f,pos:vec3f,t:f32,k:f32) {
    let offset=pos-o;
    if dot(offset,d)>(*s).depth+0.007 {return;}
    let cycle=sin(k*22.41+t*3.1);
    let size=0.0038+cycle*0.0016;
    let tint=mix(vec3f(0.15,0.69,1),vec3f(0.96,0.91,0.46),smoothstep(0.81,1.0,cycle));
    (*s).aura+=tint*fxStar(offset,d,size)*(0.82+0.24*cycle);
}

fn treeRay(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    var s=State(100.0,fxFloor(ro,rd,vec3f(0.13,0.066,0.093),0.31),vec3f(0));
    let pulse=time*0.91;
    let wind=vec2f(0.029*cos(pulse),0.047*sin(pulse));
    let base=vec3f(0.017,0.016,-0.004);
    for(var j=0;j<11;j++) {
        let k=f32(j);
        var a=base;
        let v=fxPolar(k*2.40);
        let side=vec2f(-v.y,v.x);
        for(var i=1;i<=5;i++) {
            let u=f32(i)/5.0;
            let radius=u*(0.12+0.18*hash21(vec2f(k,9)));
            let xz=v*radius+side*sin(9.0*u+k*5.7)*radius*0.23;
            let b=vec3f(xz.x,0.005+0.05*(1.0-u)*(1.0-u),xz.y);
            wood(&s,ro,rd,a,b,0.026*(1.21-u),0.026*(1.03-u),time);
            a=b;
        }
    }
    var trunk=base;
    for(var i=1;i<=7;i++){
        let f=f32(i);
        let u=f/7.0;
        let p=vec3f(0.027*sin(7.0*u)+u*wind.x,0.021+0.314*u,0.023*cos(6.1*u)+u*wind.y);
        wood(&s,ro,rd,trunk,p,0.048-0.021*u,0.044-0.021*u,time);
        trunk=p;
        if i<3 {continue;}
        for(var j=0;j<2;j++){
            let k=f*2+f32(j);
            let radial=fxPolar(k*2.397);
            let direction=vec2f(-radial.y,radial.x);
            let rise=0.248+0.034*cos(k*18.3);
            let run=0.28-0.14*pow(u,3.0);
            var a=trunk;
            for(var n=1;n<=6;n++){
                let v=f32(n)/6.0;
                let seed=hash21(vec2f(k,f32(n)));
                let path=run*radial*sin(v*1.67)+direction*(seed-0.5)*0.063+wind*v*v;
                let b=trunk+vec3f(path.x,rise*(v*v*0.58+0.42*v),path.y);
                wood(&s,ro,rd,a,b,0.019-0.015*v,0.018-0.016*v,time);
                if n==3 || n==5 {
                    let side=select(-1.0,1.0,n==3);
                    let tip=direction*side*(0.083+0.056*seed);
                    var c=b;
                    for(var l=1;l<=4;l++){
                        let h=f32(l)*0.25;
                        let xy=tip*h+radial*0.024*sin(7.0*h+k)+wind*h*0.47;
                        let twig=b+vec3f(xy.x,h*(0.102+seed*0.036),xy.y);
                        wood(&s,ro,rd,c,twig,0.008-0.005*h,0.007-0.005*h,time);
                        c=twig;
                    }
                    bud(&s,ro,rd,c,time,k*side);
                }
                a=b;
            }
            bud(&s,ro,rd,a,time,k+2.21);
        }
    }
    return s.color+s.aura;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=0.26*dpdx(rd);
    let dy=0.26*dpdy(rd);
    return (treeRay(ro,normalize(rd+dx+dy),time)+treeRay(ro,normalize(rd-dx),time)
             +treeRay(ro,normalize(rd-dy),time))/3.0;
}
