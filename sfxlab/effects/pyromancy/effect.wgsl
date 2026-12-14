fn rune(p:vec2f,id:f32)->f32{
    let seed=hash21(vec2f(id,5.16));
    let q=vec3f(p,0);
    let spine=fxRod(q,vec3f(0,-0.66,0),vec3f(0,0.71,0));
    let arm=fxRod(q,vec3f(0,0.22,0),vec3f(0.51,0.65-0.62*seed,0));
    let foot=fxRod(q,vec3f(0,-0.41,0),vec3f(-0.51,0.23-0.52*seed,0));
    let top=fxRod(q,vec3f(-0.48,0.12,0),vec3f(0,0.61,0));
    let hook=fxRod(q,vec3f(0,-0.11,0),vec3f(0.46,-0.64,0));
    let knot=abs(length(p-vec2f(0,0.28))-0.366);
    let d=min(min(arm,foot),spine);
    if seed<0.31 {return min(d,top);}
    if seed<0.64 {return min(d,hook);}
    return min(knot,min(hook,foot));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let red=vec3f(1.0,0.103,0.019);
    let gold=vec3f(1.0,0.596,0.059);
    let white=vec3f(1.0,0.97,0.66);
    let seal=0.5+0.5*cos(time*2.34);
    var col=fxFloor(ro,rd,red*(0.26+0.41*seal),0.301);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0);
    if ground>0.0 {
        let q=(ro+rd*ground).xz;
        let r=length(q);
        let h=fxFold(fxRotate(time*0.38)*q,8.0);
        let mark=abs(h.x-0.265)+0.79*abs(h.y)-0.097;
        let thread=fxGlow(abs(r-0.355)-0.012,0.002)+fxGlow(mark,0.0021);
        let ember=fxGlow(fbm3(vec3f(22.9*q,0.27*time))-0.464,0.022);
        col+=gold*thread+red*ember*(1.0-smoothstep(0.23,0.352,r));
    }
    let body=boxRange(ro,rd,vec3f(-0.259,0,-0.259),vec3f(0.259,0.733,0.259));
    let len=body.y-body.x;
    var depth=8.0;
    if len>0.0 {
        var light=vec3f(0);
        var trans=1.0;
        let ds=len/85.0;
        for(var j=0;j<85;j++){
            let t=body.x+(f32(j)+0.5)*ds;
            let p=ro+t*rd;
            let q=fxRotate(5.3*p.y-2.36*time)*p.xz;
            let turbulence=fbm3(vec3f(q*21.0,p.y*8.7-5.73*time))-0.5;
            let radial=length(q+vec2f(0.031*sin(time*4.7+16.0*p.y),0));
            let h=0.068+0.047*seal+0.024*cos(18.1*p.y-5.6*time)-radial+0.161*turbulence;
            let burn=smoothstep(-0.022,0.071,h);
            let top=1.0-smoothstep(0.39+0.161*seal,0.719,p.y-0.13*turbulence);
            let opacity=1.0-exp(-ds*burn*29.0*top);
            let tint=mix(red*1.53,white*1.36,burn*burn);
            light+=trans*opacity*tint;
            trans*=1.0-opacity;
            if trans<0.4 {depth=min(depth,t);}
        }
        col=col*trans+light;
    }
    for(var layer=0;layer<3;layer++){
        let f=f32(layer);
        let phase=fract(time*0.317+f/3.0);
        let h=0.071+0.542*phase;
        let fade=smoothstep(0.0,0.146,phase)*(1.0-smoothstep(0.81,1.0,phase));
        let r=0.319-0.117*seal-0.059*phase;
        let a=dot(rd.xz,rd.xz);
        let b=dot(ro.xz,rd.xz);
        let c=dot(ro.xz,ro.xz)-r*r;
        let discriminant=b*b-a*c;
        if discriminant>0.0 {
            for(var side=-1;side<=1;side+=2){
                let t=(-b+f32(side)*sqrt(discriminant))/max(a,0.00001);
                let p=ro+t*rd;
                let y=p.y-h;
                if abs(y)>0.109 || p.y<0.0 || t>depth {continue;}
                let angle=atan2(p.z,p.x)+time*(0.77+0.176*f);
                let code=angle*18.0/fxTau;
                let uv=vec2f((fract(code)-0.5)*2.0,y*17.3);
                let id=floor(code)-18.0*floor(code/18.0);
                let mark=rune(uv,id+f*18.0);
                let lines=fxGlow(mark,0.074);
                let edge=fxGlow(abs(y)-0.057,0.0023);
                let fill=1.0-smoothstep(0.044,0.063,abs(y));
                let face=select(1.0,0.29,side>0);
                if side<0 {col*=1.0-0.62*fade*fill;}
                col+=face*fade*(gold*lines+red*edge+red*fill*0.19);
            }
        }
    }
    for(var i=0;i<99;i++){
        let f=f32(i);
        let age=fract(f*0.61803+time*0.527);
        let q=fxPolar(f*2.752+age*2.6+0.63*sin(f))*(0.13+0.184*hash21(vec2f(f,13.02)));
        let v=vec3f(q.x,age*0.678,q.y)-ro;
        if dot(v,rd)<depth {col+=gold*fxStar(v,rd,0.0021)*sin(3.14159*age);}
    }
    return col;
}
