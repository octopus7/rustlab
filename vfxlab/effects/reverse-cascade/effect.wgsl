fn elevation(t:f32)->f32 {return 0.428+0.057*sin(2.1*t);}

fn flows(h:f32,t:f32)->vec2f {
    let u=clamp(h/elevation(t),0.0,1.0);
    let ring=0.179+0.142*sin(2.39*u+0.183)+0.018*sin(9.39*u-4.13*t);
    let arch=0.059*sqrt(max(0.0,1.0-u));
    return vec2f(ring+arch-0.025*u*u,0.61*(1.0-u)+0.218*t+0.1*sin(5.34*u-1.66*t));
}

fn island(p:vec3f,t:f32)->vec2f {
    let r=length(p.xz);
    let h=p.y-elevation(t);
    let v=vec3f(fxRotate(0.21*t)*p.xz,h);
    let rock=noise3(v*16.0)-0.5;
    let grain=noise3(v*42.0)-0.5;
    let cliff=max(r-0.239-min(0.0,h+0.06)*1.24+0.052*rock+0.021*grain,
                  max(h+0.019,-h-0.257));
    let rim=length(vec2f(r-0.202+0.021*rock,h+0.021+0.016*grain))-0.037;
    let lip=length(vec2f(r-0.071-0.015*rock,h-0.027))-0.034;
    let crater=max(r-0.159+0.017*rock,abs(h+0.015)-0.013);
    let upper=min(lip,min(cliff,rim));
    let lake=max(r-0.346+0.049*rock,abs(p.y-0.018)-0.015-0.009*grain);
    let brim=length(vec2f(r-0.344+0.039*rock,p.y+0.005))-0.041-0.013*grain;
    let liquid=min(crater,lake);
    let solid=min(min(upper,liquid),brim);
    return vec2f(solid*0.49,select(0.0,1.0,liquid<min(upper,brim)));
}

fn molten(q:vec3f,t:f32)->vec3f {
    let f=fbm3(q*vec3f(14.8,9.1,14.8)+vec3f(0,0.42*t,0));
    let stria=noise3(q*37.0+f*2.3);
    let seam=abs(f+0.091*stria-0.521);
    let hot=1.0-smoothstep(0.002,0.119,seam);
    let red=vec3f(1.38,0.094,0.008);
    let orange=vec3f(1.63,0.82,0.034);
    let cold=vec3f(0.196,0.036,0.031);
    return mix(cold,mix(red,orange,hot*hot),smoothstep(0.024,0.43,hot));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let domain=boxRange(ro,rd,vec3f(-0.456,0,-0.456),vec3f(0.456,0.637,0.456));
    let gold=vec3f(1.0,0.578,0.071);
    let ember=vec3f(1.0,0.124,0.018);
    var col=fxFloor(ro,rd,ember*0.44,0.326);
    var limit=9.0;
    var t=domain.x;
    for(var k=0;k<111 && t<domain.y;k++){
        let p=ro+rd*t;
        let h=island(p,time);
        if h.x<0.00061 {
            limit=t;
            let e=vec2f(0.001,-0.001);
            let n=normalize(e.xyy*island(p+e.xyy,time).x+e.yxy*island(p+e.yxy,time).x
                           +e.xxx*island(p+e.xxx,time).x+e.yyx*island(p+e.yyx,time).x);
            let h0=p.y-elevation(time);
            let rock=vec3f(fxRotate(0.21*time)*p.xz,h0);
            let texture=fbm3(rock*27.0);
            let cuts=fxGlow(abs(texture-0.534),0.018);
            let key=max(0.0,dot(n,normalize(vec3f(-0.52,0.67,0.29))));
            let basalt=vec3f(0.157,0.172,0.249)*(0.41+0.79*texture+0.52*key);
            col=basalt+ember*(0.51*cuts+0.21*exp(-18.0*abs(h0)));
            if p.y<0.071 {col=col*0.61+ember*cuts*0.27;}
            if h.y>0.5 {
                let lava=mix(p,vec3f(p.x,h0,p.z),smoothstep(0.071,0.29,p.y));
                col=molten(lava,time);
            }
            break;
        }
        t+=h.x*0.83;
    }
    let len=min(domain.y,limit)-domain.x;
    if len>0.0{
        let count=ceil(len/0.0047);
        let ds=len/count;
        let u=0.37+0.26*hash21(floor(rd.xy*frame.size*2.83));
        var trans=1.0;
        var light=vec3f(0);
        for(var k=0;k<i32(count) && trans>0.008;k++){
            let p=ro+rd*(domain.x+(f32(k)+u)*ds);
            let path=flows(p.y,time);
            let fold=fxFold(fxRotate(-path.y)*p.xz,4.0);
            let q=vec3f(fold.x-path.x,p.y-time*0.561,fold.y);
            let v=p.y-elevation(time);
            let upright=length(q.xz*vec2f(1.22,0.75));
            let arch=length(vec2f(length(vec2f(fold.x-0.155,v-0.011))-0.08,fold.y*0.81));
            let rim=max(arch,-v);
            let off=min(max(upright,v+0.021),rim);
            if off>0.107 {continue;}
            let noise=fbm3(q*vec3f(34.1,8.1,34.1))-0.5;
            let wave=0.036-off+noise*0.059;
            let cap=1.0-smoothstep(0.106,0.138,v-noise*0.03);
            let fill=smoothstep(-0.011,0.009,wave)*cap;
            let a=1.0-exp(-ds*fill*71.0);
            let tint=molten(q*vec3f(1.2,0.71,1.1),time);
            light+=trans*a*(tint+ember*0.37);
            trans*=1.0-a;
        }
        col=col*trans+light;
    }
    for(var i=0;i<123;i++){
        let f=f32(i);
        let age=fract(0.67*time+f*0.61803);
        let h=age*(elevation(time)+0.109);
        let path=flows(h,time);
        let axis=fxPolar(f*fxTau/4.0+path.y);
        let point=axis*(path.x-0.093*smoothstep(0.77,1.0,age))+fxPolar(5.49*f+age*6.28)*0.084;
        let v=vec3f(point.x,h,point.y)-ro;
        if dot(v,rd)<limit+0.011 {
            let w=0.0013+0.0028*hash21(vec2f(f,11.2));
            col+=gold*fxGlow(fxRay(v,rd),w)*sin(3.14*age);
        }
    }
    return col;
}
