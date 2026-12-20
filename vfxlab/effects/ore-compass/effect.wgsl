const fulcrum=vec3f(0,0.678,0);

fn orient(t:f32)->mat3x3f{
    let theta=0.59*sin(2.89*t);
    let turn=0.77*t;
    let ax=fxPolar(turn);
    let y=vec3f(sin(theta)*ax.x,cos(theta),sin(theta)*ax.y);
    let z=vec3f(-ax.y,0,ax.x);
    return mat3x3f(cross(y,z),y,z);
}

fn plumb(p:vec3f,t:f32)->vec2f{
    let q=transpose(orient(t))*(p-fulcrum);
    let id=clamp(round(-q.y/0.028),0.0,10.0);
    var ring=6.0;
    for(var i=0;i<2;i++){
        let link=clamp(id-f32(i)*sign(q.y+id*0.028),0.0,10.0);
        let local=vec3f(fxRotate(link*1.570796+0.34*t)*q.xz,q.y+0.028*link);
        let wire=length(vec2f(length(vec2f(local.x,local.z*0.61))-0.011,local.y))-0.0033;
        ring=min(ring,wire);
    }
    let anchor=length(p-fulcrum)-0.028;
    var hit=vec2f(min(ring*0.82,anchor),1);
    let y=q.y+0.374;
    let r=length(q.xz);
    let u=fxFold(fxRotate(0.81*t)*q.xz,6.0);
    let cone=max(u.x-0.079-0.55*y,abs(y+0.069)-0.069);
    let pommel=max(r-0.072+0.94*y,abs(y-0.037)-0.04);
    let mount=max(r-0.094,abs(y)-0.013)-0.003;
    let crown=max(r-0.054,abs(y-0.059)-0.006)-0.004;
    if cone<hit.x {hit=vec2f(cone*0.83,2);}
    if min(mount,min(crown,pommel))<hit.x {hit=vec2f(min(mount,min(crown,pommel)),1);}
    return hit;
}

fn rose(p:vec3f,t:f32,tip:vec3f)->vec3f{
    let brass=vec3f(0.95,0.63,0.26);
    let blue=vec3f(0.16,0.69,1.0);
    let r=length(p.xz);
    let soil=fbm3(p*38.0);
    let quarter=fxFold(p.xz,4.0);
    let tick=fxFold(p.xz,72.0);
    let ray=fxFold(p.xz,8.0);
    let mark=0.22*ray.x+abs(ray.y);
    let len=select(0.041,0.061,i32(ray.z)%2==0);
    let pointer=1.0-smoothstep(len,len+0.002,mark);
    let base=mix(vec3f(0.046,0.063,0.11),vec3f(0.21,0.16,0.13),soil);
    let gold=brass*(0.71+0.23*soil);
    var col=mix(base,gold*select(0.36,0.95,ray.y<0.0),pointer);
    let distance=length(p.xz-tip.xz);
    let major=i32(tick.z)%6==0;
    let narrow=select(0.013,0.026,major);
    let dash=fxGlow(tick.y,0.0018)*(1.0-smoothstep(narrow,narrow+0.002,abs(r-0.321)));
    let edge=min(abs(r-0.283),abs(r-0.369));
    col+=brass*(fxGlow(edge,0.0023)+dash+fxGlow(r-0.106,0.0016));
    let jewel=length(quarter.xy-vec2f(0.329,0));
    col=mix(col,blue*1.4,1.0-smoothstep(0.011,0.017,jewel));
    let pulse=fract(1.38*t);
    col+=blue*(fxGlow(distance-pulse*0.166,0.0037)*(1.0-pulse)+0.83*exp(-22.0*distance));
    return col*(1.0-smoothstep(0.372,0.379,r));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let brass=vec3f(1.0,0.64,0.23);
    let blue=vec3f(0.19,0.73,1.0);
    let tip=fulcrum+orient(time)*vec3f(0,-0.511,0);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.062);
    var col=fxFloor(ro,rd,brass*0.11,0.41);
    var depth=6.0;
    if g>0.0 {
        let p=ro+rd*g;
        if length(p.xz)<0.379 {
            col=rose(p,time,tip);
            depth=g;
        }
    }
    let box=boxRange(ro,rd,vec3f(-0.403,0,-0.403),vec3f(0.403,0.723,0.403));
    var z=box.x;
    for(var i=0;i<139 && z<min(depth,box.y);i++){
        let p=ro+z*rd;
        let hit=plumb(p,time);
        let basin=max(length(p.xz)-0.378,abs(p.y-0.031)-0.029);
        if basin<0.0003 {
            depth=z;
            let n=normalize(vec3f(p.x,0,p.z));
            col=fxBrass(n,rd,brass)*(0.33+0.67*fxGlow(p.y-0.039,0.004));
            break;
        }
        if hit.x<0.00031 {
            depth=z;
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*plumb(p+e.xyy,time).x+e.yyx*plumb(p+e.yyx,time).x
                +e.yxy*plumb(p+e.yxy,time).x+e.xxx*plumb(p+e.xxx,time).x);
            col=fxBrass(n,rd,brass);
            let gem=transpose(orient(time))*(p-tip);
            let inlay=fxFold(gem.xz,8.0);
            let diamond=abs(abs(inlay.y)+abs(gem.y-0.137)-0.008);
            col+=blue*fxGlow(diamond,0.0019);
            if hit.y==2.0 {
                let s=transpose(orient(time))*(p-tip);
                let axis=fxFold(fxRotate(0.81*time)*s.xz,6.0);
                let vein=fxGlow(abs(axis.y)-0.33*s.y,0.0021);
                let noise=fbm3(s*vec3f(41,18,41));
                col=fxBrass(n,rd,blue)*(0.21+0.57*noise)+blue*vein;
                col+=blue*(1.0-smoothstep(0.0,0.059,s.y));
            }
            break;
        }
        z+=0.69*min(hit.x,basin);
    }
    var prev=tip;
    for(var i=1;i<=29;i++){
        let f=f32(i)/29.0;
        let q=fulcrum+orient(time-0.41*f)*vec3f(0,-0.511,0);
        let path=fxTrail(ro,rd,prev,q);
        if path.z<depth+0.004 {col+=blue*fxGlow(path.x,0.0015)*(1.0-f)*0.37;}
        prev=q;
    }
    let trace=fxTrail(ro,rd,tip,vec3f(tip.x,0.063,tip.z));
    if trace.z<depth+0.001 {col+=blue*fxGlow(trace.x,0.0023)*0.79;}
    if dot(tip-ro,rd)<depth+0.012 {col+=blue*fxStar(tip-ro,rd,0.009);}
    for(var i=0;i<14;i++){
        let k=f32(i);
        let at=fxPolar(2.39996*k)*(0.121+0.179*hash21(vec2f(k,32)));
        let dist=length(tip.xz-at);
        let spark=exp(-96.0*dist*dist);
        let center=vec3f(at.x,0.073+0.049*spark,at.y);
        let b=fxBall(ro-center,rd,0.016+0.012*spark);
        if b.x<b.y && b.x<depth {
            depth=b.x;
            let n=normalize(ro+rd*depth-center);
            let raw=fbm3(n*4.0);
            col=fxBrass(n,rd,brass)*(0.37+0.59*raw)+blue*1.4*spark;
        }
    }
    return col;
}
