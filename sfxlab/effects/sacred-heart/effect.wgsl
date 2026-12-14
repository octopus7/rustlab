const gold=vec3f(1.00,0.67,0.16);
const rose=vec3f(0.84,0.046,0.151);

// A tangent runs from the cusp to each lobe. Blend the inner seam and
// round the bevel before the front and back faces meet.
fn heart(p:vec3f)->f32 {
    let q=vec2f(sqrt(p.x*p.x+0.000052),p.y);
    let d=length(q-vec2f(0.091,0.066))-0.112;
    let line=dot(q+vec2f(0.0,0.218),vec2f(0.768,-0.640));
    let edge=mix(line,d,smoothstep(-0.03,0.017,q.y));
    let thickness=0.048+0.022*(1.0-smoothstep(0.0,0.206,length(q)));
    let bevel=vec2f(edge+0.027,abs(p.z)-thickness+0.027);
    return length(max(bevel,vec2f(0)))+min(max(bevel.x,bevel.y),0.0)-0.027;
}

fn motif(p:vec3f)->vec2f {
    let glass=heart(p);
    let band=heart(vec3f(p.xy,0.0));
    let rim=length(vec2f(band+0.004,abs(p.z)-0.026))-0.009;
    let locket=length(vec2f(length(p.xy)-0.033,abs(p.z)-0.065))-0.008;
    let sun=fxFold(p.xy,8.0);
    let radiance=max(abs(abs(sun.x-0.063)*0.36+abs(sun.y))-0.012,abs(p.z)-0.067);
    let metal=min(rim,min(locket,radiance));
    if metal<glass {return vec2f(metal,2);}
    return vec2f(glass,1);
}

fn beat(a:f32)->f32 {
    let first=exp(-530.0*pow(abs(a-0.158),2.0));
    let second=exp(-371.0*pow(abs(a-0.337),2.0));
    return first+0.63*second;
}

fn heartRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=fract(t*0.76+0.63);
    let pulse=beat(phase);
    let stretch=1.0+0.092*pulse;
    let spin=fxRotate(0.53*sin(t*1.62));
    let v=ro-fxCenter-vec3f(0,0.014+0.019*pulse,0);
    let a=spin*v.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,v.y,a.y)/stretch;
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,rose*(0.14+0.13*pulse),0.32);
    let box=boxRange(o,d,vec3f(-0.226,-0.24,-0.104),vec3f(0.226,0.212,0.104));
    var k=box.x;
    var depth=9.0;
    for(var i=0;i<87 && k<box.y;i++) {
        let p=o+d*k;
        let h=motif(p);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*motif(p+e.xyy).x+e.yyx*motif(p+e.yyx).x+e.yxy*motif(p+e.yxy).x+e.xxx*motif(p+e.xxx).x);
            let grain=fbm3(p*19.0-vec3f(0,t*1.86,0));
            let shine=pow(max(dot(reflect(d,n),normalize(vec3f(-0.56,0.51,0.63))),0.0),24.0);
            let fresnel=pow(1.0-clamp(-dot(n,d),0.0,1.0),3.0);
            let inner=0.53+0.47*cos(105.0*length(p.xy)+grain*4.0-11.0*t);
            let facet=fxFold(p.xy,10.0);
            let shade=select(0.73,0.96,facet.y>0.0);
            if h.y>1.5 {
                col=fxBrass(n,d,gold)+gold*0.29;
            } else {
                col=rose*shade*(0.31+0.77*grain+0.27*pulse);
                col+=vec3f(0.32,0.12,0.17)*inner*grain;
                let glint=exp(-410.0*pow(abs(p.x+0.51*p.y-0.21*sin(t*1.4)),2.0));
                col+=glint*vec3f(0.38,0.16,0.14)*max(0.0,n.y+0.27);
                col+=vec3f(0.91,0.46,0.39)*(shine+fresnel);
                if length(p.xy)<0.034 {col+=gold*(0.64+0.31*pulse);}
            }
            break;
        }
        k+=h.x*0.72;
    }
    // Gilt rays and the tiny pearls at their tips form a solar crown.
    for(var j=0;j<32;j++){
        let f=f32(j);
        let angle=f*fxTau/32.0+0.18*t;
        let side=fxPolar(angle);
        let r=select(0.273,0.33,j%2==0)+0.013*cos(t*4.0+f);
        let origin=vec3f(side*0.207,-0.102);
        let tip=vec3f(side*r,-0.042-0.064*sin(2.0*angle));
        let trail=fxTrail(o,d,origin,tip);
        if trail.z<depth {
            let width=mix(0.006,0.0014,trail.y);
            col+=gold*(0.77+0.15*pulse)*fxGlow(trail.x,width)*smoothstep(0.0,0.34,trail.y);
            if j%2==0 {col+=gold*fxStar(tip-o,d,0.0046);}
        }
    }
    for(var j=0;j<2;j++){
        let f=f32(j);
        let age=fract(phase-0.158-0.176*f);
        let r=0.132+0.235*age;
        let y=0.09-0.185*age;
        let axis=normalize(vec3f((f-0.5)*0.68,0.912,0.410));
        let k=fxPlane(o,d,axis,y);
        if k>0.0 && k<depth {
            let p=o+d*k;
            let gap=length(p-axis*y)-r;
            col+=mix(rose,gold,f)*fxGlow(gap,0.0038)*sin(age*3.14159);
        }
    }
    let spread=fxRay(-o,d);
    return col+rose*(0.091+0.13*pulse)*exp(-spread*4.9);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let jitter=(dpdx(rd)+dpdy(rd))*0.21;
    return 0.5*(heartRay(ro,normalize(rd+jitter),time)+heartRay(ro,normalize(rd-jitter),time));
}
