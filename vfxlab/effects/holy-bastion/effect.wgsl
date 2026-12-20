const stone=vec3f(0.64,0.63,0.79);
const amber=vec3f(1.0,0.58,0.094);
const tile=vec3f(0.058,0.15,0.44);
const lumen=vec3f(0.16,0.76,1.0);

fn tower(p:vec3f,t:f32)->vec3f {
    let r=length(p.xz);
    let f=fxFold(p.xz,6.0);
    let v=vec2f(f.x-0.259,f.y);
    let a=fxFold(v,8.0);
    let h=0.228+0.089*cos(2.13*t+1.0472*f.z);
    let post=max(a.x-0.061,max(p.y-h,-p.y));
    let band=max(a.x-0.069,abs(p.y-h+0.024)-0.012);
    let foot=max(a.x-0.073,abs(p.y-0.031)-0.031);
    let merlon=max(max(a.x-0.071,abs(a.y)-0.014),abs(p.y-h-0.006)-0.022);
    let turret=min(min(post,merlon),foot);
    var hit=vec3f(turret,1,h);
    if band<hit.x {hit=vec3f(band,2,h);}
    let orb=length(vec3f(v,p.y-h-0.057))-0.026;
    if orb<hit.x {hit=vec3f(orb,4,h);}
    let walls=fxFold(fxRotate(0.523599)*p.xz,6.0);
    let wall=max(abs(walls.x-0.223)-0.019,max(-p.y,p.y-0.109));
    let top=max(abs(walls.x-0.223)-0.026,abs(p.y-0.111)-0.009);
    if wall<hit.x {hit=vec3f(wall,1,0.11);}
    if top<hit.x {hit=vec3f(top,2,0.11);}
    let y=0.365+0.078*sin(t*2.13);
    let core=max(f.x-0.104,max(-p.y,p.y-y));
    let collar=max(f.x-0.118,abs(p.y-y)-0.014);
    let roof=max(f.x+0.72*(p.y-y)-0.129,y-p.y);
    if core<hit.x {hit=vec3f(core,1,y);}
    if collar<hit.x {hit=vec3f(collar,2,y);}
    if roof<hit.x {hit=vec3f(roof,3,y);}
    let finial=length(vec2f(r,p.y-y-0.179))-0.023;
    if finial<hit.x {hit=vec3f(finial,2,y);}
    return vec3f(hit.x*0.67,hit.yz);
}

fn fortify(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.16*t);
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,tile*0.32,0.338);
    let zone=boxRange(o,d,vec3f(-0.349,-0.003,-0.349),vec3f(0.349,0.664,0.349));
    var k=zone.x;
    var depth=7.0;
    for(var j=0;j<119 && k<zone.y;j++){
        let p=o+d*k;
        let h=tower(p,t);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*tower(p+e.xyy,t).x+e.yyx*tower(p+e.yyx,t).x
                           +e.yxy*tower(p+e.yxy,t).x+e.xxx*tower(p+e.xxx,t).x);
            let f=fxFold(p.xz,6.0);
            let r=length(p.xz);
            let q=fxFold(vec2f(f.x-0.259,f.y),8.0);
            let angle=atan2(p.z,p.x);
            let seam=abs(fract(p.y*33.0)-0.5);
            let patina=0.58+0.21*noise3(p*158.0)+0.12*n.x+0.24*n.y;
            col=stone*patina*select(1.0,0.52,seam<0.038);
            let slit=select(abs(q.y)-0.007,abs(f.y)-0.016,r<0.158);
            let y=p.y-h.z+0.081;
            let window=max(abs(y)-0.041,slit+0.29*max(0.0,y-0.019));
            if h.z>0.119 && window<0.0 && p.y>0.071 {col=amber*(1.21+0.35*cos(t*4.6+angle));}
            if h.y>1.5 {col=fxBrass(n,d,amber)+amber*0.091;}
            if h.y>2.5 {
                col=fxBrass(n,d,tile)+tile*0.18;
                if abs(f.y)-0.577*f.x> -0.005 {col=amber;}
            }
            if h.y>3.5 {col=lumen+fxBrass(n,d,lumen)*0.42;}
            break;
        }
        k+=h.x*0.82;
    }
    let apex=vec3f(0,0.544+0.078*sin(t*2.13),0);
    if dot(apex-o,d)<depth+0.027 {col+=amber*fxStar(apex-o,d,0.009);}
    var prev=vec3f(0);
    for(var j=0;j<=6;j++){
        let f=f32(j);
        let v=fxPolar(f*1.047198);
        let p=vec3f(0.259*v.x,0.285+0.089*cos(2.13*t+f*1.0472),0.259*v.y);
        if dot(p-o,d)<depth+0.029 {col+=lumen*fxStar(p-o,d,0.007);}
        if j>0 {
            let line=fxTrail(o,d,p,prev);
            let pulse=sin(t*4.3-f*1.0472);
            if line.z<depth {col+=amber*fxGlow(line.x,0.0026)*(0.71+0.27*pulse);}
            let ray=fxTrail(o,d,p,apex);
            if ray.z<depth {col+=lumen*fxGlow(ray.x,0.0018)*(0.36+0.27*pulse);}
        }
        prev=p;
    }
    for(var j=0;j<54;j++){
        let f=f32(j);
        let u=fract(t*0.46+f*0.618);
        let v=fxPolar(f*2.27-0.94*u)*(0.337-0.041*u);
        let p=vec3f(v.x,0.07+0.483*u,v.y);
        if dot(p-o,d)<depth {
            col+=mix(amber,lumen,u)*fxGlow(fxRay(p-o,d),0.0028)*sin(u*3.14159);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(fortify(ro,normalize(rd+v),time)+fortify(ro,normalize(rd-v),time));
}
