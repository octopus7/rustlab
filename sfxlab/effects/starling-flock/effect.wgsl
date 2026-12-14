// Per-bird local ray / triangle tests keep the folded wings sharp at
// grazing views. Nearest depth and shading remain independent of draw order.
fn facet(ro:vec3f,rd:vec3f,a:vec3f,b:vec3f,c:vec3f,ink:vec3f) -> vec4f {
    let x=b-a;
    let y=c-a;
    let v=cross(rd,y);
    let det=dot(v,x);
    if abs(det)<0.000001 {return vec4f(0,0,0,10);}
    let q=ro-a;
    let u=dot(q,v)/det;
    let w=dot(rd,cross(q,x))/det;
    if min(u,w)<0.0 || u+w>1.0 {return vec4f(0,0,0,10);}
    let depth=dot(y,cross(q,x))/det;
    let n=normalize(cross(x,y));
    let light=abs(dot(n,normalize(vec3f(0.15,0.61,0.88))));
    let line=1.0-smoothstep(0.016,0.092,min(min(u,w),1.0-u-w));
    return vec4f(ink*(0.55+0.79*light)+vec3f(1.0,0.63,0.23)*line*0.68,depth);
}

fn first(a:vec4f,b:vec4f) -> vec4f {
    return select(a,b,b.w<a.w);
}

fn flock(phase:f32,k:f32,t:f32) -> vec3f {
    let lane=select(-1.0,1.0,k>=12.0);
    let a=phase+0.071*sin(1.4*t+2.98*k);
    let twist=2.0*a+0.65*t;
    let r=0.271+lane*0.068*cos(twist)+0.012*sin(3.24*k);
    let u=fxPolar(a)*r;
    let v=fxRotate(0.23+0.39*sin(t*0.75))*vec2f(u.y,0.114*lane*sin(twist)+0.031*cos(5.31*k));
    return vec3f(u.x,v);
}

fn bird(o:vec3f,d:vec3f,k:f32,t:f32,scale:f32) -> vec4f {
    let tip=vec3f(0,0.08,0.86)*scale;
    let tail=vec3f(0,0,-0.57)*scale;
    let ridge=vec3f(0,0.17,0.31)*scale;
    let fold=0.88*sin(13.7*t+2.5*k);
    let color=mix(select(vec3f(0.41,0.022,0.23),vec3f(0.99,0.39,0.045),k>=12.0),vec3f(1.0,0.64,0.16),0.52*hash21(vec2f(k,9.8)));
    var hit=vec4f(0,0,0,10);
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let shoulder=vec3f(0.14*side,-0.042,0.01)*scale;
        let wrist=vec3f(0.62*side*cos(fold),0.62*sin(fold),0.32)*scale;
        let outer=wrist+vec3f(0.51*side*cos(fold-0.41),0.51*sin(fold-0.41),-0.68)*scale;
        let rear=vec3f(0.39*side,-0.024,-1.05)*scale;
        hit=first(hit,facet(o,d,tip,shoulder,ridge,color));
        hit=first(hit,facet(o,d,shoulder,ridge,tail,color));
        hit=first(hit,facet(o,d,tail,ridge,wrist,color));
        hit=first(hit,facet(o,d,wrist,outer,tail,color*0.66));
        hit=first(hit,facet(o,d,tail,rear,shoulder,color*0.77));
    }
    return hit;
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let o=ro-fxCenter-vec3f(0,0.036,0);
    let d=rd;
    let r=fxRay(o,d);
    let color=vec3f(1.0,0.128,0.074);
    let pulse=0.5+0.5*sin(time*4.0);
    var col=fxFloor(ro,rd,vec3f(0.25,0.053,0.024),0.37);
    col+=color*fxGlow(r,0.042+0.017*pulse);
    col+=vec3f(1,0.81,0.33)*fxStar(-o,d,0.018+0.005*pulse);
    var result=vec4f(col,9.0);
    var haze=vec3f(0);
    for(var i=0;i<24;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,4.1));
        let scale=0.031+0.035*seed;
        let phase=1.37*time+k*fxTau/12.0+select(0.0,0.27,k>=12.0);
        let p=flock(phase,k,time);
        let offset=o-p;
        let delta=fxRay(offset,d);
        if delta>2.11*scale {continue;}
        let velocity=flock(phase+0.017,k,time+0.011)-p;
        let z=normalize(velocity);
        let x=normalize(cross(vec3f(0,1,0),z));
        let y=cross(z,x);
        let orient=transpose(mat3x3f(x,y,z));
        let hit=bird(orient*offset,orient*d,k,time,scale);
        if r>0.039 || hit.w<dot(-o,d) {result=first(result,hit);}
        let trail=fxTrail(o,d,p-z*scale*0.38,p-z*scale*1.61);
        haze+=color*fxGlow(delta,0.42*scale)*0.27*(1.0-smoothstep(0.87,2.10,delta/scale));
        haze+=vec3f(1.0,0.49,0.12)*fxGlow(trail.x,0.0026)*(1.0-trail.y)*0.86;
    }
    // Two braided wakes describe the flock's paths even between beats.
    for(var lane=0;lane<2;lane++){
        let k=f32(lane)*12.0;
        let ink=select(vec3f(0.83,0.068,0.28),vec3f(1.0,0.55,0.10),lane==1);
        var prev=flock(0.0,k,time);
        for(var i=1;i<=78;i++){
            let a=fxTau*f32(i)/78.0;
            let next=flock(a,k,time);
            let s=fxTrail(o,d,prev,next);
            prev=next;
            if s.x>0.037 || s.z>result.w {continue;}
            let u=a-(1.0-s.y)*fxTau/78.0;
            let glint=pow(0.5+0.5*cos(12.0*(u-1.37*time)-k*0.27),7.0);
            haze+=ink*fxGlow(s.x,0.0015)*(0.21+0.42*glint);
        }
    }
    return result.rgb+haze;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
