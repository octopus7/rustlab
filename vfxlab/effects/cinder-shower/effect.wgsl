// Follow each glowing fragment for its entire fall and two diminishing
// skips. Reflection rays use the same trajectories, including the tails.
fn trajectory(f:f32,age:f32)->vec3f {
    let seed=hash21(vec2f(f,3.27));
    let dir=fxPolar(f*2.20186+1.23*seed);
    let radius=0.063+0.194*seed;
    let h=0.487+0.061*hash21(vec2f(f,7.18));
    let u=min(1.0,age/0.589);
    let v=clamp((age-0.589)/0.253,0.0,1.0);
    let w=clamp((age-0.842)/0.158,0.0,1.0);
    let y=0.015+h*(1.0-u*u)+0.61*v*(1.0-v)+0.189*w*(1.0-w);
    let drift=fxRotate(0.671*(1.0-u))*dir*(radius+0.078*v+0.041*w);
    return vec3f(drift.x,y,drift.y);
}

fn sparks(o:vec3f,d:vec3f,t:f32)->vec3f{
    let honey=vec3f(1.0,0.67,0.044);
    let red=vec3f(1.0,0.066,0.011);
    var light=vec3f(0);
    for(var i=0;i<78;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,6.13));
        let age=fract(f*0.61803+t*(0.62+0.41*seed));
        let pos=trajectory(f,age);
        let end=trajectory(f,max(0.0,age-0.057));
        let path=fxTrail(o,d,pos,end);
        if path.x>0.064 {continue;}
        let w=0.0021+0.0072*seed*seed;
        let mask=smoothstep(0.043,0.246,age)*(1.0-smoothstep(0.843,1.0,age));
        let tail=fxGlow(path.x,w*0.61)*(1.0-path.y);
        let bead=fxGlow(fxRay(pos-o,d),w);
        let tint=mix(red,honey,seed);
        light+=(tint*bead+red*tail)*mask*(1.0-smoothstep(0.035,0.064,path.x));
        if abs(age-0.59)<0.036 {
            let flare=fxStar(trajectory(f,0.589)-o,d,w*0.89);
            light+=honey*(1.0-smoothstep(0.0,0.036,abs(age-0.59)))*flare;
        }
    }
    return light;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let red=vec3f(1.0,0.096,0.014);
    let gold=vec3f(1.0,0.541,0.033);
    var col=fxFloor(ro,rd,red*0.17,0.296);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.007);
    if floorT>0.0 {
        let p=ro+rd*floorT;
        let r=length(p.xz);
        if r<0.414 {
            let grit=fbm3(vec3f(p.xz*22.1,time*0.68));
            let angle=atan2(p.z,p.x);
            let rim=0.363+0.014*sin(angle*13.0)+0.021*(grit-0.5);
            let lift=0.026*(grit-0.5);
            var waves=0.0;
            var pulse=0.0;
            for(var j=0;j<78;j++){
                let f=f32(j);
                let seed=hash21(vec2f(f,6.13));
                let age=fract(f*0.61803+time*(0.62+0.41*seed)-0.589);
                if age>0.31{continue;}
                let q=trajectory(f,0.589).xz;
                let dist=length(p.xz-q);
                let band=abs(dist+lift-0.281*age);
                waves+=fxGlow(band,0.0028)*(1.0-age*3.18);
                pulse+=exp(-dist*38.0-age*7.6);
            }
            var pool=vec3f(0.041,0.048,0.094)+red*0.81*pulse+gold*0.43*waves;
            let n=normalize(vec3f(lift,1.0,0.0083*waves));
            pool+=sparks(p,reflect(rd,n),time)*0.49;
            col=mix(col,pool,1.0-smoothstep(rim-0.012,rim,r));
            col+=red*0.38*fxGlow(r-rim,0.0023);
        }
    }
    let domain=boxRange(ro,rd,vec3f(-0.428,0.326,-0.428),vec3f(0.428,0.779,0.428));
    let len=domain.y-domain.x;
    if len>0.0 {
        let ds=len/94.0;
        var light=vec3f(0);
        var trans=1.0;
        for(var j=0;j<94;j++){
            let p=ro+rd*(domain.x+(f32(j)+0.5)*ds);
            let q=fxRotate(0.339*time)*p.xz;
            let flow=vec3f(q,p.y+time*0.063);
            let a=fbm3(flow*9.4)-0.5;
            let b=noise3(flow*32.71+1.89*a)-0.5;
            let r=length(q);
            let cloud=length(vec2f(max(0.0,r-0.173),p.y-0.574))-0.133-0.172*a-0.053*b;
            let fade=1.0-smoothstep(0.321,0.413,r);
            let ash=(1.0-smoothstep(-0.016,0.026,cloud))*fade*(1.0-smoothstep(0.68,0.762,p.y));
            let pulse=0.5+0.5*sin(5.37*time+9.4*q.x+7.2*q.y);
            let glow=exp(-10.1*abs(p.y-0.423))*(0.43+0.81*pulse);
            let heat=red*glow*(0.62+1.86*a+1.31*b)+gold*0.51*smoothstep(0.083,0.31,a+b*0.6)*glow;
            let coal=vec3f(0.268,0.201,0.249)*(0.53+0.86*a+0.54*b);
            let opacity=1.0-exp(-ash*ds*22.0);
            light+=trans*opacity*(coal+heat);
            trans*=1.0-opacity;
        }
        col=col*trans+light;
    }
    col+=sparks(ro,rd,time);
    return col;
}
