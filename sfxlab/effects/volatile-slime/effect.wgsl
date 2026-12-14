fn hopShape(p: vec3f,stretch: f32) -> f32 {
    // Compress each axis by inverse factors, keeping the volume stable.
    let q=p*vec3f(sqrt(stretch),1.0/stretch,sqrt(stretch));
    let r=length(q.xz);
    let radius=0.195-0.119*q.y;
    let body=length(vec3f(q.x,q.y*1.08,q.z))-radius;
    let pulse=0.019*cos(6.0*atan2(q.z,q.x)+0.31)*smoothstep(0.076,0.156,r);
    let toe=length(vec2f(r-0.135-pulse,q.y+0.078))-0.073;
    let blend=max(0.0,0.053-abs(body-toe))/0.053;
    let rounded=min(body,toe)-0.01325*blend*blend;
    return max(q.y* -1.0-0.142,rounded)*0.56;
}

fn gelatin(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let cycle=fract(t*0.86+0.60);
    let air=4.0*cycle*(1.0-cycle);
    let stretch=0.74+0.42*smoothstep(0.0,0.54,air)+0.071*sin(cycle*fxTau*2.0);
    let height=0.142*stretch+0.251*air+0.012;
    let turn=fxRotate(0.33*sin(t*1.43));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-height,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let icy=vec3f(0.28,0.93,1.0);
    let gel=vec3f(0.57,0.109,1.0);
    let shadow=fxFloor(ro,rd,gel*0.26,0.37);
    var c=shadow;
    if rd.y<0.0 {
        let ground=length((ro-rd*ro.y/rd.y).xz);
        let puddle=0.253+0.079*cycle;
        c*=mix(0.24,1.0,smoothstep(0.041,0.271,ground));
        c+=gel*0.35*exp(-37.0*abs(ground-0.19))*(1.0-air);
        c+=icy*fxGlow(ground-puddle,0.003)*smoothstep(0.0,0.039,cycle)*(1.0-smoothstep(0.0,0.77,cycle));
    }
    let span=boxRange(o,d,vec3f(-0.31),vec3f(0.31));
    var s=span.x;
    var limit=6.0;
    for (var k=0;k<70 && s<span.y;k++) {
        let p=o+d*s;
        let sd=hopShape(p,stretch);
        if sd<0.00037 {
            limit=s;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*hopShape(p+e.xyy,stretch)+e.yyx*hopShape(p+e.yyx,stretch)
                   +e.yxy*hopShape(p+e.yxy,stretch)+e.xxx*hopShape(p+e.xxx,stretch));
            let reflected=reflect(d,n);
            let bent=refract(d,n,0.76);
            let edge=pow(1.0-clamp(-dot(d,n),0.0,1.0),1.67);
            let uv=p*vec3f(sqrt(stretch),1.0/stretch,sqrt(stretch));
            let diffusion=fbm3(uv*12.0+vec3f(0,-1.64*t,0));
            let pool=smoothstep(-0.02,0.194,-uv.y);
            let coat=mix(0.73*gel,vec3f(0.252,0.58,1.0),pool);
            c=coat*(0.66+0.37*diffusion)+edge*icy*0.94;
            c+=gel*(0.47+0.22*sin(t*6.3))*pow(max(0.0,n.y),2.1);
            c+=icy*pow(max(0.0,-n.y),2.2)*0.67;
            for(var j=0;j<24;j++){
                let f=f32(j);
                let phase=fract(t*0.58+0.618*f);
                let orbit=fxPolar(f*2.44+phase*3.8+5.86*hash21(vec2f(16.7,f)))*(0.051+0.095*hash21(vec2f(f,7.4)));
                let bubble=vec3f(orbit.x,(phase-0.5)*0.251,orbit.y);
                let dist=fxRay(bubble-p,bent);
                let cheeks=length(vec2f(uv.x,1.41*uv.y));
                let clear=mix(0.093,1.0,smoothstep(0.081,0.148,cheeks));
                c+=icy*fxGlow(dist-0.003-0.006*hash21(vec2f(f,0.4)),0.0017)*sin(3.14159*phase)*clear*0.37;
            }
            if uv.z>0.101 {
                let eye=vec2f(abs(uv.x)-0.059,uv.y-0.007);
                let blink=1.0-0.86*pow(max(0.0,cos(3.28*t)),45.0);
                let socket=length(vec2f(eye.x,eye.y*0.61/blink))-0.020;
                let gleam=length(eye-vec2f(-0.006,blink*0.013))-0.006;
                let mouth=length(vec2f(uv.x,uv.y+0.026))-0.025;
                let smile=max(abs(mouth)-0.0032,uv.y+0.031);
                let ink=vec3f(0.018,0.005,0.069);
                c=mix(c,ink,1.0-smoothstep(-0.001,0.0015,min(smile,socket)));
                c+=vec3f(1.0)*(1.0-smoothstep(0.0,0.002,gleam))*blink;
                let cheek=vec2f(abs(uv.x)-0.097,(uv.y+0.029)*2.2);
                c+=vec3f(0.89,0.054,0.08)*exp(-dot(cheek,cheek)*1752.0);
            }
            let inner=0.136*pow(abs(n.x),2.0);
            c+=icy*inner;
            let white=pow(max(0.0,dot(reflected,normalize(vec3f(-0.52,0.88,0.36)))),18.0);
            let rim=pow(max(0.0,dot(reflected,normalize(vec3f(0.74,0.49,-0.68)))),24.0);
            c+=vec3f(0.87,0.92,1.0)*(0.96*white+0.71*rim);
            break;
        }
        s+=sd*0.89;
    }
    for(var i=0;i<21;i++) {
        let f=f32(i);
        let speed=hash21(vec2f(1.5,f));
        let age=clamp((cycle-0.054*speed)/(0.45+speed*0.38),0.0,1.0);
        let progress=4.0*age*(1.0-age);
        let dir=fxPolar(2.39*f+t*0.31)*(0.18+0.19*age);
        let center=vec3f(dir.x,0.018+(0.034+0.278*speed)*progress,dir.y);
        let radius=(0.008+speed*0.019)*progress;
        let hit=fxBall(ro-center,rd,radius);
        if hit.x<hit.y && hit.x<limit {
            let normal=normalize(ro+rd*hit.x-center);
            let edge=pow(clamp(1.0+dot(normal,rd),0.0,1.0),2.2);
            let glint=pow(max(0.0,dot(normal,normalize(vec3f(-0.7,0.46,0.58)))),6.0);
            c=gel*0.84+icy*edge+vec3f(glint);
            limit=hit.x;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)-dpdy(rd))*0.247;
    return 0.5*(gelatin(ro,normalize(rd+delta),time)+gelatin(ro,normalize(rd-delta),time));
}
