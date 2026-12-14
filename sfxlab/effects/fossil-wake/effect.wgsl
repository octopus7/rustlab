fn fossil(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    var col=fxFloor(ro,rd,vec3f(0.09,0.16,0.15),0.36);
    let pitch=fxRotate(0.24*sin(time*1.46));
    let swivel=fxRotate(0.44*cos(0.92*time));
    let offset=ro-vec3f(-0.094,0.351+0.038*sin(time*1.48),0.0);
    let eye=vec3f(swivel*offset.xz,offset.y).xzy;
    let ray=vec3f(swivel*rd.xz,rd.y).xzy;
    let o=vec3f(pitch*eye.xy,eye.z);
    let d=vec3f(pitch*ray.xy,ray.z);
    let sea=vec3f(0.13,1.0,0.85);
    let honey=vec3f(1.0,0.65,0.29);
    let ivory=vec3f(0.96,0.85,0.63);
    let light=normalize(vec3f(-0.62,0.66,0.56));
    let charge=0.5+0.5*cos(1.8*time);
    var depth=6.0;
    var glow=vec3f(0);
    for(var i=0;i<99;i++){
        let k=f32(i);
        let arc=k*0.161;
        let theta=0.063+arc;
        let dir=fxPolar(theta);
        let width=0.091*exp(-0.134*arc);
        let scatter=pow(0.5+0.5*cos(1.8*time-0.041*k),6.0);
        let at=vec3f(width*(2.41+0.43*scatter)*dir,0.38*width*scatter*sin(k*1.46));
        let delta=o-at;
        let hit=fxBall(delta,d,width);
        if hit.x>=hit.y || hit.x>depth {continue;}
        depth=hit.x;
        let n=(delta+depth*d)/width;
        let tangent=vec2f(-dir.y,dir.x);
        let cut=abs(dot(n.xy,tangent));
        let facing=dot(n.xy,dir);
        let vein=fbm3(n*vec3f(10,13,2.8)+vec3f(0,0,k));
        let nacre=sin(23.0*facing+5.6*vein);
        let rim=pow(1.0-abs(dot(d,n)),2.7);
        let rib=1.0-smoothstep(0.04,0.14,cut);
        let bronze=mix(vec3f(0.25,0.127,0.067),vec3f(0.71,0.43,0.21),vein);
        let stripe=sin(0.78*k+facing*3.65+vein*1.93);
        let base=mix(bronze,ivory,0.16+0.71*smoothstep(-0.07,0.32,stripe));
        let ao=0.3+0.64*smoothstep(-0.74,0.75,facing+0.54*abs(n.z));
        let diffuse=0.41+0.48*max(0.0,dot(n,light));
        let pulse=pow(0.5+0.5*sin(0.18*k+3.76*time),5.0);
        col=base*diffuse*ao*(0.94+0.19*nacre);
        col+=ivory*0.28*pow(max(0.0,dot(reflect(d,n),light)),15.0);
        col+=honey*(rib*0.33+0.28*rim);
        col+=sea*(0.31*rim+0.79*rib)*pulse;
        if i==0 && n.y<0.0 {
            col=mix(col,vec3f(0.01,0.086,0.115),smoothstep(0.0,0.67,-n.y));
        }
    }
    if dot(-o,d)<depth {
        glow+=mix(sea,honey,charge)*fxStar(-o,d,0.008+0.004*charge);
    }
    let jaw=vec3f(0.215,-0.037,0);
    for(var j=0;j<12;j++){
        let k=f32(j);
        let ring=fxPolar(k*fxTau/12.0+0.34*sin(time*1.35));
        let span=0.153+0.047*cos(k*3.5);
        var prev=jaw;
        for(var a=0;a<=15;a++){
            let f=f32(a)/15.0;
            let angle=f*2.4+0.31*sin(time*2.78+k*0.94);
            let bend=0.067*f+0.044*sin(3.14159*f);
            let side=ring*(0.038+bend)+0.012*fxPolar(4.0*time+f*6.6+k);
            let curl=span*vec2f(0.62*(1.0-cos(angle)), -sin(angle))*(0.62+0.38*charge);
            let point=jaw+vec3f(side.x+curl.x,curl.y,side.y);
            if a>0 {
                let seg=fxTrail(o,d,prev,point);
                let along=f-(1.0-seg.y)/15.0;
                let w=0.0125*(1.078-along);
                let r=seg.x/w;
                let front=seg.z-sqrt(max(0.0,w*w-seg.x*seg.x));
                if front<depth && r<1.0 {
                    depth=front;
                    let pearl=pow(0.5+0.5*cos(along*17.8-4.3*time+1.66*k),4.0);
                    col=mix(sea,honey,0.32*pearl+0.44*f)*(0.91-0.61*r+0.63*pearl);
                }
                if seg.z<depth+w+0.002 {
                    glow+=sea*0.046*fxGlow(seg.x,0.008)*(1.11-f);
                }
            }
            prev=point;
        }
        if dot(prev-o,d)<depth {glow+=honey*fxStar(prev-o,d,0.0024);}
    }
    for(var j=0;j<2;j++){
        let signZ=2.0*f32(j)-1.0;
        let lens=jaw+vec3f(0.015,0.014,signZ*0.085);
        let hit=fxBall(o-lens,d,0.025);
        if hit.x<hit.y && hit.x<depth {
            depth=hit.x;
            let n=normalize(o+depth*d-lens);
            let iris=length(n.xy);
            col=vec3f(0.023,0.086,0.087)+honey*0.82*fxGlow(iris-0.56,0.16);
            col+=ivory*pow(max(dot(reflect(d,n),light),0.0),21.0);
        }
    }
    for(var j=0;j<29;j++){
        let k=f32(j);
        let age=fract(0.29*time+k*0.816);
        let drift=fxPolar(k*2.41+age*2.57)*(0.23+0.097*sin(k*7.91));
        let pos=vec3f(drift.x,0.64*age-0.32,drift.y);
        if dot(pos-o,d)>depth {continue;}
        let r=fxRay(pos-o,d);
        let radius=0.0037+0.0031*sin(k*4.54);
        let alpha=0.5-0.5*cos(fxTau*age);
        glow+=sea*0.39*alpha*fxGlow(r-radius,0.0012);
    }
    return col+glow;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=(dpdx(rd)+dpdy(rd))*0.19;
    return 0.5*(fossil(ro,normalize(rd+aa),time)+fossil(ro,normalize(rd-aa),time));
}
