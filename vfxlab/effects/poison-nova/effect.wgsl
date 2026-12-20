fn burst(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let phase=fract(0.58*t+0.218);
    let progress=1.0-pow(1.0-phase,2.43);
    let strength=smoothstep(0.0,0.083,phase)*(1.0-smoothstep(0.52,0.97,phase));
    let o=ro-vec3f(0,0.324,0);
    let violet=vec3f(0.42,0.062,0.88);
    let lime=vec3f(0.631,1.0,0.069);
    let acid=vec3f(0.085,0.96,0.276);
    let radius=0.069+0.293*progress;
    var c=fxFloor(ro,rd,acid*strength*0.126,0.452);
    let range=fxBall(o,rd,radius*1.25);
    if range.y>range.x {
        let ds=(range.y-range.x)/51.0;
        for(var i=0;i<51;i++){
            let p=o+rd*(range.x+(f32(i)+0.5)*ds);
            let r=length(p);
            let w=fxRotate(0.71*t+4.41*r)*p.xz;
            let field=fbm3(vec3f(w,p.y)*15.7-vec3f(0,t*1.72,t*0.91));
            let noise=field-0.53;
            let h=r-radius*(0.82+0.62*noise);
            let shell=exp(-88.0*abs(h));
            let glow=exp(-25.0*abs(h))*max(0.0,noise+0.081);
            let gas=(0.36+noise)*exp(-r*8.96);
            let fade=1.0-smoothstep(1.06,1.241,r/radius);
            c+=ds*fade*strength*(acid*shell*1.81+lime*glow*9.81+violet*gas*8.61);
        }
    }
    let dist=fxRay(-o,rd);
    let core=0.072+0.031*cos(6.28318*phase);
    let seed=fxBall(o,rd,core);
    var limit=7.0;
    if seed.y>seed.x {
        limit=seed.x;
        let p=o+rd*seed.x;
        let n=normalize(p);
        let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),1.79);
        let veins=fxGlow(fbm3(p*31.0+0.97*t)-0.441,0.014);
        c=fxBrass(n,rd,violet)*0.89+violet*0.28+lime*(veins*0.51+edge*0.8);
    }
    c+=violet*fxGlow(dist,0.077)*0.45;
    for(var j=0;j<66;j++) {
        let f=f32(j);
        let u=hash21(vec2f(f*13.81,7.19));
        let h=2.0*(f+0.5)/66.0-1.0;
        let angle=f*2.3999+0.39*t;
        let side=fxPolar(angle)*sqrt(1.0-h*h);
        let dir=vec3f(side.x,h,side.y);
        let tangent=vec3f(-side.y,0,side.x);
        let attract=1.0-strength;
        let condense=dir*mix(0.239,0.115,0.5+0.5*cos(phase*fxTau))*mix(0.78,1.1,u);
        if j%3==0 && dot(condense-o,rd)<limit {
            c+=lime*fxStar(condense-o,rd,0.00166)*attract;
        }
        let speed=(0.41+0.64*u)*progress;
        let q=dir*(0.039+0.371*speed)+tangent*0.141*speed*speed-vec3f(0,0.104*phase*phase,0);
        let p=q*0.61-tangent*0.038*speed;
        let tail=fxTrail(o,rd,q,p);
        if tail.z>limit {continue;}
        let width=(0.0034+0.0147*u)*strength;
        let tint=mix(acid,lime,u);
        let ray=fxBall(o-q,rd,width);
        if ray.y>ray.x && width>0.00067 {
            let n=normalize(o-q+rd*ray.x);
            c=fxBrass(n,rd,tint)*0.64+tint*0.32;
            limit=ray.x;
        } else {
            let taper=1.0-tail.y;
            c+=tint*fxGlow(tail.x,0.0011+0.39*width*taper)*taper*0.57*strength;
        }
        if j%7==0 {
            c+=vec3f(0.87,0.98,0.71)*fxStar(q-o,rd,0.0033)*strength;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.227;
    return 0.5*(burst(ro,normalize(rd+delta),time)+burst(ro,normalize(rd-delta),time));
}
