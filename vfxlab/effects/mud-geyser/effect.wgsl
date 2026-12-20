fn meld(a: f32,b: f32,k:f32)->f32{
    let h=max(0.0,1.0-abs(a-b)/k);
    return min(a,b)-h*h*k*0.25;
}

fn boil(p:vec3f,t:f32)->vec3f {
    let r=length(p.xz);
    let wave=0.5+0.5*sin(4.1*t-0.62);
    let f=1.0-smoothstep(0.19,0.32,r);
    let floorY=0.017+0.062*f+0.008*sin(59.0*r-9.8*t)*f;
    var mud=max(p.y-floorY,r-0.324);
    let side=select(-1.0,1.0,p.x>0.0);
    let top=0.232+0.206*wave+0.069*side*sin(3.1*t);
    let shaft=0.038+0.018*wave+0.017*sin(42.0*p.y-11.4*t+side);
    let bend=vec2f(0.18-0.095*cos(14.0*p.y-0.87),0.117*side*sin(11.1*p.y-2.1*t));
    let offset=vec2f(abs(p.x),p.z)-bend;
    let neck= -meld(shaft-length(offset),top-p.y,0.037);
    let bulb=length(vec3f(offset,(p.y-top)*0.91))-0.027-0.031*wave;
    mud=meld(mud,meld(neck,bulb,0.041),0.069);
    var water=1.0;
    // Seven lobes of the splash crown curl back under gravity.
    let star=fxFold(p.xz,7.0);
    let h=0.172+0.096*cos(4.1*t+atan2(p.z,p.x));
    let radial=0.058+0.18*max(0.0,p.y-0.076)+0.016*sin(27.0*p.y-5.0*t);
    let q=vec2f(star.x-radial,star.y);
    let width=0.018+0.039*exp(-11.8*abs(p.y-0.075));
    let tendril=max(length(q)-width,p.y-h);
    let tip=length(vec3f(q,p.y-h))-0.026;
    mud=meld(mud,meld(tip,tendril,0.015),0.028);
    for(var i=0;i<15;i++){
        let k=f32(i);
        let speed=hash21(vec2f(k,4.0));
        let phase=fract(0.65*t+0.618*k);
        let pos=fxPolar(k*2.4)*(0.058+phase*(0.127+0.14*hash21(vec2f(k,1.1))));
        let y=0.052+phase*(1.03+1.24*speed)*(1.0-phase);
        let scale=(0.012+0.022*hash21(vec2f(k,3.8)))*smoothstep(0.0,0.065,phase)*(1.0-smoothstep(0.92,1.0,phase));
        let drop=length(vec3f(p.xz-pos,(p.y-y)*(1.0-0.71*abs(phase-0.5))))-scale;
        if i%4==0 {water=min(water,drop);}
        else {mud=meld(mud,drop,0.023);}
    }
    let lip=max(abs(r-0.312)-0.028,abs(p.y-0.028)-0.029-0.009*sin(13.0*atan2(p.z,p.x)))-0.004;
    if lip<min(mud,water) {return vec3f(lip,3,0);}
    if water<mud {return vec3f(water,2,0);}
    return vec3f(mud,1,f);
}

fn fountain(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let box=boxRange(ro,rd,vec3f(-0.39,0.0,-0.39),vec3f(0.39,0.699,0.39));
    let amber=vec3f(1.0,0.36,0.058);
    let cyan=vec3f(0.16,0.87,0.84);
    var c=fxFloor(ro,rd,amber*0.11,0.43);
    var tr=box.x;
    for(var i=0;i<172 && tr<box.y;i++){
        let p=ro+rd*tr;
        let hit=boil(p,time);
        if hit.x<0.00042 {
            let e=vec2f(0.00112,-0.00112);
            let n=normalize(e.xyy*boil(p+e.xyy,time).x+e.yyx*boil(p+e.yyx,time).x
                +e.yxy*boil(p+e.yxy,time).x+e.xxx*boil(p+e.xxx,time).x);
            let axis=normalize(vec3f(-0.86,0.92,0.56));
            let sun=max(0.0,dot(n,axis));
            let clay=fbm3(p*vec3f(15.0,25.0,15.0)-vec3f(0,5.3*time,0));
            let mirror=reflect(rd,n);
            let edge=pow(1.0-abs(dot(n,rd)),2.8);
            let reflection=pow(max(0.0,dot(mirror,axis)),41.0);
            let softbox=pow(max(0.0,dot(mirror,normalize(vec3f(0.32,0.57,-0.87)))),14.0);
            let streak=exp(-47.0*(mirror.x-0.23)*(mirror.x-0.23))*max(0.0,mirror.z);
            
            let wet=mix(vec3f(0.36,0.11,0.044),vec3f(0.96,0.54,0.16),clay);
            c=wet*(0.29+sun*0.82)+cyan*(0.31*edge+0.53*softbox);
            c+=vec3f(1.0,0.92,0.76)*(0.94*reflection+0.33*streak);
            c+=amber*fxGlow(clay-0.51,0.023)*0.27;
            if hit.y==2.0 {c=fxBrass(n,rd,cyan)+vec3f(reflection)+0.27*cyan;}
            if hit.y==3.0 {
                let base=fxBrass(n,rd,vec3f(0.51,0.32,0.16))*(0.71+0.43*noise3(p*132.0));
                let a=atan2(p.z,p.x);
                let y=0.028+0.009*sin(13.0*a);
                let band=abs(abs(p.y-y)-0.017);
                c=base+amber*fxGlow(band,0.0017)*0.71;
            }
            break;
        }
        tr+=hit.x*0.39;
    }
    for(var i=0;i<57;i++){
        let k=f32(i);
        let age=fract(0.82*time+0.619*k);
        let a=hash21(vec2f(k,4.0));
        let s=fxPolar(k*2.69)*(0.035+0.27*age);
        let p=vec3f(s.x,0.085+(0.81+1.44*a)*age*(1.0-age),s.y);
        let delta=p-ro;
        if dot(delta,rd)>tr && tr<box.y {continue;}
        let r=fxRay(delta,rd);
        let size=0.0013+0.0038*hash21(vec2f(k,5.1));
        c+=mix(amber,cyan,a)*fxGlow(r,size)*sin(3.14159*age);
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let v=0.225*(dpdx(rd)-dpdy(rd));
    return 0.5*(fountain(ro,normalize(rd+v),time)+fountain(ro,normalize(rd-v),time));
}
