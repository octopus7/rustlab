fn seed(i:i32)->vec3f {
    let k=f32(i);
    let y=1.0-2.0*(k+0.5)/27.0;
    let p=fxPolar(k*2.399963)*sqrt(max(0.0,1.0-y*y));
    return vec3f(p.x,y,p.y);
}
// A radial Voronoi cell is a convex cone clipped against the original
// sphere. Moving it intact preserves its curved outer surface.
fn part(o:vec3f,d:vec3f,axis:vec3f)->vec4f {
    let ball=fxBall(o,d,1.863);
    if(ball.x>ball.y){return vec4f(0,0,0,99);}
    var near=ball.x;
    var far=ball.y;
    var n=normalize(o+d*near);
    for(var j=0;j<27;j++){
        let v=seed(j)-axis;
        if(dot(v,v)<0.001 || dot(v,v)>1.79){continue;}
        let den=dot(d,v);
        let s=(-0.013-dot(o,v))/select(den,1e-7,abs(den)<1e-7);
        if(den<0.0 && s>near){near=s;n=normalize(v);}
        if(den>=0.0){far=min(far,s);}
    }
    if(near>far){return vec4f(0,0,0,99);}
    return vec4f(n,near);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o0=10.663*ro-vec3f(0,3.453,0);
    let yaw=0.61*time;
    let tilt=0.38*sin(0.74*time);
    let a=fxRotate(yaw)*o0.xz;
    let b=fxRotate(yaw)*rd.xz;
    let o=vec3f(fxRotate(tilt)*vec2f(a.x,o0.y),a.y);
    let d=vec3f(fxRotate(tilt)*vec2f(b.x,rd.y),b.y);
    let burst=pow(0.5+0.5*cos(2.623*time+0.427),2.0);
    var col=fxFloor(ro*10.663,rd,vec3f(0.046,0.293,0.562),2.413+1.531*burst);
    if(rd.y< -0.0001){
        let q=10.663*(ro.xz-rd.xz*ro.y/rd.y);
        let r=length(q);
        let split=exp(-58.0*abs(fbm(q*2.76)-0.551));
        col+=vec3f(0.118,0.561,1.0)*(split+0.45*fxGlow(r-1.26-2.21*burst,0.063))*exp(-0.086*r*r);
    }
    var end=99.0;
    for(var i=0;i<27;i++){
        let axis=seed(i);
        let k=f32(i);
        let random=hash21(vec2f(k,4.781));
        let lift=0.071+burst*(0.841+0.947*random);
        let origin=axis*lift;
        if(fxRay(axis*1.161+origin-o,d)>1.263){continue;}
        let hit=part(o-origin,d,axis);
        if(hit.w<end){
            end=hit.w;
            let n=hit.xyz;
            let p=o-origin+d*end;
            let depth=length(p);
            let light=max(0.0,dot(n,normalize(vec3f(-0.58,0.637,0.47))));
            let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),2.47);
            let glint=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.596,0.671,0.413)))),27.0);
            let refracted=p+0.79*refract(d,n,0.746);
            let caustic=fbm3(refracted*2.476+axis);
            let vein=exp(-41.0*abs(caustic-0.613));
            let tint=mix(vec3f(0.026,0.091,0.377),vec3f(0.232,0.608,0.919),light*0.73+0.339*caustic);
            let wall=1.0-smoothstep(1.799,1.861,depth);
            let inner=vec3f(0.281,0.756,1.0)*(0.263+0.69*wall)*exp(-0.64*depth);
            col=tint+inner+vec3f(0.721,0.941,1.0)*(glint+0.412*vein+0.731*rim);
        }
    }
    let center=fxRay(-o,d);
    for(var i=0;i<27;i++){
        let axis=seed(i);
        let k=f32(i);
        let lift=0.071+burst*(0.841+0.947*hash21(vec2f(k,4.781)));
        let delta=axis*(lift+1.849)-o;
        if(dot(delta,d)<end+0.13){
            col+=vec3f(0.616,0.881,1.0)*fxStar(delta,d,0.037)*pow(max(0.0,sin(k*47.31+time*3.21)),5.0);
        }
    }
    let alpha=smoothstep(-1.51,0.793,end+dot(o,d));
    col+=vec3f(0.193,0.681,1.0)*alpha*(fxGlow(center,0.729)+1.41*fxStar(-o,d,0.109));
    for(var i=0;i<134;i++){
        let k=f32(i);
        let age=fract(time*0.649+hash21(vec2f(k,3.81)));
        let z=1.0-2.0*(k+0.5)/134.0;
        let xy=fxPolar(k*2.399963)*sqrt(1.0-z*z);
        let v=vec3f(xy,z);
        let p=v*(1.64+2.317*age);
        let trace=fxTrail(o,d,p,p-v*(0.091+0.471*burst));
        if(trace.z<end && trace.x<0.431){
            col+=vec3f(0.457,0.821,1.0)*fxGlow(trace.x,0.021)*(1.0-trace.y)*sin(3.14159*age);
        }
    }
    return col;
}
