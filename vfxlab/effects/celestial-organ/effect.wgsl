// Thirteen voiced pipes are arranged in a shallow arc. A triad hands off
// to the next while the previous pipes retain a short-lived afterglow.
fn pipeOrigin(k: f32) -> vec3f {
    let u=k-6.0;
    return vec3f(u*0.058,0.318+0.256*exp(-0.26*abs(u))+0.057*cos(1.82*u),0.006*u*u-0.084);
}

fn stopWeight(k: f32, time: f32) -> f32 {
    let beat=time*1.88;
    var intensity=0.0;
    for(var i=0;i<3;i++) {
        let j=floor(beat)-f32(i);
        let chord=round(3.0+2.68*sin(j*1.732));
        let delta=abs(k-chord);
        let tone=min(delta,min(abs(k-chord-4.0),abs(k-chord-7.0)));
        let age=beat-j;
        intensity+=exp(-tone*4.2)*exp(-1.56*age)*smoothstep(0.0,0.086,age);
    }
    return min(intensity,1.0);
}

fn casing(p: vec3f) -> vec3f {
    let k=clamp(round(p.x/0.058)+6.0,0.0,12.0);
    let centre=pipeOrigin(k);
    let q=p-centre;
    let r=length(q.xz);
    let cylinder=max(abs(r-0.021)-0.0027,max(q.y,0.048-p.y));
    let mouth=fxBox(vec3f(q.x,p.y-0.177,q.z-0.023),vec3f(0.016,0.022,0.018));
    let pipe=max(cylinder,-mouth);
    let cap=length(vec2f(r-0.023,abs(q.y+0.016)-0.012))-0.0043;
    let cuff=length(vec2f(r-0.024,abs(p.y-0.177)-0.033))-0.004;
    let base=max(r-0.028,abs(p.y-0.078)-0.041);
    let band=min(min(cuff,cap),base);
    let u=p.z-1.782*p.x*p.x+0.084;
    let stage=fxBox(vec3f(p.x,p.y-0.031,u),vec3f(0.369,0.018,0.054))-0.007;
    var s=vec3f(pipe*0.84,1,k);
    if band<s.x {s=vec3f(band,2,k);}
    if stage*0.50<s.x {s=vec3f(stage*0.50,3,k);}
    return s;
}

fn organ(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(0.27*sin(0.77*time));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=(vec3f(a.x,ro.y,a.y)-fxCenter)*1.086+fxCenter;
    let d=vec3f(b.x,rd.y,b.y);
    let bound=boxRange(o,d,vec3f(-0.386,0,-0.152),vec3f(0.386,0.66,0.241));
    let gold=vec3f(1.0,0.633,0.19);
    let ruby=vec3f(0.94,0.11,0.23);
    let sapphire=vec3f(0.16,0.47,1.0);
    var col=fxFloor(ro,rd,vec3f(0.082,0.059,0.14),0.42);
    var depth=8.0;
    var t=bound.x;
    for(var i=0;i<116 && t<bound.y;i++){
        let p=o+d*t;
        let hit=casing(p);
        if hit.x<0.00034 {
            depth=t;
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*casing(p+e.xyy).x+e.yyx*casing(p+e.yyx).x
                          +e.yxy*casing(p+e.yxy).x+e.xxx*casing(p+e.xxx).x);
            let level=stopWeight(hit.z,time);
            let q=p-pipeOrigin(hit.z);
            let ink=mix(sapphire,ruby,hit.z/12.0);
            col=fxBrass(n,d,vec3f(0.49,0.54,0.67));
            let groove=abs(abs(q.x)+0.26*abs(p.y-0.261)-0.013);
            if q.z>0.01 {col+=gold*0.71*fxGlow(groove,0.0013);}
            if hit.y>1.5 {col=fxBrass(n,d,gold);}
            if hit.y>2.5 {col=fxBrass(n,d,vec3f(0.32,0.059,0.048));}
            let cavity=max(0.0,-dot(n.xz,normalize(q.xz+0.00001)));
            col*=1.0-0.91*cavity;
            col+=ink*level*(1.37*cavity+0.62*exp(-abs(p.y-0.177)*9.0)+0.77*exp(-abs(q.y)*12.0));
            break;
        }
        let edge=(0.058*(hit.z-6.0)+0.02903*sign(d.x)-p.x)/select(1.0,d.x,abs(d.x)>1e-5);
        t+=min(hit.x*0.90,select(10.0,edge,edge>0.00004 && abs(d.x)>1e-5));
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    for(var j=0;j<13;j++){
        let k=f32(j);
        let pos=pipeOrigin(k);
        let ink=mix(sapphire,ruby,k/12.0);
        let level=stopWeight(k,time);
        let end=pos+vec3f(0,0.052+level*min(0.139,0.687-pos.y),0);
        let column=fxTrail(o,d,pos,end);
        if column.z<depth {
            col+=ink*(0.21+level*1.12)*fxGlow(column.x,0.018)*(1.0-column.y);
        }
        if dot(end-o,d)<depth { col+=mix(gold,ink,0.53)*fxStar(end-o,d,0.005)*(0.21+level); }
        if floorT>0.0 && floorT<depth {
            let delta=(o+d*floorT).xz-pos.xz;
            col+=ink*level*exp(-dot(delta,delta)*61.0)*0.53;
        }
        let jet=vec3f(pos.x,0.17,pos.z+0.026);
        if dot(jet-o,d)<depth {
            col+=ink*level*fxGlow(fxRay(jet-o,d),0.026);
        }
    }
    // The voices pass the chord along two arcing strings of light.
    for(var j=0;j<2;j++){
        let k=floor(3.5+2.68*sin(floor(time*1.88)*1.732));
        let start=pipeOrigin(k+select(0.0,4.0,j==1));
        let finish=pipeOrigin(k+select(4.0,7.0,j==1));
        let age=fract(time*1.88);
        let envelope=sin(age*3.14159);
        var last=start;
        var glint=vec2f(0.0);
        for(var i=1;i<=27;i++){
            let h=f32(i)/27.0;
            let cap=sin(3.14159*h);
            let pos=mix(start,finish,h)+vec3f(0,0.167,0.027)*cap;
            let seg=fxTrail(o,d,last,pos);
            if seg.z<depth+0.003 {
                let wave=(f32(i)-1.0+seg.y)/27.0;
                glint=max(glint,vec2f(fxGlow(seg.x,0.0018),fxGlow(seg.x,0.0060)*exp(-abs(wave-age)*25.0)));
            }
            last=pos;
        }
        col+=gold*(glint.x*0.53+glint.y)*envelope;
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(organ(ro,normalize(rd+0.23*(du+dv)),time)
             + organ(ro,normalize(rd-0.23*(du+dv)),time));
}
