fn converge(s: f32, side: f32, lane: f32, t: f32) -> vec3f {
    let angle=side*(s*7.7+t*3.67)+lane*fxTau/3.0;
    let curl=fxPolar(angle)*s*(0.133+0.043*sin(6.1*s));
    return vec3f(side*(0.024+0.36*s),curl.x+side*0.109*s,curl.y+0.072*side*s);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let phase=fract(time/3.42);
    let travel=smoothstep(0.025,0.553,phase);
    let impact=max(0.0,(phase-0.491)*2.04);
    let decay=smoothstep(0.0,0.21,impact)*(1.0-smoothstep(0.33,1.0,impact));
    let rebound=0.31*(1.0-exp(-9.0*impact));
    let fade=1.0-smoothstep(0.13,0.70,impact);
    let cyan=vec3f(0.025,0.72,1.0);
    let fire=vec3f(1.0,0.23,0.028);
    let violet=vec3f(0.85,0.43,0.99);
    let pivot=fxRotate(-0.23+0.36*cos(time*1.7));
    let q=pivot*ro.xz;
    let v=pivot*rd.xz;
    let o=vec3f(q.x,ro.y-0.332,q.y);
    let d=vec3f(v.x,rd.y,v.y);
    var col=fxFloor(ro,rd,violet*decay*0.16+vec3f(0.049,0.043,0.081),0.33);
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==1);
        let tint=select(cyan,fire,j==1);
        let age=phase-select(0.0,0.029,j==1);
        let progress=1.0-travel+rebound;
        for(var lane=0;lane<3;lane++) {
            let offset=f32(lane);
            let a=converge(progress,side,offset,time);
            let ray=fxRay(a-o,d);
            let light=smoothstep(0.0,0.14,age)*fade;
            col+=tint*fxGlow(ray,0.019)*light*0.62;
            col+=vec3f(0.63,0.72,0.74)*fxStar(a-o,d,0.0064)*light;
            var h=a;
            var strand=0.0;
            var haze=0.0;
            for (var i=1;i<=19;i++) {
                let u=f32(i)/19.0;
                let b=converge(progress+0.72*u,side,offset,time-0.45*u);
                let near=fxTrail(o,d,h,b);
                h=b;
                if near.x<0.096 {
                    let width=max(0.0035,0.013*(1.0-u));
                    let strength=(1.0-u)*(1.0-smoothstep(0.85,1.05,progress+u*0.72));
                    strand=max(strand,fxGlow(near.x,width)*strength*(1.0-smoothstep(0.043,0.096,near.x)));
                    haze+=exp(-94.0*near.x)*strength*0.11;
                }
            }
            col+=tint*light*(strand+haze);
        }
        // Two slowly rotating casting circles stay visible between impacts.
        let axis=normalize(vec3f(1.0,-0.14,0.23*side));
        let center=vec3f(0.337,0.096,0.062)*side;
        let disk=fxPlane(o,d,axis,dot(axis,center));
        let lateral=normalize(cross(axis,vec3f(0,1,0)));
        let arcNormal=cross(lateral,axis);
        let visible=smoothstep(0.015,0.32,abs(dot(d,axis)));
        if visible<1.0 {
            var edge=1.0;
            var entry=center+arcNormal*0.173;
            for(var i=1;i<=44;i++){
                let pos=fxPolar(fxTau*f32(i)/44.0);
                let next=center+0.173*(arcNormal*pos.x+lateral*pos.y);
                edge=min(edge,fxTrail(o,d,entry,next).x);
                entry=next;
            }
            col+=tint*fxGlow(edge,0.0026)*(1.0-visible)*0.61;
        }
        if disk>0.0 {
            let local=o+d*disk-center;
            let p=vec2f(dot(local,cross(lateral,axis)),dot(local,lateral));
            let radius=length(p);
            let s=fxFold(fxRotate(side*time*0.77)*p,15.0);
            let motif=abs(abs(s.x-0.147)+0.74*abs(s.y)-0.015);
            let line=min(motif,min(abs(radius-0.118),abs(radius-0.173)));
            let bright=0.62+0.32*cos(phase*fxTau);
            col+=tint*fxGlow(line,0.0025)*bright*visible;
        }
    }
    let blast=exp(-14.0*impact)*smoothstep(0.38,0.497,phase);
    let r=fxRay(-o,d);
    col+=violet*fxGlow(r,0.096)*blast*1.1;
    col+=vec3f(1.0,0.91,0.76)*blast*fxStar(-o,d,0.034);
    if impact>0.0 {
        let shock=fxPlane(o,d,vec3f(1.0,0.067,0.11),0.0);
        if shock>0.0 {
            let pos=o+shock*d;
            let distance=length(pos);
            let radius=0.38*sqrt(impact);
            col+=violet*fxGlow(distance-radius,0.004)*smoothstep(0.0,0.056,impact)*(1.0-smoothstep(0.17,0.94,impact));
        }
        for(var j=0;j<137;j++){
            let k=f32(j);
            let a=fxPolar(k*2.39996);
            let seed=hash21(vec2f(k,8.3));
            let dir=normalize(vec3f((seed-0.5)*1.3,a));
            let speed=0.24+0.21*hash21(vec2f(k,6.1));
            let flight=dir*speed;
            let head=flight*sqrt(impact)-vec3f(0.0,0.176*impact*impact,0.0);
            if head.y< -0.329 {continue;}
            let s=fxTrail(o,d,head,head-0.124*(flight-vec3f(0,0.36*impact,0)));
            if s.x<0.027 {
                let light=mix(cyan,fire,seed);
                let energy=(1.0-s.y)*exp(-2.0*impact)*smoothstep(0.0,0.048,impact)*(1.0-smoothstep(0.67,1.0,impact));
                col+=(light*0.77+0.41)*fxGlow(s.x,0.0024)*energy;
            }
        }
    }
    return col;
}
