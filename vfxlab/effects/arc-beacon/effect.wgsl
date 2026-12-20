// The narrow lantern at the centre illuminates both a participating
// medium and a ring of rotating signal crystals in the same coordinates.
fn lantern(p:vec3f,t:f32)->vec2f {
    let y=p.y;
    let r=length(p.xz);
    let oct=fxFold(p.xz,8.0);
    let tower=max(oct.x+0.112*y-0.106,abs(y-0.246)-0.172);
    let stair=max(oct.x-0.154,abs(y-0.045)-0.036);
    let skirt=max(oct.x-0.171,abs(y-0.020)-0.012);
    let girdle=length(vec2f(oct.x-0.104,abs(y-0.109)-0.028))-0.008;
    let balcony=max(r-0.122,abs(y-0.419)-0.011);
    let top=max(r-0.109,abs(y-0.554)-0.008);
    let roof=max(abs(y-0.602)-0.044,r+1.257*y-0.805);
    let vane=length(vec2f(r,y-0.653))-0.023;
    let frame=max(length(oct.xy-vec2f(0.079,0))-0.005,abs(y-0.489)-0.066);
    let rails=min(max(length(oct.xy-vec2f(0.118,0))-0.004,abs(y-0.444)-0.029),
                  length(vec2f(r-0.119,y-0.468))-0.004);
    let optical=max(r-0.046,abs(y-0.49)-0.057);
    let stone=min(tower,stair);
    let trim=min(min(skirt,girdle),min(min(balcony,top),min(vane,min(frame,rails))));
    var hit=select(vec2f(stone,1),vec2f(trim,2),trim<stone);
    if roof*0.59<hit.x {hit=vec2f(roof*0.59,3);}
    if optical<hit.x {hit=vec2f(optical,4);}
    let orbit=fxFold(fxRotate(0.19*t)*p.xz,6.0);
    let prism=abs(orbit.x-0.327)+abs(orbit.y)+0.43*abs(y-0.35-0.037*sin(2.1*t+orbit.z*fxTau/6.0));
    let shard=(prism-0.047)*0.66;
    if shard<hit.x {hit=vec2f(shard,5);}
    return hit;
}

fn beam(q:vec3f,a:f32)->f32 {
    let pos=fxRotate(-a)*q.xz;
    let cone=0.036+0.32*abs(pos.x);
    let beamRay=length(vec2f(pos.y*0.62,q.y));
    return (1.0-smoothstep(0.21,1.0,beamRay/cone))*(1.0-smoothstep(0.24,0.495,abs(pos.x)));
}

fn shade(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=time*1.36-2.86;
    let flame=vec3f(1.0,0.73,0.31);
    let mint=vec3f(0.18,0.77,0.92);
    let center=vec3f(0,0.488,0);
    let range=boxRange(ro,rd,vec3f(-0.405,0,-0.405),vec3f(0.405,0.69,0.405));
    var t=range.x;
    var limit=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var col=studio(rd);
    if limit>0 {
        let p=ro+rd*limit;
        let r=length(p.xz);
        let n=fbm3(p*18.0+vec3f(0,0,time));
        let ripple=pow(0.5+0.5*sin(207*r+7.0*n-time*7.0),7.0);
        let mirror=exp(-325*pow(abs(dot(p.xz,vec2f(rd.z,-rd.x))),2.0));
        col+=(mint*(0.068+0.31*ripple)+flame*(0.21+0.86*ripple)*mirror)*(1.0-smoothstep(0.20,0.48,r));
    } else {limit=8.0;}
    for(var i=0;i<108 && t<min(range.y,limit);i++) {
        let p=ro+rd*t;
        let hit=lantern(p,time);
        if hit.x<0.00046 {
            let e=vec2f(0.00078,-0.00078);
            let n=normalize(e.xyy*lantern(p+e.xyy,time).x+e.yxy*lantern(p+e.yxy,time).x
                +e.yyx*lantern(p+e.yyx,time).x+e.xxx*lantern(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.8,0.89,0.31))));
            let ao=0.36+0.6*key;
            let trim=vec3f(1,0.63,0.21);
            col=fxBrass(n,rd,trim)*(0.75+key*0.47);
            if hit.y==1 {
                let stripe=cos(41.0*p.y+2.0*atan2(p.z,p.x));
                col=mix(vec3f(0.10,0.29,0.36),vec3f(0.81,0.77,0.58),smoothstep(-0.05,0.05,stripe))*ao;
                let q=fxFold(p.xz,8.0);
                let y=abs(fract((p.y+0.027)*9)-0.5)/9.0;
                let window=abs(q.y)+max(0.0,y-0.011);
                if p.y>0.138 && p.y<0.39 {col+=flame*fxGlow(window,0.007)*0.95;}
            }
            if hit.y==3 {col=fxBrass(n,rd,vec3f(0.043,0.43,0.39));}
            if hit.y==4 {col=flame*1.66;}
            if hit.y==5 {
                col=fxBrass(n,rd,mint)*(0.77+0.22*key);
                let shard=fxFold(fxRotate(0.19*time)*p.xz,6.0);
                let seam=min(abs(shard.y),abs(abs(shard.x-0.327)));
                let equator=abs(p.y-0.35-0.037*sin(2.1*time+shard.z*fxTau/6.0));
                let cut=min(seam,equator);
                let gleam=0.61+0.19*sin(6*time+shard.z);
                col+=mint*(0.111+gleam*fxGlow(cut,0.0015));
                col+=flame*beam(p-center,a)*1.34;
            }
            limit=t;
            break;
        }
        t+=hit.x*0.73;
    }
    let start=boxRange(ro,rd,vec3f(-0.55,0.25,-0.55),vec3f(0.55,0.73,0.55));
    let span=min(start.y,limit)-start.x;
    if span>0{
        let step=span/36.0;
        var light=0.0;
        for(var i=0;i<36;i++){
            let q=ro+rd*(start.x+step*(f32(i)+0.5))-center;
            let fog=0.65+0.5*noise3(q*23.0+vec3f(0.37*time,-0.73*time,0));
            light+=step*beam(q,a)*fog;
        }
        col+=flame*light*3.71;
    }
    if dot(center-ro,rd)<limit+0.144 {col+=flame*fxStar(center-ro,rd,0.022)*0.74;}
    for(var j=0;j<6;j++){
        let k=f32(j);
        let polar=fxPolar(k*fxTau/6.0-0.19*time);
        let base=vec3f(0.327*polar.x,0.007,0.327*polar.y);
        let y=0.35+0.037*sin(2.1*time+k*fxTau/6.0);
        let tip=vec3f(base.x,y-0.109,base.z);
        let crystal=vec3f(base.x,y+0.06,base.z)-center;
        let charged=beam(crystal,a);
        let wire=fxTrail(ro,rd,base,tip);
        if wire.z<limit+0.022 {
            let gate=0.29+0.23*sin(wire.y*12.0+time*8.5);
            col+=mix(mint,flame,charged)*fxGlow(wire.x,0.0022)*(gate+charged);
            col+=mix(mint,flame,charged)*fxStar(base-ro,rd,0.006)*(0.48+charged);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
