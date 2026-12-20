// A hanging island and its observatory, in local coordinates with the
// meadow at y=0. The waterfall and hovering debris share the same orbit.
fn hill(p: vec3f)->vec2f {
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let cliffs=0.015*sin(7.0*a)+0.009*cos(13.0*a+2.3)+0.014*sin(31.0*a+0.7);
    let boundary=0.264+cliffs*smoothstep(0.042,0.189,r);
    let bulk=max(r-boundary+max(0.0,-p.y-0.047)*0.92,abs(p.y+0.145)-0.131)*0.42;
    let sod=0.42*max(r-boundary-0.008,abs(p.y+0.012)-0.013-0.005*sin(p.z*21.0+p.x*9.0));
    var shape=vec2f(bulk,1);
    if sod<shape.x {shape=vec2f(sod,2);}
    // The lighthouse has a wider base, a pierced lantern room and a gold roof.
    let q=p-vec3f(-0.032,0,-0.044);
    let rho=length(q.xz);
    let tower=max(rho-0.067+0.101*q.y,abs(q.y-0.08)-0.09);
    if tower<shape.x {shape=vec2f(tower,3);}
    let lantern=max(rho-0.041,abs(q.y-0.192)-0.024);
    if lantern<shape.x {shape=vec2f(lantern,4);}
    let roof=max((rho-0.061+1.12*(q.y-0.216))*0.65,abs(q.y-0.247)-0.034);
    let ledge=max(rho-0.061,abs(q.y-0.165)-0.008);
    let finial=fxRod(q,vec3f(0,0.246,0),vec3f(0,0.298,0))-0.003;
    let metal=min(min(roof,ledge),finial);
    if metal<shape.x {shape=vec2f(metal,5);}
    // Irregular conifers occupy the far bank.
    let grove=fxFold(p.xz,11.0);
    let seed=hash21(vec2f(grove.z,5.1));
    let tree=length(grove.xy-vec2f(0.15+0.045*seed,0));
    let y=p.y/(0.70+0.59*seed);
    let stem=max(tree-0.006,abs(p.y-0.028)-0.039);
    var fir=max((tree-0.042+(y-0.029)*0.53)*0.77,max(0.029-y,y-0.11));
    fir=min(fir,max((tree-0.037+(y-0.067)*0.54)*0.77,0.067-y));
    if grove.z!=3.0 && grove.z!=4.0 {
        if stem<shape.x {shape=vec2f(stem,1);}
        if fir<shape.x {shape=vec2f(fir,6);}
    }
    return shape;
}

fn worldScene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let turn=fxRotate(0.19*time-0.34);
    let eye=ro-fxCenter-vec3f(0.0,0.053+0.027*sin(time*1.28),0);
    let u=turn*eye.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,eye.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let water=vec3f(0.08,0.77,0.99);
    let honey=vec3f(1,0.54,0.14);
    let domain=boxRange(o,d,vec3f(-0.312,-0.29,-0.313),vec3f(0.312,0.31,0.313));
    var t=domain.x;
    var limit=7.0;
    var c=studio(rd)+vec3f(0.04,0.09,0.16)*exp(-11.0*fxRay(o,d)*fxRay(o,d));
    let sunlight=normalize(vec3f(-0.62,0.86,0.52));
    for(var i=0;i<135 && t<domain.y;i++){
        let p=o+d*t;
        let hit=hill(p);
        if hit.x<0.00059 {
            limit=t;
            let e=vec2f(0.00093,-0.00093);
            let n=normalize(e.xyy*hill(p+e.xyy).x+e.yxy*hill(p+e.yxy).x+e.yyx*hill(p+e.yyx).x+e.xxx*hill(p+e.xxx).x);
            let lit=0.38+0.69*max(0.0,dot(n,sunlight));
            let grain=fbm3(p*54.0);
            let shade=0.53+grain;
            let q=p-vec3f(-0.032,0,-0.044);
            let theta=atan2(q.z,q.x);
            let bricks=abs(fract(52.0*p.y)-0.5);
            if hit.y<1.5 {
                let basalt=mix(vec3f(0.094,0.085,0.21),vec3f(0.37,0.34,0.45),grain);
                c=basalt*lit*shade;
                let cracks=fxGlow(abs(grain-0.59),0.011)*smoothstep(0.098,0.27,-p.y);
                c+=water*cracks*0.74;
            } else if hit.y<2.5 {
                c=mix(vec3f(0.044,0.28,0.12),vec3f(0.53,0.78,0.12),grain)*lit*shade;
                let brook=abs(p.x+0.039+0.033*cos(p.z*18.0));
                if p.z>0.01 && brook<0.048 {c=water*shade;}
            } else if hit.y<3.5 {
                c=vec3f(0.92,0.76,0.55)*lit*shade*(0.7+0.3*smoothstep(0.02,0.071,bricks));
                let cell=fxFold(q.xz,6.0);
                if abs(cell.y)<0.009 && abs(p.y-0.119)<0.016 {c=honey*1.4;}
            } else if hit.y<4.5 {
                c=mix(vec3f(0.18,0.09,0.04),vec3f(1.0,0.84,0.45),smoothstep(0.10,0.23,abs(sin(theta*4.0))));
            } else if hit.y<5.5 {
                c=fxBrass(n,d,vec3f(0.89,0.26,0.116));
            } else {
                c=mix(vec3f(0.03,0.22,0.11),vec3f(0.22,0.69,0.26),grain)*lit;
            }
            break;
        }
        t+=0.88*hit.x;
    }
    for(var j=0;j<42;j++){
        let f=f32(j);
        let q=hash21(vec2f(f,1.8));
        let h=fract(1.02*time+f*0.618);
        let x=-0.031+0.088*(q-0.5);
        let p=vec3f(x+0.012*sin(f+7*h)*h,0.013-h*h*0.335,0.235+h*0.118+0.017*q);
        let s=fxTrail(o,d,p,p+vec3f(0,-0.009-0.054*h,0.011));
        if s.z<limit {
            let glow=1.0-smoothstep(0.57,0.97,h);
            c+=water*fxGlow(s.x,0.0039)*glow*0.45;
            if h>0.56 { c+=vec3f(0.48,0.94,1.0)*fxStar(p-o,d,0.003)*sin((h-0.56)*7.1); }
        }
    }
    let lamp=vec3f(-0.032,0.192,-0.044);
    let light=lamp-o;
    if dot(light,d)<limit+0.062 {
        c+=honey*(0.44*fxGlow(fxRay(light,d),0.043)+0.47*fxStar(light,d,0.006));
    }
    let sweep=fxPolar(2.12*time);
    let ray=fxTrail(o,d,lamp,lamp+vec3f(sweep.x,0.02,sweep.y)*0.363);
    if ray.z<limit {c+=honey*0.81*(1.0-ray.y)*exp(-ray.x/(0.009+0.065*ray.y));}
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.235;
    return 0.5*(worldScene(ro,normalize(rd+delta),time)+worldScene(ro,normalize(rd-delta),time));
}
