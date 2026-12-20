fn strike(eye: vec3f, ray: vec3f, seed: f32, age: f32, t: f32) -> vec3f {
    let origin=vec3f(0,0.013,0);
    let pulse=0.31+0.69*exp(-4.6*age);
    var light=vec3f(0.0);
    let drift=vec3f(0.14*sin(seed*3.0),0.66,0.16*cos(seed*2.3));
    var start=origin;
    var minD=1.0;
    var branch=1.0;
    var pos=origin;
    var goal=origin;
    for(var n=1;n<=40;n++){
        let u=f32(n)/40.0;
        let q=vec3f(u*6.3,seed*113.371,t*1.92);
        let f=vec2f(fbm3(q),fbm3(q.zxy+vec3f(8.5,0,2.7)))-0.5;
        let bolt=origin+drift*u+vec3f(f.x,0.0,f.y)*(0.27+0.09*u)*smoothstep(0.0,0.17,u);
        minD=min(minD,fxTrail(eye,ray,start,bolt).x);
        if n%8==0 {
            pos=bolt;
            let angle=seed*11.4+f32(n)*2.4;
            goal=vec3f(cos(angle)*0.024,-0.022,sin(angle)*0.024);
        }
        if n>8 {
            let scatter=vec3f(hash21(vec2f(f32(n),seed)),0.5,hash21(vec2f(seed,f32(n))))-0.5;
            let v=pos+goal+vec3f(f.x,0,f.y)*0.080+scatter*0.064;
            let section=fxTrail(eye,ray,pos,v);
            branch=min(branch,section.x+f32(n%8)*0.00024);
            pos=v;
        }
        start=bolt;
    }
    let red=vec3f(1,0.107,0.025);
    let amber=vec3f(1,0.59,0.096);
    let weight=pulse*(0.9+0.22*sin(31*t));
    light+=red*(fxGlow(minD,0.010)+0.19*fxGlow(minD,0.046));
    light+=vec3f(1.4,1.32,0.93)*1.62*fxGlow(minD,0.0036);
    light+=(red+amber)*1.56*fxGlow(branch,0.00197);
    light+=vec3f(0.94,0.33,0.18)*fxStar(start-eye,ray,0.016);
    for(var j=0;j<12;j++){
        let a=f32(j)*2.399+t*0.75;
        let end=start+vec3f(cos(a),sin(a*2.0)*0.66,sin(a))*(0.11+0.052*sin(t*7.0+a));
        let s=fxTrail(eye,ray,start,end);
        light+=red*0.98*fxGlow(s.x,0.0023)*(1.0-s.y);
    }
    return weight*light;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=time*0.53+0.13;
    let age=fract(phase);
    let seed=floor(phase)+1.21;
    let flash=exp(-age*4.6);
    let red=vec3f(0.92,0.08,0.025);
    let amber=vec3f(1.0,0.53,0.074);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var background=studio(rd);
    if plane>0 && plane<8.0 {
        let q=(ro+plane*rd).xz;
        let r=length(q);
        let grit=fbm3(vec3f(q.x*37.0,q.y*37.0,7.8));
        let fissure=abs(fbm3(vec3f(q*18.0,seed))-0.54);
        let cone=1.0-smoothstep(0.23,0.34,r+0.17*(grit-0.5));
        background+=red*(0.17+grit*flash)*exp(-r*r*15);
        background+=amber*(0.45+flash)*cone*fxGlow(fissure,0.017);
        let wave=0.412*(1.0-exp(-age*7.8));
        let blast=wave-r+0.023*(grit-0.5);
        background+=(red*0.91+amber*0.42)*fxGlow(blast,0.005)*flash;
    }
    let bounds=boxRange(ro,rd,vec3f(-0.5,0,-0.5),vec3f(0.5,0.25,0.5));
    var scatter=vec3f(0);
    var trans=1.0;
    if bounds.x<bounds.y {
        let size=(bounds.y-bounds.x)/52.0;
        for(var i=0;i<52;i++){
            let p=ro+rd*(bounds.x+size*(f32(i)+0.5));
            let r=length(p.xz);
            let torus=length(vec2f(r-0.351*(1.0-exp(-5.0*age)),p.y-0.062*age));
            let plume=fbm3(p*25.0+vec3f(0,-3.0*time,0));
            let dust=(1.0-age)*smoothstep(0.29,0.76,plume)*exp(-torus*torus*179.0);
            let d=1.0-exp(-dust*size*15.0);
            scatter+=trans*d*(vec3f(0.21,0.16,0.15)+red*(0.32+flash)*plume);
            trans*=1.0-d;
        }
    }
    var col=background*trans+scatter;
    col+=strike(ro,rd,seed,age,time);
    col+=vec3f(1,0.64,0.25)*fxStar(vec3f(0,0.021,0)-ro,rd,0.033)*(0.23+1.46*flash);
    for(var j=0; j<94; j++) {
        let f=f32(j);
        let heat=hash21(vec2f(f,seed));
        let angle=f*2.39996 + seed;
        let dir=fxPolar(angle);
        let speed=(0.3+0.3*hash21(dir));
        let lift=0.73+1.67*heat;
        let clock=age*(1.07+0.61*hash21(vec2f(seed,f)));
        let h=clock*(lift-3.28*clock);
        if h<0.0 {continue;}
        let tip=vec3f(dir.x*speed*clock,h,dir.y*speed*clock);
        let delta=tip-ro;
        if fxRay(delta,rd)>0.108 {continue;}
        if j%4==0 {
            let rr=(0.005+0.008*hash21(vec2f(f,1.7)))*smoothstep(0,0.03,h);
            let axis=fxPolar(f*10.0+clock*8.0);
            let o=fxRotate(0.97)*vec2f(dot(delta.xz,axis),delta.y);
            let v=fxRotate(0.97)*vec2f(dot(rd.xz,axis),rd.y);
            let d=vec3f(v.x*1.56,v.y*0.81,dot(rd.xz,vec2f(-axis.y,axis.x)));
            let eye=vec3f(o.x*1.56,o.y*0.81,dot(delta.xz,vec2f(-axis.y,axis.x)));
            let hit=fxBall(-eye,normalize(d),rr);
            if hit.x<hit.y {
                let normal=normalize(hit.x/length(d)*rd-delta);
                let glint=pow(1.0-clamp(-dot(rd,normal),0.0,1.0),1.7);
                let crust=noise3(normal*2.0+vec3f(5.2*time));
                let light=max(0.0,dot(normal,normalize(-tip)));
                let rock=vec3f(0.21,0.13,0.10)*crust+red*(0.9*glint+light*light*1.6*crust);
                col=rock+col*smoothstep(-0.03,0.13,dot(delta+ro,rd))*0.74;
                continue;
            }
        }
        let tail=tip-vec3f(dir.x*speed,lift-clock*6.56,dir.y*speed)*0.059;
        let ray=fxTrail(ro,rd,tip,tail);
        col+=mix(red,amber,heat)*(1.0-0.88*ray.y)*fxGlow(ray.x,0.0018+0.0015*heat)*smoothstep(0,0.03,h);
    }
    return col;
}
