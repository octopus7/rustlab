// The emitter and every particle share the same downward-sloping axis.
fn beam(p:vec3f)->vec3f {
    let xy=fxRotate(0.548)*p.xy;
    return vec3f(xy,p.z);
}
fn mist(p:vec3f,t:f32)->vec4f {
    let u=p.x/6.79;
    let turn=1.38*p.x-4.479*t;
    let q=fxRotate(turn)*p.yz;
    let pulse=0.623+0.373*sin(1.58*p.x-4.971*t);
    let radius=0.131+u*(1.267+0.246*pulse);
    let n=fbm3(vec3f(p.x*1.84-8.21*t,4.31*q));
    let plume=abs(q.x+0.16*sin(3.96*p.x-5.97*t))+0.17*abs(q.y);
    let r=length(q);
    let dense=clamp(1.0-r/radius+1.21*(n-0.45),0.0,1.0);
    let stream=exp(-7.3*plume)*smoothstep(0.0,0.17,u);
    let tint=mix(vec3f(0.137,0.438,0.864),vec3f(0.784,1.0,1.0),0.56*n+0.29*pulse+0.53*stream);
    let alpha=dense*(1.391+1.75*pulse)*(1.0-smoothstep(0.78,1.0,u));
    return vec4f(tint,alpha);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=fxRotate(0.472)*ro.xz;
    let ray=fxRotate(0.472)*rd.xz;
    let world=vec3f(v.x,ro.y,v.y)*10.43;
    let dir=vec3f(ray.x,rd.y,ray.y);
    let origin=vec3f(-2.38,4.817,0);
    let o=beam(world-origin);
    let d=beam(dir);
    var col=studio(rd);
    if(dir.y< -0.0001){
        let q=world.xz-dir.xz*world.y/dir.y-vec2f(2.03,0.0);
        let r=length(q*vec2f(0.91,1.14));
        let grain=fbm(q*4.12);
        let fissure=exp(-39.0*abs(grain-0.511));
        let lash=pow(0.5+0.5*cos(13.7*r-7.61*time+grain*3.82),7.0);
        col+=vec3f(0.153,0.642,1.0)*exp(-0.321*r*r)*(0.423+fissure+0.46*lash);
    }
    for(var j=0;j<3;j++){
        let k=f32(j);
        let x=-0.51+0.48*k;
        let s=fxPlane(o,d,vec3f(1,0,0),x);
        if(s>0.0){
            let p=o+s*d;
            let r=length(p.yz);
            let radius=1.59-0.412*k;
            let q=fxFold(fxRotate(time*(1.21-0.927*k))*p.yz,8.0);
            let facet=abs(q.x-radius)+1.13*abs(q.y);
            let bead=abs(facet-0.171);
            let spoke=max(abs(q.y),abs(q.x-0.76*radius)-0.297*radius);
            let light=fxGlow(r-radius,0.025)+0.427*fxGlow(r-radius+0.137,0.021);
            let hex=fxGlow(bead,0.024)+0.461*fxGlow(spoke,0.018);
            col+=vec3f(0.169,0.646,1.0)*light+vec3f(0.669,0.871,1.0)*hex;
        }
    }
    let box=boxRange(o,d,vec3f(0,-1.96,-1.96),vec3f(6.79,1.96,1.96));
    let extent=box.y-box.x;
    if(extent>0.0){
        let count=ceil(extent/0.057);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let p=o+d*(box.x+(f32(i)+0.5)*ds);
            let w=mist(p,time);
            let alpha=1.0-exp(-ds*w.w);
            sum+=alpha*trans*w.xyz;
            trans*=1.0-alpha;
        }
        col=col*trans+sum;
    }
    let source=fxRay(-o,d);
    col+=vec3f(0.417,0.827,1.0)*(fxGlow(source,0.311)+0.71*fxStar(-o,d,0.084));
    for(var i=0;i<179;i++){
        let k=f32(i);
        let u=fract(0.891*time+0.618034*k);
        let a=fxPolar(k*4.817+2.771*u+0.7*time);
        let xz=a*(0.052+u*(0.813+1.567*hash21(vec2f(k,6.27))));
        let p=vec3f(6.97*u,xz);
        let h=origin.y-p.x*sin(0.548)+p.y*cos(0.548);
        if(h<0.0){continue;}
        let b=p-vec3f(0.103+0.413*hash21(vec2f(k,0.158)),xz*0.133);
        let m=fxTrail(o,d,p,b);
        if(m.x<0.37){
            let wink=select(0.0,1.0,i%9==0);
            col+=vec3f(0.491,0.852,1.0)*sin(3.14159*u)*(fxGlow(m.x,0.021)*(1.0-m.y)+0.421*wink*fxStar(p-o,d,0.037));
        }
    }
    // Fresh frost gathers into radial shards at the point of impact.
    var nearest=100.0;
    for(var i=0;i<27;i++){
        let k=f32(i);
        let phase=fract(k*0.618034+0.56*time);
        let radial=fxPolar(k*2.73);
        let center=vec3f(2.09,0.015,0);
        let axis=vec3f(radial.x,0,radial.y);
        let root=center+axis*(0.19+1.18*phase);
        let size=sin(phase*3.14159);
        let tip=root+(axis*0.507+vec3f(0,0.421+1.14*hash21(vec2f(k,63.2)),0))*size;
        let m=fxTrail(world,dir,root,tip);
        let w=0.163*size*(1.0-m.y);
        if(m.x<w && m.z<nearest){
            nearest=m.z;
            let edge=m.x/w;
            let frost=select(vec3f(0.083,0.361,0.867),vec3f(0.451,0.876,1.0),edge>0.57);
            col=frost+vec3f(0.631,0.957,1.0)*(0.731*m.y+0.28*edge);
        }
    }
    let impact=fxRay(vec3f(2.09,0.521,0)-world,dir);
    col+=vec3f(0.142,0.632,0.911)*fxGlow(impact,0.621)*0.56;
    return col;
}
