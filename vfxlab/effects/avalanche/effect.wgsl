fn mountain(q:vec2f)->f32 {
    let x=q.x;
    let z=q.y;
    let ridge=0.77*abs(2.0*fbm(q*vec2f(2.41,1.31))-1.0)+0.311*noise2(q*8.7);
    let spine=5.391-1.776*length((q-vec2f(-1.977,0.182))*vec2f(1.09,0.794));
    let flanks=4.24-1.631*length((q-vec2f(-1.063,-1.481))*vec2f(0.931,1.164));
    let toe=1.711-0.496*abs(x)-0.371*abs(z);
    let extent=1.0-smoothstep(2.917,4.267,length(q*vec2f(0.933,1.263)));
    return (max(max(spine,flanks),toe)+ridge)*extent;
}
fn rock(p:vec3f)->f32 {
    return max(p.y-mountain(p.xz),0.017-p.y);
}
fn powder(p:vec3f,t:f32)->vec4f {
    let n=fbm3(p*vec3f(2.274,2.714,3.311)+vec3f(-t*3.917,2.787*t,-0.173*t));
    let q=p+vec3f(0.376,0,0);
    let x=q.x;
    let center=0.217+0.281*sin(x*1.571-1.071*t);
    let slope=0.854+3.94*exp(-0.701*max(0.0,x+0.887));
    let width=0.281+0.224*(x+1.716);
    let ground=length(vec2f((q.y-slope)*0.736,q.z-center));
    let bed=max(ground-width,max(-x-1.674,x-3.171));
    let pulse=0.5+0.5*sin(2.431*t-1.837*x);
    let billow=0.397*pulse+1.79*(n-0.5);
    let field=bed-billow;
    let alpha=(1.0-smoothstep(-0.157,0.271,field))*(1.0-smoothstep(5.671,6.731,p.y));
    let light=clamp(0.031+0.217*(q.y-slope)+0.853*n,0.0,1.0);
    let ice=mix(vec3f(0.141,0.304,0.571),vec3f(0.874,0.943,1.0),light);
    return vec4f(ice,alpha*(1.874+1.281*pulse));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let xz=fxRotate(-0.437)*ro.xz;
    let ray=fxRotate(-0.437)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*11.527-vec3f(-0.413,0.547,0);
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(o,d,vec3f(0.097,0.177,0.287),3.791);
    let b=boxRange(o,d,vec3f(-4.77,0,-3.561),vec3f(4.77,6.937,3.561));
    var end=100.0;
    var s=b.x;
    for(var i=0;i<138 && s<b.y;i++){
        let p=o+d*s;
        let h=rock(p);
        if(h<0.005){
            end=s;
            let e=vec2f(0.012,-0.012);
            let n=normalize(e.xyy*rock(p+e.xyy)+e.yxy*rock(p+e.yxy)+e.yyx*rock(p+e.yyx)+e.xxx*rock(p+e.xxx));
            let key=0.367+0.613*max(0.0,dot(n,normalize(vec3f(-0.621,0.791,0.419))));
            let grain=noise3(p*17.31);
            let cap=smoothstep(0.71,1.19,n.y+0.149*p.y+0.213*grain);
            let basalt=vec3f(0.163,0.249,0.391)*(0.741+0.47*grain);
            col=mix(basalt,vec3f(0.771,0.884,0.973),cap)*key;
            break;
        }
        s+=0.179*h;
    }
    let extent=min(end,b.y)-b.x;
    if(extent>0.0){
        let count=ceil(extent/0.067);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let p=o+d*(b.x+ds*(f32(i)+0.5));
            let cloud=powder(p,time);
            let alpha=1.0-exp(-cloud.w*ds);
            sum+=trans*cloud.xyz*alpha;
            trans*=1.0-alpha;
            if(trans<0.008){break;}
        }
        col=col*trans+sum;
    }
    for(var i=0;i<167;i++){
        let k=f32(i);
        let u=fract(0.537*time+0.618034*k);
        let x=-1.438+5.71*u;
        let z=sin(k*3.657)*(0.71+1.731*u);
        let h=0.841+4.317*exp(-3.619*u)+1.691*hash21(vec2f(k,41.3))*sin(u*3.14159);
        let p=vec3f(x,h,z);
        let m=fxTrail(o,d,p,p+vec3f(0.131,-0.173+0.137*u,0));
        if(m.x<0.481 && m.z<end){col+=vec3f(0.337,0.511,0.671)*fxGlow(m.x,0.021)*sin(u*3.14159);}
    }
    // Ice blocks tumble ahead of the denser snow.
    for(var i=0;i<23;i++){
        let k=f32(i);
        let u=fract(time*0.613+0.618034*k);
        let x=-0.43+4.391*u;
        let z=0.731+sin(k*5.41)*(0.661+1.49*u);
        let h=0.221+3.671*(1.0-u)*(1.0-u)+1.091*sin(3.14159*u);
        let p=vec3f(x,h,z);
        let size=0.021+0.091*hash21(vec2f(k,4.79));
        let a=fxRotate(k+time*5.831);
        let org=vec3f(a*(o-p).xy,o.z-p.z);
        let ray=vec3f(a*d.xy,d.z);
        let hit=boxRange(org,ray,vec3f(-size),vec3f(size));
        if(hit.x<hit.y && hit.x<end){
            let q=abs(org+ray*hit.x);
            let key=select(0.381,0.771,q.y>max(q.x,q.z));
            let edge=exp(-87.0*abs((q.x+q.y+q.z-min(q.x,min(q.y,q.z)))-2.0*size));
            let shard=vec3f(0.419,0.734,1.0)*key+vec3f(0.184,0.237,0.317)*(1.0+edge);
            col=mix(col,shard,sin(3.14159*u));
        }
    }
    return col;
}
