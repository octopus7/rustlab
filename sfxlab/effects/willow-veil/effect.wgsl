// Analytic finite cylinders shade the branches. The veil and each stem
// share the same local pivot, including during strong sideways gusts.
fn branchHit(ro:vec3f, rd:vec3f, a:vec3f, b:vec3f, w:f32, hue:vec3f) -> vec4f {
    let segment=fxTrail(ro,rd,a,b);
    if segment.x>w {return vec4f(0,0,0,6);}
    let norm=(b-a)/max(0.00001,length(b-a));
    let proj=dot(rd,norm);
    let t=segment.z-sqrt(max(0.0,w*w-segment.x*segment.x))/max(0.27,sqrt(max(0.0,1.0-proj*proj)));
    let p=ro+t*rd;
    let n=normalize(p-a-norm*clamp(dot(p-a,norm),0.0,length(b-a)));
    let light=0.47+0.51*max(0.0,dot(n,normalize(vec3f(-0.3,0.52,0.76))));
    let grain=0.35+0.88*fbm3(112.0*(p-norm*dot(p,norm)*0.72));
    let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.4);
    return vec4f(hue*light*grain+vec3f(0.27,0.76,0.63)*rim*0.51,t);
}

fn willow(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let haze=vec3f(0.063,0.28,0.24);
    let silver=vec3f(0.41,0.14,0.092);
    let blossom=vec3f(1.0,0.80,0.39);
    let gust=0.5+0.5*sin(1.53*t+0.96);
    var scene=vec4f(fxFloor(ro,rd,haze*0.46,0.387),5.0);
    let root=vec3f(-0.163,0.039,-0.048);
    let elbow=vec3f(-0.217,0.270,-0.022);
    let stem=vec3f(-0.113,0.455,-0.031);
    let top=vec3f(-0.066+0.022*gust,0.479,0);
    let collar=branchHit(ro,rd,root*vec3f(1,0.41,1),mix(root,elbow,0.36),0.060,silver);
    if collar.w<scene.w {scene=collar;}
    let lower=branchHit(ro,rd,root,elbow,0.042,silver);
    let mainStem=branchHit(ro,rd,elbow,stem,0.035,silver);
    let fork=branchHit(ro,rd,stem,top,0.033,silver);
    if lower.w<scene.w {scene=lower;}
    if mainStem.w<scene.w {scene=mainStem;}
    if fork.w<scene.w {scene=fork;}
    for(var i=0;i<7;i++){
        let f=f32(i);
        let dir=fxPolar(f*2.397);
        let end=root+vec3f(dir.x*0.171,-0.031,dir.y*0.179);
        let bend=mix(root,end,0.46)+vec3f(0.041*sin(f*2.63),-0.007,0.023*cos(f*2.63));
        let a=branchHit(ro,rd,root,bend,0.024,silver);
        let b=branchHit(ro,rd,bend,end,0.011,silver);
        if a.w<scene.w {scene=a;}
        if b.w<scene.w {scene=b;}
    }
    var shimmer=vec3f(0);
    for(var i=0;i<22;i++){
        let f=f32(i);
        let seed=hash21(vec2f(1.0,f));
        let radial=fxPolar(f*2.39);
        let u=radial.x*(0.196+0.11*seed);
        let v=radial.y*(0.170+0.16*seed);
        let high=top+vec3f(0.061+u*0.33,0.098+0.074*seed+0.02*cos(f*1.9),v*0.46);
        let tip=top+vec3f(0.113+u,0.027+0.107*seed+0.034*sin(f*2.1),v);
        let h=branchHit(ro,rd,top,high,0.010,silver);
        let j=branchHit(ro,rd,high,tip,0.004,silver);
        if h.w<scene.w {scene=h;}
        if j.w<scene.w {scene=j;}
        // Moss clusters follow the joints, with a rough skin and gold pollen.
        for(var l=0;l<3;l++){
            let point=mix(high,tip,f32(l)*0.45);
            let radius=0.042+0.025*hash21(vec2f(f,f32(l)));
            let local=ro-point;
            let entry=fxBall(local,rd,radius);
            if entry.x>=entry.y || entry.x>scene.w {continue;}
            let p=local+rd*entry.x;
            let moss=fbm3(p*95.0+point*51.0);
            let n=normalize(p);
            let edge=0.35+0.68*abs(dot(n,rd));
            if moss+edge<0.84 {continue;}
            let key=0.29+0.63*max(0.0,dot(n,normalize(vec3f(-0.4,0.73,0.41))));
            let rim=pow(max(0.0,1.0+dot(n,rd)),3.0);
            let tint=mix(vec3f(0.012,0.17,0.136),vec3f(0.24,0.71,0.45),moss);
            let lit=tint*(0.47+0.88*moss)*key+blossom*smoothstep(0.763,0.859,moss)+vec3f(0.1,0.36,0.16)*rim;
            scene=vec4f(lit,entry.x);
        }
        let distance=fxRay(tip-ro,rd);
        if distance>0.681 {continue;}
        var start=tip;
        let leafColor=mix(vec3f(0.031,0.42,0.23),vec3f(0.42,1.0,0.69),seed);
        for(var k=1;k<=12;k++){
            let age=f32(k)/12.0;
            let angle=5.4*age+2.73*f-t*3.31;
            let wave=0.058*age*sin(angle);
            let wind=age*age*(0.136*gust-0.068);
            let reach=0.15+0.376*seed;
            let end=tip+vec3f(wind+wave,-age*reach,0.037*cos(angle)*age);
            let leafTip=end+vec3f(0.029*sin(6.2*f+1.9*age),-0.041,0.024*cos(13.3*age+5.6*f));
            let leaf=fxTrail(ro,rd,end,leafTip);
            let stalk=fxTrail(ro,rd,start,end);
            start=end;
            if stalk.x>0.071 || stalk.z>scene.w+0.018 {continue;}
            let pulse=pow(0.5+0.5*cos(8.8*age+1.63*f-3.78*t),5.0);
            let width=0.0078*sin(leaf.y*3.14);
            if leaf.x<width && leaf.z<scene.w {
                scene=vec4f(leafColor*(0.57+0.54*pulse)+vec3f(0.11,0.23,0.02)*leaf.y,leaf.z);
            }
            if stalk.x<0.00182 && stalk.z<scene.w {scene=vec4f(silver*0.67,stalk.z);}
            shimmer+=leafColor*fxGlow(stalk.x,0.00196)*(0.13+0.51*pulse);
        }
        if dot(start-ro,rd)<scene.w+0.03 {
            shimmer+=blossom*fxStar(start-ro,rd,0.0024)*0.62;
        }
    }
    for(var j=0;j<41;j++){
        let k=f32(j);
        let age=fract(t*0.33+k*0.61803);
        let turn=fxPolar(k*2.4+age*1.53)*(0.18+0.151*hash21(vec2f(k,9.1)));
        let dust=vec3f(turn.x,0.09+0.61*age,turn.y)-ro;
        if dot(dust,rd)<scene.w {shimmer+=blossom*fxStar(dust,rd,0.00247)*sin(3.14159*age);}
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0);
    if plane>0.0 && plane<scene.w {
        let point=(ro+rd*plane).xz;
        let offset=point-root.xz;
        let reach=length(offset);
        let soil=mix(vec3f(0.026,0.104,0.07),vec3f(0.16,0.29,0.12),fbm3(vec3f(point*34.0,0.0)));
        scene=vec4f(mix(scene.xyz,soil,1.0-smoothstep(0.13,0.24,reach)),scene.w);
        let wave=0.18+0.11*fract(t*0.39);
        shimmer+=haze*fxGlow(reach-wave,0.002)*sin(3.14*fract(t*0.39));
    }
    let spirit=vec3f(0.075+0.093*cos(t*1.36),0.184+0.047*sin(t*2.74),0.047+0.14*sin(t*1.36))-ro;
    let orb=fxRay(spirit,rd);
    let glow=fxGlow(orb,0.017)+0.28*fxGlow(orb,0.067)+0.51*fxStar(spirit,rd,0.014);
    let soul=blossom*glow*smoothstep(-0.16,0.026,scene.w-dot(spirit,rd));
    return scene.xyz+shimmer+soul;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let delta=(dpdx(rd)-dpdy(rd))*0.26;
    return (willow(ro,normalize(rd+delta),time)+willow(ro,normalize(rd-delta),time))*0.5;
}
