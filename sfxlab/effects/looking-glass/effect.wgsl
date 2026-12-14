fn duskPanorama(q:vec2f,t:f32)->vec3f{
    let sky=vec3f(0.15,0.064,0.45);
    let amber=vec3f(1,0.486,0.167);
    let orchid=vec3f(0.88,0.214,0.44);
    let swell=noise2(vec2f(q.x*6.0,q.y*96.0+t*1.3))-0.5;
    let lake=smoothstep(0.0,0.09,-q.y-0.286);
    let v=vec2f(q.x+0.192*swell*lake,abs(q.y+0.286)-0.286+0.034*swell*lake);
    let haze=smoothstep(-0.23,0.73,v.y);
    var c=mix(amber,mix(orchid,sky,haze),sqrt(haze));
    let cloud=fbm(v*vec2f(2.7,14.0)+vec2f(1.2-t*0.064,0));
    c=mix(c,orchid*0.57+amber*0.33,smoothstep(0.464,0.673,cloud)*0.47);
    let sun=length(v-vec2f(0.241,0.124));
    c+=vec3f(1.0,0.92,0.63)*(1.0-smoothstep(0.171,0.176,sun)+0.43*fxGlow(sun,0.23));
    for(var i=0;i<4;i++){
        let j=f32(i);
        let h=0.64*fbm(vec2f(v.x*3.2-j*18.1,6.2))-0.38-j*0.083+abs(v.x)*0.261;
        let ridge=mix(vec3f(0.584,0.17,0.31),vec3f(0.072,0.036,0.16),j/3.0);
        c=mix(c,ridge,smoothstep(-0.001,0.007,h-v.y));
    }
    if q.y< -0.286{
        c=mix(c,sky,0.39+0.21*swell)*0.83+amber*0.82*fxGlow(v.x-0.241+0.136*sin(q.y*81.0+t),0.14)*noise2(v*vec2f(8.0,127.0));
    }
    return c;
}
fn giltFrame(p:vec3f)->f32{
    let u=p.xy*vec2f(1.0,0.788);
    let r=length(u);
    let a=atan2(u.y,u.x);
    let arch=length(vec2f(r-0.236,p.z))-0.019;
    let braid=length(vec2f(r-0.257-0.009*sin(20.0*a),p.z))-0.005;
    let bevel=length(vec2f(r-0.216,p.z))-0.0065;
    let knob=length(vec3f(p.x,p.y+0.532,p.z))-0.034;
    let stem=max(abs(p.y+0.415)-0.115,length(p.xz)-0.019-0.0035*sin(p.y*147.0));
    var m=min(min(min(arch,bevel),min(braid,knob)),stem);
    let fold=fxFold(fxRotate(-1.570796)*u,8.0);
    let jewel=length(vec3f((fold.x-0.255)*0.64,fold.y,p.z))-0.023;
    m=min(jewel,m);
    let trim=length(vec3f((fold.x-0.251)*0.76,abs(fold.y)-0.027,p.z))-0.01;
    return min(m,trim);
}
fn glassRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let gold=vec3f(0.99,0.51,0.149);
    let mint=vec3f(0.113,0.971,0.925);
    let lilac=vec3f(0.638,0.198,0.866);
    let roll=fxRotate(0.29+0.119*sin(t*1.8));
    let yaw=fxRotate(0.54*sin(1.0*t+0.85));
    let pitch=fxRotate(0.11);
    let delta=ro-fxCenter-vec3f(0,0.093+0.018*sin(2.0*t),0);
    let p=vec3f(yaw*delta.xz,delta.y).xzy;
    let w=vec3f(yaw*rd.xz,rd.y).xzy;
    let top=vec3f(p.x,pitch*p.yz);
    let dir=vec3f(w.x,pitch*w.yz);
    let o=vec3f(roll*top.xy,top.z);
    let d=vec3f(roll*dir.xy,dir.z);
    var c=fxFloor(ro,rd,lilac*0.284,0.38);
    var depth=4.0;
    let plane=fxPlane(o,d,vec3f(0,0,1),0.0);
    if plane>0.0{
        let q=o+d*plane;
        let radius=length(q.xy*vec2f(1,0.788));
        if radius<0.221{
            depth=plane;
            let hit=q.xy-vec2f(0.063,-0.03);
            let wave=length(hit)-fract(t*0.523)*0.49;
            let ripple=exp(-34.0*abs(wave))*sin(wave*159.0);
            let n=normalize(vec3f(q.xy*0.54+0.062*normalize(hit+1e-7)*ripple,sign(-d.z)));
            let view=reflect(d,n);
            let uv=transpose(roll)*(q.xy*3.3+view.xy*0.36);
            c=duskPanorama(uv,t);
            c+=mint*abs(ripple)*0.34+gold*fxGlow(radius-0.212,0.004);
            c+=vec3f(0.7,0.82,0.98)*fxGlow(uv.x-uv.y*0.42+0.44-0.27*sin(t*1.9),0.059)*0.26;
        }
    }
    let box=boxRange(o,d,vec3f(-0.299,-0.57,-0.047),vec3f(0.299,0.394,0.047));
    var s=box.x;
    for(var i=0;i<91;i++){
        if s>min(depth,box.y){break;}
        let q=o+d*s;
        let h=giltFrame(q);
        if h<0.00032 {
            let e=vec2f(0.00028,0.0);
            let n=normalize(vec3f(giltFrame(q+e.xyy),giltFrame(q+e.yxy),giltFrame(q+e.yyx))-h);
            let r=length(q.xy*vec2f(1.0,0.788));
            let enamel=smoothstep(0.013,0.024,abs(q.z))*smoothstep(0.0,0.008,0.019-abs(r-0.255));
            c=fxBrass(n,d,mix(gold,mint,enamel));
            c+=mint*enamel*0.33;
            c+=gold*fxGlow(abs(r-0.236)-0.012,0.0023)*0.38;
            depth=s;
            break;
        }
        s+=0.87*h;
    }
    for(var i=0;i<64;i++){
        let k=f32(i);
        let h=fract(0.207*t+k*0.618);
        let a=k*7.21+t*0.49;
        let spark=vec3f(0.39*cos(a),h*0.85-0.56,0.214*sin(a))-o;
        if dot(spark,d)<depth{
            c+=mix(lilac,gold,hash21(vec2f(k,23)))*fxStar(spark,d,0.002+0.002*hash21(vec2f(k,7)))*sin(h*3.141593)*0.71;
        }
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(glassRay(ro, normalize(rd+offset), time) + glassRay(ro, normalize(rd-offset), time));
}
