var<private> minted:f32;
var<private> squish:vec3f;
var<private> tip:mat2x2f;
var<private> settle:f32;
var<private> center:vec3f;

fn pigBody(p:vec3f)->vec3f {
    return (p-vec3f(0,0.227+settle,0))*squish;
}

fn pay(p:vec3f)->vec3f {
    let q=p-center;
    let v=tip*q.xz;
    return vec3f(v.x,q.y,v.y);
}

fn depositSurface(p:vec3f)->vec2f {
    let q=pigBody(p);
    let body=length(q*vec3f(0.93,1,0.8))-0.185;
    let slot=fxBox(q-vec3f(0,0.189,-0.031),vec3f(0.075,0.079,0.014));
    let back=max(body,-slot);
    let leg=length(vec3f(abs(q.x)-0.111,(q.y+0.161)*0.75,abs(q.z)-0.11))-0.052;
    let snout=length(vec3f(0.759*q.x,q.y+0.011,q.z-0.216))-0.064;
    let nostril=length(vec3f(abs(q.x)-0.031,(q.y+0.004)*0.67,q.z-0.274))-0.012;
    let eye=length(vec3f(abs(q.x)-0.093,q.y-0.045,q.z-0.192))-0.021;
    let e=fxRotate(0.36)*vec2f(abs(q.x)-0.112,q.y-0.142);
    let ear=max(length(vec2f(e.x,1.3*(q.z-0.081)))+0.61*e.y-0.048,-0.042-e.y)*0.72-0.009;
    let tail=max(length(vec2f(length(vec2f(q.x,q.y-0.054))-0.046,q.z+0.231))-0.012,min(-q.x,0.054-q.y));
    let stem=fxRod(q,vec3f(0.046,0.054,-0.231),vec3f(0.032,0.016,-0.197))-0.012;
    var hit=vec2f(min(min(back,leg),min(min(stem,tail),ear))*0.89,1);
    if snout<hit.x {hit=vec2f(snout,2);}
    if min(nostril,eye)<hit.x {hit=vec2f(min(nostril,eye),3);}
    let v=pay(p);
    let coin=max(length(v.xy)-0.062*minted,abs(v.z)-0.008*minted)-0.002*minted;
    if coin<hit.x && minted>0.001 && center.y>0.281 {hit=vec2f(coin,4);}
    return hit;
}

fn deposit(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.668+0.007);
    minted=smoothstep(0.003,0.129,phase);
    let drop=smoothstep(0.21,0.581,phase);
    let beat=max(0.0,phase-0.478);
    let pulse=sin(beat*28.0)*exp(-8.4*beat);
    squish=vec3f(1.0-0.092*pulse,1.0+0.17*pulse,1.0-0.092*pulse);
    settle=0.222/squish.y-0.222;
    tip=fxRotate(fxTau*smoothstep(0.02,0.384,phase));
    center=vec3f(0.0,0.537+0.081*sin(phase*7.0)-0.269*drop,-0.031);
    let glaze=vec3f(1.0,0.41,0.51);
    let cheek=vec3f(0.83,0.111,0.235);
    let ink=vec3f(0.14,0.026,0.096);
    let turn=fxRotate(0.53+0.26*sin(1.432*time));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(glaze,gold,0.67*abs(pulse))*0.29,0.341);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    if floorT>0 {
        let q=(o+d*floorT).xz;
        col*=0.18+0.82*smoothstep(0.096,0.253,length(q));
        col+=gold*fxGlow(length(q)-0.181-0.47*beat,0.004)*max(0.0,sin(6.0*beat))*exp(-6.0*beat);
    }
    let span=boxRange(o,d,vec3f(-0.24,0,-0.309),vec3f(0.24,0.706,0.327));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=depositSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*depositSurface(p+e.xyy).x+e.yyx*depositSurface(p+e.yyx).x+
                            e.yxy*depositSurface(p+e.yxy).x+e.xxx*depositSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=pigBody(p);
            if mat==1 || mat==2 {
                var tint=select(glaze,mix(glaze,cheek,0.55),mat==2);
                if q.y< -0.181 {tint=cheek;}
                if q.y>0.132 && abs(q.x)>0.076 && q.z>0.088 {
                    let e=fxRotate(0.36)*vec2f(abs(q.x)-0.112,q.y-0.142);
                    if abs(e.x)+0.64*e.y<0.037 {tint=cheek;}
                }
                let blush=length(vec3f(abs(q.x)-0.127,(q.y+0.006)*1.34,q.z-0.174));
                tint=mix(tint,cheek,0.72*exp(-773.0*blush*blush));
                col=tint*(0.61+light*0.35)+fxBrass(n,d,tint)*0.29+glaze*rim*0.19;
                if abs(q.x)>0.171 && abs(q.z)<0.097 {
                    let v=vec2f(q.z,q.y);
                    let cross=fxFold(fxRotate(0.314)*v,5.0);
                    let star=0.49*cross.x+abs(cross.y)-0.029;
                    let r=length(v);
                    col+=gold*(fxGlow(r-0.072,0.0024)+fxGlow(star,0.002))*0.64;
                    if star<0 {col=mix(col,gold,0.57);}
                }
                if q.y>0.1 && abs(q.x)<0.076 && abs(q.z+0.031)<0.015 {col=ink*0.34;}
            }
            if mat==3 {
                let gleam=pow(max(0.0,dot(n,normalize(vec3f(-0.33,0.67,0.64)))),22.0);
                col=ink*0.49+vec3f(gleam);
            }
            if mat==4 {
                let coin=pay(p);
                let q2=coin.xy;
                let diamond=abs(q2.x)*1.23+abs(q2.y)-0.038*minted;
                col+=gold*(0.18+fxGlow(length(q2)-0.052*minted,0.0018)*0.61);
                col*=1.0-0.63*fxGlow(diamond,0.002);
            }
            break;
        }
        depth+=hit.x*0.85;
    }
    if center.y>0.425 {col+=gold*fxStar(center-o,d,0.013)*minted*(1.0-drop);}
    for(var j=0;j<44;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,2.31));
        let age=clamp((phase-0.439-hash21(vec2f(k,3.9))*0.104)*2.26,0.0,1.0);
        let dir=fxPolar(k*2.399);
        let xz=dir*(0.031+0.031*hash21(vec2f(k,4.1))+0.292*age);
        let delta=vec3f(xz.x,0.394+age*(0.36+0.46*h-0.92*age),xz.y)-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.0021+0.0054*h)*sin(age*3.14159);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(deposit(ro,normalize(rd+footprint),time) + deposit(ro,normalize(rd-footprint),time));
}
