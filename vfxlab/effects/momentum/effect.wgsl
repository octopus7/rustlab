// Each dart travels up a helix. Compute its local frame once per pixel,
// then intersect the two folded facets analytically instead of raymarching.
fn buildSpeed(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let mint=vec3f(0.15,1.0,0.73);
    let sea=vec3f(0.02,0.32,0.89);
    let amber=vec3f(1,0.68,0.155);
    let speed=time*0.71-0.19*sin(time*2.1);
    let charge=0.5-0.5*cos(time*2.1);
    var col=fxFloor(ro,rd,sea*0.13+mint*charge*0.11,0.33);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if ground>0.0 {
        let p=(ro+rd*ground).xz;
        let r=length(p);
        let sector=fxFold(p,36.0);
        let ring=min(abs(r-0.236),abs(r-0.331));
        let panel=max(abs(sector.x-0.284)-0.031,abs(sector.y)-0.017);
        let arc=cos(sector.z*fxTau/36.0-time*2.1);
        let glow=0.053+0.78*smoothstep(-0.05,0.2,arc+charge-0.7);
        col+=sea*fxGlow(ring,0.0025)+mint*(1.0-smoothstep(0.0,0.006,panel))*glow;
    }
    var closest=20.0;
    var facing=vec3f(0);
    var opacity=0.0;
    var light=vec3f(0);
    for(var i=0;i<12;i++){
        let j=f32(i);
        let branch=j-floor(j/3.0)*3.0;
        let u=fract(j/12.0+speed*0.61);
        let angle=fxTau*(branch/3.0+u*0.164)+speed-0.57;
        let polar=fxPolar(angle);
        let radial=vec3f(polar.x,0,polar.y);
        let horizontal=vec3f(-polar.y,0,polar.x);
        let center=radial*(0.137+0.093*u+0.034*charge)+vec3f(0,0.029+0.627*u,0);
        let fade=smoothstep(0.0,0.13,u)*(1.0-smoothstep(0.73,1.0,u));
        let tint=mix(sea,mint,smoothstep(0.04,0.81,u));
        for(var k=0;k<2;k++){
            let side=select(-1.0,1.0,k==0);
            let normal=radial+side*horizontal*0.36;
            let t=fxPlane(ro,rd,normal,dot(normal,center));
            if t<=0.0 {continue;}
            let offset=ro+rd*t-center;
            let x=dot(offset,horizontal)*side;
            let y=offset.y;
            if x<0.0 || x>0.155 || abs(y)>0.086 {continue;}
            let v=y+0.529*x-0.038;
            let edge=max(abs(v)-0.026,x-0.112);
            let inner=abs(v+0.002);
            let amount=1.0-smoothstep(-0.0011,0.0012,edge);
            let brilliance=(0.62+0.42*side+0.23*charge)*fade;
            let stripe=fxGlow(edge,0.0018);
            let hue=mix(tint,amber,step(1.99,branch)*0.78);
            let body=hue*mix(0.14,0.87,brilliance)+mint*fxGlow(inner,0.004)*0.22;
            let nearest=clamp(abs(dot(rd,normal))*4.0,0.0,1.0);
            if t<closest && amount>0.0 {
                opacity=amount*fade*nearest;
                facing=body+stripe*0.42;
                closest=t;
            }
            light+=hue*(0.30*stripe+0.19*fxGlow(edge,0.012)+amount*0.26)*fade*nearest;
        }
    }
    col=mix(col+light*0.69,facing+light*0.36,opacity);
    for(var j=0;j<118;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,57.0));
        let phase=fract(k*0.618+speed*(0.71+0.49*seed));
        let pair=fxPolar(k*2.399+speed*0.37)*(0.04+0.238*seed);
        let head=vec3f(pair.x,0.04+phase*0.664,pair.y);
        let span=vec3f(0,0.065+0.11*charge,0);
        let trail=fxTrail(ro,rd,head,head-span*smoothstep(0.0,0.28,phase));
        if trail.x<0.034 {
            let fade=sin(3.14159*phase)*(1.0-trail.y)*(1.0-select(0.0,opacity*0.91,trail.z>closest));
            let rgb=select(mint,amber,seed<0.21);
            col+=rgb*fxGlow(trail.x,0.0017)*fade*0.71;
        }
    }
    let core=fxTrail(ro,rd,vec3f(0,0.09,0),vec3f(0,0.62,0));
    col+=sea*fxGlow(core.x,0.065)*sin(core.y*3.14159)*(0.26+charge*0.32);
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (buildSpeed(ro, normalize(rd + diagonal), time)
                + buildSpeed(ro, normalize(rd - diagonal), time));
}
