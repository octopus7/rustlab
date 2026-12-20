// A bouncing core resets only at ground contact. Lagged particles continue
// their own trajectories while the next cycle begins.
fn arcHeight(a: f32) -> f32 {
    return 0.149+1.48*a*(1.0-a);
}

fn plate(p: vec3f) -> vec2f {
    let cell=floor(p);
    let q=fract(p);
    var first=7.0;
    var second=7.0;
    var heat=0.0;
    for(var z=-1;z<=1;z++){
        for(var y=-1;y<=1;y++){
            for(var x=-1;x<=1;x++){
                let shift=vec3f(f32(x),f32(y),f32(z));
                let v=cell+shift;
                let jitter=vec3f(hash21(v.xy+17.0*v.z),hash21(v.yz+13.0*v.x),hash21(v.zx+11.0*v.y));
                let delta=q-shift-0.16-0.68*jitter;
                let d=dot(delta,delta);
                if d<first {
                    second=first;
                    first=d;
                    heat=jitter.y;
                } else {second=min(second,d);}
            }
        }
    }
    return vec2f(sqrt(second)-sqrt(first),heat);
}

fn moltenRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=fract(time*0.71);
    let h=arcHeight(phase);
    let center=vec3f(-0.029*sin(fxTau*phase),h,0.036*sin(2.0*fxTau*phase));
    let sky=studio(rd);
    var col=sky;
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let orange=vec3f(1.0,0.184,0.016);
    let honey=vec3f(1.0,0.76,0.19);
    let bounce=exp(-phase*6.1);
    var limit=select(8.0,ground,ground>0.0);
    if ground>0.0 {
        let q=(ro+rd*ground).xz;
        let r=length(q);
        if r<0.58 {
            let angle=atan2(q.y,q.x);
            let grain=fbm3(vec3f(q*26.0,1.83));
            let path=abs(sin(angle*7.0+grain*3.0+sin(19.0*r)));
            let arc=0.37*(1.0-exp(-phase*6.2));
            let scar=fxGlow(r-arc+0.017*(grain-0.5),0.006);
            let crack=(1.0-smoothstep(0.039,0.316,path))*(1.0-smoothstep(0.18,0.43,r));
            let flash=0.39+1.39*bounce;
            col+=orange*flash*crack*(0.76+0.35*grain);
            col+=mix(orange,honey,bounce)*scar*(1.0-phase)*(0.47+0.87*grain);
            col+=orange*exp(-r*r*18.0)*(0.16+0.55*bounce+0.23*grain);
        }
    }
    let ball=fxBall(ro-center,rd,0.146);
    if ball.x<ball.y && ball.x<limit {
        limit=ball.x;
        let n=normalize(ro+rd*limit-center);
        let v=fxRotate(time*1.72)*n.xy;
        let w=fxRotate(-time*2.25)*vec2f(v.y,n.z);
        let p=vec3f(v.x,w);
        let curl=vec3f(noise3(p*4.0),noise3(p*4.0+vec3f(7.0)),noise3(p*4.0+vec3f(13.0)));
        let stone=plate(p*2.14+0.58*curl);
        let seam=stone.x-0.049-0.031*bounce;
        let fleck=fbm3(p*16.0);
        let heat=clamp((0.88-stone.y*0.62+0.13*sin(5.0*time+p.y*5.0))*fleck*1.79,0.0,1.0);
        let light=max(dot(n,normalize(vec3f(0.4,0.7,0.3))),0.0);
        let ash=vec3f(0.19,0.16,0.184)*fleck*(0.57+0.67*light+0.35*stone.y);
        let edge=1.0-clamp(-dot(n,rd),0.0,1.0);
        col=ash+orange*(0.85*exp(-abs(seam)*12.0)+0.60*edge*edge);
        let flow=mix(orange*1.5,honey*1.30,heat);
        col=mix(flow,col,smoothstep(-0.023,0.013,seam));
        col+=orange*0.14*pow(1.0-fleck,3.0)*bounce;
    }
    // Density is advected away from the moving sphere, with a longer plume
    // in the direction opposite to its current velocity.
    let domain=fxBall(ro-center,rd,0.395);
    var trans=1.0;
    var emission=vec3f(0);
    if domain.x<domain.y && domain.x<limit {
        let ds=(min(domain.y,limit)-domain.x)/66.0;
        for(var i=0;i<66;i++){
            let u=domain.x+(f32(i)+0.5)*ds;
            let p=ro+u*rd-center;
            let v=vec3f(0.018*sin(p.y*19.0+time*8.0),p.y*0.34,0.017*cos(p.y*25.0-time*7.0));
            let flow=p-v+vec3f(0,1.41*time,0);
            let plume=fbm3(flow*16.0)-0.5;
            let stretch=p.y*(2.0*phase-1.0);
            let dist=length(p+vec3f(v.x,-stretch*(2.0*phase-1.0)*0.48,v.z));
            let band=0.158+plume*0.118+0.05*stretch-dist;
            let heat=smoothstep(-0.012,0.04,band)*(1.0-smoothstep(0.28,0.39,length(p)));
            let alpha=1.0-exp(-heat*24.0*ds);
            emission+=trans*alpha*mix(orange*1.4,honey*1.6,heat);
            trans*=1.0-alpha;
        }
    }
    col=trans*col+emission;
    let halo=fxRay(center-ro,rd);
    col+=orange*0.21*exp(-halo*halo*14.0);
    for(var k=0;k<88;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,17.0));
        let age=fract(phase+0.91+0.09*seed);
        let dir=fxPolar(f*2.397);
        let path=dir*(0.042+0.108*seed+age*(0.21+seed*0.19));
        let height=(0.40+1.57*hash21(vec2f(f,1.86)))*age*(1.0-age);
        let point=vec3f(path.x,height,path.y);
        let velocity=vec3f(dir.x*0.32,(1.0-2.0*age)*(0.40+1.57*hash21(vec2f(f,1.86))),dir.y*0.32);
        let trail=fxTrail(ro,rd,point,point-velocity*0.022);
        if trail.z<limit && trail.x<0.09 {
            let w=0.0018+0.0027*seed;
            let flare=fxGlow(trail.x,w)*(1.0-trail.y*0.8)*smoothstep(0.0,0.04,height);
            col+=mix(orange,honey,seed)*flare*(1.0-age)*(1.0-smoothstep(0.025,0.058,trail.x));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (moltenRay(ro, normalize(rd + offset), time)
                + moltenRay(ro, normalize(rd - offset), time));
}
