fn wheel(p: vec3f, time: f32, center: f32) -> vec3f {
    let turn=fxRotate(0.25*sin(time*1.71)+0.34);
    let q=turn*p.xz;
    let xy=fxRotate(time*0.933)*vec2f(q.x,p.y-center);
    return vec3f(xy,q.y);
}

fn metal(q: vec3f) -> vec2f {
    let r=length(q.xy);
    let arm=fxFold(q.xy,8.0);
    let rim=max(abs(r-0.216)-0.028,abs(q.z)-0.012)-0.005;
    let raised=length(vec2f(abs(r-0.214)-0.026,abs(q.z)-0.017))-0.0038;
    let crest=(abs(arm.y)+0.6*abs(arm.x-0.204)+abs(q.z)*0.9-0.042)*0.68;
    let fillet=max(abs(q.z)-0.016,abs(arm.y)-0.008);
    let radial=max(fillet,max(0.04-arm.x,arm.x-0.19));
    let hub=length(vec2f(abs(q.z),r-0.055))-0.014;
    var hit=vec2f(min(rim,radial),1.0);
    let detail=min(min(raised,crest),hub);
    if detail<hit.x {hit=vec2f(detail,2);}
    return hit;
}

fn trace(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let cycle=time*2.51;
    let h=0.331+0.121*sin(cycle);
    let water=0.089;
    let xSection=sqrt(max(0.0,0.216*0.216-(h-water)*(h-water)));
    let turn=fxRotate(-0.25*sin(time*1.71)-0.34);
    let xz=turn*vec2f(xSection,0);
    let boiling=1.0-smoothstep(0.29,0.42,h);
    let heat=0.33+0.67*smoothstep(0.12,0.43,h);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),water);
    let stone=vec3f(0.11,0.15,0.21);
    let orange=vec3f(1.0,0.16,0.022);
    let ice=vec3f(0.27,0.77,1.0);
    var col=studio(rd);
    var depth=8.0;
    if plane>0.0 {
        let p=(ro+rd*plane).xz;
        let r=length(p);
        let dist=min(length(p-xz),length(p+xz));
        let rough=fbm3(vec3f(p*22.0,time*0.7));
        let phi=vec2f(length(p-xz),length(p+xz))*132.0-time*16.0+rough*2.1;
        let waves=cos(phi)*0.5+0.5;
        let ripple=0.5*(waves.x+waves.y);
        let crest=pow(waves.x,5.0)*0.51+pow(waves.y,5.0)*0.51;
        let pool=exp(-r*r*10.0);
        let calm=vec3f(0.016,0.079,0.131)*(0.47+rough);
        col+=pool*(calm+ice*boiling*(0.21*crest+0.042*rough));
        col+=ice*fxGlow(dist,0.029)*boiling*0.66;
        let ghost=ro-vec3f(0,2.0*water,0);
        let surface=vec3f(p.x,water,p.y);
        let reflected=normalize(vec3f(rd.x,-rd.y,rd.z)+boiling*vec3f(rough-0.5,ripple-0.5,0.0)*0.17);
        let origin=wheel(surface,time,h);
        let direction=wheel(reflected,time,0);
        let hit=fxPlane(origin,direction,vec3f(0,0,1),0);
        if hit>0 {
            let mirror=origin+hit*direction;
            let distMirror=abs(length(mirror.xy)-0.216);
            let tint=mix(ice,orange,heat);
            col+=tint*fxGlow(distMirror,0.022)*0.29*(0.3+0.7*ripple)*exp(-hit*1.04);
        }
        let offset=vec3f(0,-h,0)-ghost;
        let halo=fxRay(offset,rd);
        col+=orange*exp(-halo*halo*36.0)*(0.11+0.15*rough)*heat;
        depth=plane;
    }
    let o=wheel(ro,time,h);
    let d=wheel(rd,time,0.0);
    let span=boxRange(o,d,vec3f(-0.281,-0.281,-0.06),vec3f(0.281,0.281,0.06));
    var t=span.x;
    for(var i=0;i<93 && t<min(span.y,depth);i++){
        let q=o+d*t;
        let hit=metal(q);
        if hit.x<0.00037 {
            let world=ro+rd*t;
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*metal(q+e.xyy).x+e.yyx*metal(q+e.yyx).x
                          + e.yxy*metal(q+e.yxy).x+e.xxx*metal(q+e.xxx).x);
            let a=atan2(q.y,q.x);
            let pulse=0.7+0.24*sin(a*16.0+time*3.1);
            let grain=fbm3(q*63.0);
            let thermal=heat*smoothstep(0.08,0.31,world.y+0.056*grain);
            let rim=1.0-clamp(-dot(d,n),0.0,1.0);
            let tint=select(stone,vec3f(0.74,0.44,0.17),hit.y>1.5);
            let blue=fxBrass(n,d,tint)*(0.56+grain*0.64)+ice*(1.0-thermal)*0.35;
            let hot=mix(orange,vec3f(1.09,0.77,0.19),grain*pulse+0.14*rim);
            col=mix(blue,hot*1.36,thermal*select(1.0,0.72,hit.y>1.5));
            let z=fxFold(q.xy,40.0);
            let glyph=abs(0.64*abs(z.x-0.218)+abs(z.y)-0.0093);
            if abs(q.z)>0.013 && hit.y<1.5 {
                col+=mix(ice,vec3f(1.0,0.92,0.54),thermal)*fxGlow(glyph,0.00145);
            }
            depth=t;
            break;
        }
        t+=hit.x*0.74;
    }
    let region=boxRange(ro,rd,vec3f(-0.42,water,-0.35),vec3f(0.42,0.68,0.35));
    let stepSize=(min(depth,region.y)-region.x)/57.0;
    if stepSize>0.0 && boiling>0.0 {
        var trans=1.0;
        var gas=vec3f(0);
        for(var i=0;i<57;i++){
            let p=ro+rd*(region.x+(f32(i)+0.50)*stepSize);
            let y=(p.y-water)/0.59;
            let q=p.xz-vec2f(0.089*y*sin(time*2.1-y*11.0),y*0.082);
            let r=min(length(q-xz*(1.0+0.51*y)),length(q+xz*(1.0+0.51*y)));
            let f=fbm3(vec3f(q.x,p.y-0.55*time,q.y)*18.0);
            let vapor=smoothstep(-0.056,0.08,0.043+0.071*y-r+0.29*(f-0.52));
            let alpha=1.0-exp(-stepSize*vapor*boiling*10.0*(1.0-smoothstep(0.02,0.96,y)));
            gas+=trans*alpha*mix(vec3f(0.33,0.59,0.76),vec3f(0.93,0.93,0.9),f);
            trans*=1.0-alpha;
        }
        col=col*trans+gas;
    }
    for(var j=0;j<40;j++){
        let seed=f32(j);
        let age=fract(seed*0.619+time*1.63);
        let radius=0.11+hash21(vec2f(seed,3.8))*0.12;
        let offset=select(xz,-xz,j%2==0)+fxPolar(seed*2.4)*radius*age;
        let pos=vec3f(offset.x,water+0.51*age*(1.0-age),offset.y);
        if dot(pos-ro,rd)<depth {
            col+=ice*fxGlow(fxRay(pos-ro,rd),0.0023)*boiling*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
