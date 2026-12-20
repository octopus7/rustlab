// A bowed instrument. The string contact point moves slowly down the
// bridge while the bow slides at a faster rate along its own axis.
fn fiddle(p: vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let bass=length((q.xy-vec2f(0,-0.139))*vec2f(0.83,1))-0.119;
    let upper=length((q.xy-vec2f(0,0.046))*vec2f(0.84,1))-0.097;
    let waist=length((q.xy-vec2f(0.154,-0.032))*vec2f(0.83,1.14))-0.062;
    let waistFill=max(q.x-0.074,abs(q.y+0.029)-0.062);
    let silhouette=max(min(min(bass,upper),waistFill),-waist);
    let plate=max(silhouette*0.83,abs(q.z)-0.043)-0.006;
    let shell=length(vec2f(silhouette+0.004,abs(q.z)-0.049))-0.006;
    let soundHole=abs(q.x-0.055+0.008*sin((q.y+0.064)*53.0));
    let hole=max(abs(q.y+0.067)-0.043,soundHole-0.0044);
    let ends=length(vec2f(q.x-0.055+sign(q.y+0.067)*0.008,abs(q.y+0.067)-0.043))-0.008;
    let opening=max(min(hole,ends),0.028-q.z);
    let neck=fxBox(q-vec3f(0,0.193,0),vec3f(0.021,0.117,0.023))-0.004;
    let pegbox=fxBox(q-vec3f(0,0.272,0),vec3f(0.032,0.049,0.027))-0.003;
    let scroll=length(vec2f(length(q.yz-vec2f(0.348,0.014))-0.017,q.x))-0.019;
    let body=min(min(max(plate,-opening),neck),min(scroll,pegbox));
    var s=vec2f(body,1);
    let finger=fxBox(q-vec3f(0,0.116,0.056-0.073*q.y),vec3f(0.029-0.054*q.y,0.135,0.007))-0.003;
    let tail=fxBox(q-vec3f(0,-0.198,0.062),vec3f(0.026+0.119*(q.y+0.198),0.048,0.007))-0.005;
    let peg=length(vec3f((q.x-0.054)*0.63,abs(q.y-0.275)-0.029,q.z*1.4))-0.012;
    let wood=min(finger,min(tail,peg));
    if wood<s.x {s=vec2f(wood,2);}
    let axle=fxBox(vec3f(q.x,abs(q.y-0.275)-0.029,q.z),vec3f(0.056,0.005,0.005));
    let bridge=fxBox(q-vec3f(0,-0.061,0.073),vec3f(0.042,0.0025,0.021))-0.003;
    let jewel=length(q-vec3f(0,-0.204,0.07))-0.015;
    let pin=length(vec2f(length(q.xz)-0.012,q.y+0.264))-0.009;
    let gold=min(min(axle,bridge),min(jewel,min(shell,pin)));
    if gold<s.x {s=vec2f(gold,3);}
    return s;
}

fn recital(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(0.34+0.16*sin(time*1.2));
    let tilt=fxRotate(-0.33+0.041*sin(1.6*time));
    let origin=ro-fxCenter;
    let a=spin*origin.xz;
    let b=spin*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,origin.y),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let copper=vec3f(1.0,0.47,0.12);
    let pearl=vec3f(0.96,0.71,0.38);
    let bounds=boxRange(o,d,vec3f(-0.176,-0.278,-0.07),vec3f(0.176,0.396,0.102));
    var t=bounds.x;
    var depth=8.0;
    var col=fxFloor(ro,rd,vec3f(0.173,0.064,0.033),0.31);
    for(var i=0;i<110 && t<bounds.y;i++) {
        let p=o+d*t;
        let hit=fiddle(p);
        if hit.x<0.00037 {
            let e=vec2f(0.00044,-0.00044);
            let n=normalize(e.xyy*fiddle(p+e.xyy).x+e.yyx*fiddle(p+e.yyx).x
                          +e.yxy*fiddle(p+e.yxy).x+e.xxx*fiddle(p+e.xxx).x);
            depth=t;
            let grain=0.72+0.47*noise3(p*vec3f(164,18,73));
            let stain=mix(vec3f(0.47,0.086,0.038),vec3f(0.86,0.31,0.051),1.0-smoothstep(0.015,0.148,abs(p.x)));
            let light=0.42+0.57*max(0.0,dot(n,normalize(vec3f(0.54,0.71,0.68))));
            col=stain*grain*light+0.34*fxBrass(n,d,stain);
            if hit.y>1.5 {col=vec3f(0.033,0.027,0.042)+0.16*fxBrass(n,d,vec3f(0.134,0.097,0.059));}
            if hit.y>2.5 {col=fxBrass(n,d,pearl);}
            if p.z<0.044 && p.z>0.0 && abs(p.y+0.066)<0.054 && abs(p.x)<0.082 {col*=0.061;}
            break;
        }
        t+=hit.x*0.78;
    }
    let bow=0.096*sin(3.8*time);
    let y=0.003+0.024*sin(time*1.23);
    let beat=abs(cos(3.8*time));
    let touch=vec3f(0,y,0.089);
    let axis=normalize(vec3f(1,0.127+0.094*cos(2.42*time),0));
    let left=touch+axis*(bow-0.281);
    let right=touch+axis*(bow+0.281);
    let back=vec3f(0.0,0.031,0.022);
    let wood=fxTrail(o,d,left+back,right+back);
    let hair=fxTrail(o,d,left,right);
    let tip=fxTrail(o,d,left,left+back);
    let grip=fxTrail(o,d,right,right+back);
    if wood.z<depth && wood.x<0.0053 {col=copper*(0.54+0.46*wood.x/0.0053);depth=wood.z;}
    if hair.z<depth && hair.x<0.0033 {col=pearl;depth=hair.z;}
    if min(tip.z,grip.z)<depth && (tip.x<0.006 || grip.x<0.012) {col=pearl*0.83;}
    for(var j=0;j<4;j++) {
        let f=f32(j)-1.5;
        let bridge=vec3f(f*0.012,-0.06,0.096);
        let shaft=vec3f(f*0.008,0.244,0.053);
        let p=fxTrail(o,d,bridge,shaft);
        let q=fxTrail(o,d,bridge,vec3f(f*0.011,-0.173,0.074));
        let energy=0.36+0.45*beat*pow(0.5+0.5*sin(time*8.0+1.31*f),2.0);
        if p.z<depth {col+=pearl*energy*fxGlow(p.x,0.00136);}
        if q.z<depth {col+=pearl*energy*fxGlow(q.x,0.00136);}
    }
    if dot(touch-o,d)<depth+0.024 {
        col+=pearl*beat*fxStar(touch-o,d,0.010)+copper*0.49*fxGlow(fxRay(touch-o,d),0.036);
    }
    for(var j=0;j<46;j++) {
        let k=f32(j);
        let h=fract(time*0.637+0.618*k);
        let ang=k*2.4+h*3.4;
        let r=0.066+0.18*h;
        let p=touch+vec3f(r*cos(ang),0.274*h,r*sin(ang));
        if dot(p-o,d)<depth {col+=pearl*fxGlow(fxRay(p-o,d),0.0026)*sin(3.14159*h);}
    }
    for(var j=0;j<31;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,3.67));
        let h=fract(time*0.53+seed);
        let ang=k*2.47+h*3.16;
        let r=0.06+0.19*h;
        let p=touch+vec3f(r*cos(ang),0.24*h,r*sin(ang));
        if dot(p-o,d)<depth {col+=copper*fxStar(p-o,d,0.0024)*sin(3.14159*h);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(recital(ro,normalize(rd+0.23*(du+dv)),time)
             + recital(ro,normalize(rd-0.23*(du+dv)),time));
}
