// Refract through the near glass surface. Inside, integrate the liquid on
// the bent chord until it exits the back of the sphere. A travelling water
// wave changes which part of that chord contains mana at each frame.
fn meniscus(p: vec3f,time: f32) -> f32 {
    let age=fract(time/4.86);
    let fill=0.079-0.165*smoothstep(0.0,0.84,age)+0.165*smoothstep(0.84,1.0,age);
    return p.y-fill+0.008*sin(28.0*p.x+time*3.97)*cos(17.0*p.z-time*1.73)
            +0.007*sin(19.0*p.z+time*2.41)-0.016*smoothstep(0.162,0.181,length(p));
}

fn crack(normal: vec3f, time: f32) -> vec3f {
    let a=atan2(normal.z,normal.x);
    let y=normal.y;
    let branch=abs(sin(2.0*a+0.39+0.24*sin(18.0*y)+0.11*cos(y*51.0)));
    let vein=abs(sin(6.0*a-0.38+0.73*sin(y*16.0)));
    let forks=fxGlow(branch,0.051)*smoothstep(0.03,0.72,-y)+fxGlow(vein,0.067)*0.62*smoothstep(0.42,0.96,-y);
    let pulse=0.38+0.62*pow(0.5+0.5*cos(23.0*y+7.76*time),4.0);
    return vec3f(1.0,0.61,0.27)*forks*(0.66+0.51*pulse);
}

fn pool(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let cyan=vec3f(0.083,0.67,1.0);
    var col=fxFloor(ro,rd,cyan*0.129,0.344);
    let t=fxPlane(ro,rd,vec3f(0,1,0),0);
    if t>0.0 {
        let p=(ro+t*rd).xz;
        let r=length(p);
        let rough=0.029*fbm3(vec3f(p*19.0,time*0.41));
        let poolEdge=r+rough-0.291;
        let floorlight=vec3f(0.023,0.11,0.39);
        col+=floorlight*(1.0-smoothstep(-0.029,0.058,poolEdge));
        col+=cyan*fxGlow(poolEdge,0.0031)*0.65;
        for (var i=0;i<3;i++) {
            let u=fract((time*1.83+f32(i))/3.0);
            let wave=r-0.36*sqrt(u);
            col+=cyan*fxGlow(wave,0.0034)*pow(1.0-u,2.0);
        }
    }
    return col;
}

fn reservoir(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let center=vec3f(0,0.424+0.015*sin(time*2.31),0);
    let o=ro-center;
    let sea=vec3f(0.033,0.33,0.94);
    let cyan=vec3f(0.19,0.96,1.0);
    let radius=0.187;
    let hit=fxBall(o,rd,radius);
    var color=pool(ro,rd,time);
    var limit=9.0;
    if hit.y>hit.x {
        limit=hit.x;
        let p=o+rd*hit.x;
        let n=normalize(p);
        let glass=refract(rd,n,0.78);
        let lengthInside=-2.0*dot(p,glass);
        let q=p+glass*lengthInside;
        let n2=normalize(q);
        let outgoing=refract(glass,-n2,1.0/0.78);
        let reflection=reflect(rd,n);
        let fresnel=pow(clamp(dot(rd,n)+1.0,0.0,1.0),2.6);
        color=pool(q+center,outgoing,time)*0.72+vec3f(0.028,0.056,0.128);
        color+=crack(n2,time)*0.36;
        let ds=lengthInside/52.0;
        var transmission=1.0;
        var tint=vec3f(0);
        for (var i=0;i<52;i++){
            let s=p+glass*ds*(f32(i)+0.5);
            let h=meniscus(s,time);
            let density=1.0-smoothstep(-0.006,0.004,h);
            let twirl=noise3(s*31.0-vec3f(0.0,time*1.7,0.0));
            let energy=mix(sea,cyan,0.36*twirl+0.5*smoothstep(0.10,0.19,-s.y));
            let alpha=1.0-exp(-density*8.0*ds);
            tint+=transmission*(energy*alpha+cyan*fxGlow(h,0.003)*ds*4.7);
            transmission*=1.0-alpha;
        }
        color=color*transmission+tint;
        for(var j=0;j<31;j++){
            let f=f32(j);
            let uv=fxPolar(f*2.4)*0.118*hash21(vec2f(f,2.9));
            let v=fract(f*0.618+time*0.41);
            let c=vec3f(uv.x,v*0.218-0.139,uv.y);
            let h=meniscus(c,time);
            if h<0.0 {
                let r=0.0015+0.0053*hash21(vec2f(f,12));
                let dist=fxRay(c-p,glass);
                let highlight=fxRay(c-p+vec3f(-0.43,0.58,0.24)*r,glass);
                let bubble=cyan*fxGlow(dist-r,0.0011)*0.41+vec3f(0.59)*fxGlow(highlight,r*0.47);
                color+=bubble*sin(3.14159*v)*smoothstep(0.0,0.028,-h);
            }
        }
        let spec=pow(max(0.0,dot(reflection,normalize(vec3f(-0.53,0.64,0.49)))),28.0);
        let window=exp(-410.0*(reflection.x-0.86)*(reflection.x-0.86))*max(0.0,reflection.z);
        color+=crack(n,time)+cyan*fresnel+vec3f(0.89,0.96,1.0)*(spec+0.73*window);
    }
    color+=sea*fxGlow(fxRay(-o,rd)-radius,0.009)*0.30;
    // Drops accelerate between the crack and the pool. Keep the surface
    // ripples phase-locked to the instant when the drop touches the ground.
    for(var j=0;j<4;j++){
        let f=f32(j);
        let u=fract(time*1.83-0.064*f);
        let size=0.020*exp(-0.63*f);
        let y=(center.y-radius)*(1.0-u*u);
        let offset=vec3f(0,y,0)-ro;
        let d=fxRay(offset,rd);
        let shine=fxRay(offset+vec3f(-0.33,0.48,0)*size,rd);
        if dot(offset,rd)<limit+0.09 {
            color+=cyan*fxGlow(d,size)*0.76+vec3f(0.90)*fxGlow(shine,size*0.25);
        }
    }
    for(var j=0;j<21;j++){
        let f=f32(j);
        let u=fract(time*1.83);
        let v=hash21(vec2f(f,33));
        let p=fxPolar(2.399*f)*u*(0.15+0.17*v);
        let y=u*(0.30+0.18*v-0.73*u);
        if y>0{
            color+=cyan*fxGlow(fxRay(vec3f(p.x,y,p.y)-ro,rd),0.004)*smoothstep(0.0,0.035,y);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (reservoir(ro, normalize(rd + diagonal), time)
                + reservoir(ro, normalize(rd - diagonal), time));
}
