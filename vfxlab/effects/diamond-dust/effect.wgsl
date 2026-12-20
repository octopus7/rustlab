fn twig(p:vec2f,a:vec2f,b:vec2f)->f32 {
    let axis=b-a;
    return length(p-a-axis*clamp(dot(p-a,axis)/dot(axis,axis),0.0,1.0));
}
fn snowflake(q:vec2f,seed:f32)->f32 {
    let sector=fxFold(q,6.0);
    let p=vec2f(sector.x,abs(sector.y));
    var d=twig(p,vec2f(0,0),vec2f(1,0));
    let size=0.203+0.131*seed;
    d=min(d,twig(p,vec2f(0.468,0),vec2f(0.468+size,size)));
    d=min(d,twig(p,vec2f(0.741,0),vec2f(0.899,0.158)));
    d=min(d,twig(p,vec2f(0.237,0),vec2f(0.396,0.228)));
    d=min(d,twig(p,vec2f(0.413,0),vec2f(0.269,0.156)));
    if(seed>0.513){d=min(d,abs(length(p-vec2f(0.71,0.231))-0.113));}
    return d;
}
fn wind(p:vec3f,t:f32)->vec3f {
    let u=p.y/6.41;
    let a=atan2(p.z,p.x+0.00001);
    let r=length(p.xz);
    let wave=a-1.307*t-1.233*p.y;
    let n=fbm3(p*vec3f(1.83,2.793,1.83)+vec3f(0,-1.971*t,0));
    let bend=1.341+0.519*sin(wave*2.0)+0.716*(n-0.5);
    let stripe=exp(-3.071*abs(r-bend))*pow(0.5+0.5*cos(wave*2.0+n*2.1),1.93);
    let hue=mix(vec3f(0.113,0.471,0.817),vec3f(0.521,0.154,0.836),0.5+0.5*sin(wave));
    return hue*(stripe+0.143*exp(-0.33*r*r))*sin(u*3.14159)*n;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.38*ro;
    var col=fxFloor(o,rd,vec3f(0.126,0.184,0.361),2.61);
    if(rd.y< -0.0001){
        let p=o.xz-rd.xz*o.y/rd.y;
        let r=length(p);
        let a=atan2(p.y,p.x+0.00001);
        let swirl=pow(0.5+0.5*sin(6.0*a+5.78*r-4.83*time),5.0);
        col+=vec3f(0.277,0.613,1.0)*swirl*exp(-0.292*r*r);
    }
    let bounds=boxRange(o,rd,vec3f(-3.31,0,-3.31),vec3f(3.31,6.41,3.31));
    let extent=bounds.y-bounds.x;
    if(extent>0.0){
        let count=ceil(extent/0.104);
        let ds=extent/count;
        for(var i=0;i<i32(count);i++){
            let p=o+rd*(bounds.x+(f32(i)+0.5)*ds);
            col+=wind(p,time)*ds*1.137;
        }
    }
    for(var i=0;i<41;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,61.4));
        let u=fract(0.196*time+k*0.618034);
        let a=1.273*time+5.8*u+k*4.317;
        let xz=fxPolar(a)*(1.327+1.632*seed);
        let pos=vec3f(xz.x,0.423+5.891*u,xz.y);
        let size=0.218+0.412*seed;
        if(fxRay(pos-o,rd)>1.38*size){continue;}
        let axis=fxPolar(k*3.21+time*1.19);
        let n=normalize(vec3f(axis.x,0.361+0.711*cos(time*2.13+k),axis.y));
        let right=vec3f(axis.y,0,-axis.x);
        let up=cross(n,right);
        let s=fxPlane(o-pos,rd,n,0);
        if(s>0.0){
            let v=o+s*rd-pos;
            let q=fxRotate(k+time*1.74)*vec2f(dot(v,right),dot(v,up))/size;
            if(length(q)<1.3){
                let distance=snowflake(q,seed);
                let width=0.018/size;
                let angleFade=smoothstep(0.047,0.41,abs(dot(n,rd)));
                let line=fxGlow(distance,width)*sin(3.14159*u)*angleFade*0.814;
                col+=mix(vec3f(0.376,0.923,1.0),vec3f(0.974,0.749,1.0),seed)*line;
            }
        }
    }
    for(var j=0;j<2;j++){
        let k=f32(j);
        var prev=vec3f(0);
        var nearest=vec2f(100,0);
        for(var i=0;i<=51;i++){
            let u=f32(i)/51.0;
            let a=k*3.14159+7.716*u+time*1.307;
            let q=fxPolar(a)*(1.247+0.918*u+0.427*sin(u*9.51));
            let p=vec3f(q.x,6.56*u,q.y);
            let m=fxTrail(o,rd,prev,p);
            if(i>0 && m.x<nearest.x){nearest=vec2f(m.x,u);}
            prev=p;
        }
        col+=vec3f(0.164,0.318,0.722)*fxGlow(nearest.x,0.034)*sin(3.14159*nearest.y);
    }
    for(var i=0;i<151;i++){
        let k=f32(i);
        let u=fract(0.287*time+0.618034*k);
        let xz=fxPolar(k*5.871+1.171*time+4.82*u)*(0.156+3.11*hash21(vec2f(k,18.97)));
        let p=vec3f(xz.x,6.71*u,xz.y);
        let delta=p-o;
        let r=fxRay(delta,rd);
        if(r<0.776){
            let glow=select(fxGlow(r,0.021),fxStar(delta,rd,0.034),i%6==0);
            col+=vec3f(0.671,0.819,1.0)*glow*sin(u*3.14159);
        }
    }
    return col;
}
