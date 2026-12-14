fn corrode(p: vec3f) -> f32 {
    let s=fxFold(p.xz,12.0);
    let r=length(p.xz);
    let plinth=max(r-0.336,abs(p.y-0.034)-0.026);
    let facet=fxBox(vec3f(s.x-0.328,p.y-0.032,s.y),vec3f(0.047,0.019,0.046))-0.006;
    let step=max(r-0.294,abs(p.y-0.064)-0.010);
    return min(plinth,min(step,facet));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let acid=vec3f(0.62,1.0,0.052);
    let sapphire=vec3f(0.04,0.55,0.86);
    var c=fxFloor(ro,rd,sapphire*0.21,0.39);
    var stop=5.0;
    let bounds=boxRange(ro,rd,vec3f(-0.39,0,-0.39),vec3f(0.39,0.081,0.39));
    var dist=bounds.x;
    for(var i=0;i<51 && dist<bounds.y;i++) {
        let p=ro+rd*dist;
        let s=corrode(p);
        if s<0.00047 {
            stop=dist;
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*corrode(p+e.xyy)+e.yyx*corrode(p+e.yyx)
                +e.yxy*corrode(p+e.yxy)+e.xxx*corrode(p+e.xxx));
            let r=length(p.xz);
            let dark=vec3f(0.19,0.21,0.26);
            let metal=vec3f(0.77,0.41,0.11);
            c=fxBrass(n,rd,select(dark,metal,r>0.294))*(0.52+0.61*noise3(p*125.0));
            let tile=fxFold(p.xz,24.0);
            let trim=abs(abs(tile.x-0.243)+abs(tile.y)*1.41-0.033);
            let ring=min(trim,min(abs(r-0.284),abs(r-0.198)));
            let cut=fxFold(p.xz,5.0);
            let star=abs(abs(cut.x-0.112)*0.31+abs(cut.y)-0.024);
            c+=metal*(1.0-smoothstep(0.0014,0.0035,min(star,ring)));
            break;
        }
        dist+=s*0.85;
    }
    let roof=fxPlane(ro,rd,vec3f(0,1,0.27),0.610);
    if roof>0.0 && roof<stop {
        let q=(ro+rd*roof).xz-vec2f(-0.097,0.032);
        let spoke=fxFold(fxRotate(1.04*time)*q,9.0);
        let r=length(q);
        let sigil=max(abs(spoke.y)-0.006,abs(spoke.x-0.231)-0.023);
        let rim=abs(r-0.224);
        c+=sapphire*(0.85*fxGlow(rim,0.004)+0.51*fxGlow(sigil,0.003)+0.34*fxGlow(r-0.248,0.003));
        c+=acid*exp(-r*r*37.0)*(0.21+0.16*noise3(vec3f(q*36.0,time*3.0)));
    }
    let surface=ro+rd*stop;
    let floorHit=stop<4.0 && surface.y>0.070;
    let roughness=(fbm3(surface*56.0)-0.5)*0.017;
    var damage=0.0;
    var splash=vec3f(0);
    let wind=vec2f(-0.097,0.032);
    for(var i=0;i<50;i++){
        let f=f32(i);
        let speed=hash21(vec2f(f,4));
        let period=1.16+1.73*speed;
        let cycle=time/period + 0.618034*f;
        let id=vec2f(f,floor(cycle));
        let position=fxPolar(fxTau*hash21(id))*0.247*sqrt(hash21(id+9.7));
        let elapsed=fract(cycle)*period;
        let impact=elapsed-0.42;
        let start=vec3f(position.x,0.074,position.y);
        let tint=mix(acid,vec3f(0.17,0.91,0.26),speed);
        if impact<0.0 {
            let age=elapsed/0.42;
            let trail=vec3f(wind.x,0.525-0.27*position.y,wind.y);
            let head=start+trail*(1.0-age*age);
            let tail=head+trail*min(age*age,0.171+0.141*speed);
            let delta=fxTrail(ro,rd,head,tail);
            if delta.z>stop {continue;}
            let feed=smoothstep(0.0,0.3,age);
            let width=(0.003+speed*0.004)*(1.0-0.83*delta.y);
            splash+=feed*tint*fxGlow(delta.x,width)*(1.0-delta.y);
            splash+=feed*vec3f(0.83,1.0,0.47)*fxGlow(fxRay(head-ro,rd),width*1.42);
        } else {
            if floorHit {
                let d=length(surface.xz-position);
                let radius=0.030+0.019*speed;
                let ring=d-radius*smoothstep(0.0,0.26,impact)+roughness;
                let fade=(1.0-smoothstep(0.0,period-0.42,impact));
                damage=max(damage,(1.0-smoothstep(-0.004,0.0,ring))*fade);
                splash+=tint*fxGlow(ring,0.0036)*fade;
                splash+=acid*exp(-410.0*d*d-14.0*impact);
            }
            if impact<0.79 {
                let curl=vec3f(0.046*sin(5.7*impact+f),0.235,-0.032*cos(8.1*impact+f));
                let steam=fxTrail(ro,rd,start,start+curl*impact);
                let opacity=exp(-1441.0*steam.x*steam.x)*(1.0-steam.y)*sin(impact*3.976);
                if steam.z<stop {splash+=vec3f(0.066,0.22,0.092)*opacity;}
            }
            if impact<0.32 {
                for(var k=0;k<7;k++){
                    let f2=f32(k);
                    let dir=fxPolar(f2*2.399+1.84*f);
                    let height=0.41+0.67*hash21(id+f2);
                    let lateral=dir*(0.15+0.32*speed);
                    let p=start+vec3f(lateral.x,height-3.8*impact,lateral.y)*impact;
                    let tangent=vec3f(lateral.x,height-7.6*impact,lateral.y);
                    let segment=fxTrail(ro,rd,p,p-tangent*0.026);
                    if p.y>0.074 && segment.z<stop {
                        splash+=tint*fxGlow(segment.x,0.0026)*(1.0-smoothstep(0.1,0.3,impact));
                    }
                }
            }
        }
    }
    return mix(c,vec3f(0.028,0.071,0.006),damage)+splash;
}
