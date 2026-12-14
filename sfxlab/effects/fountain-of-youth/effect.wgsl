fn fountain(p:vec3f)->vec2f {
    let r=length(p.xz);
    let a=atan2(p.x,p.z+0.00001);
    let stripe=cos(a*18.0);
    let base=max(r-2.793,abs(p.y-0.261)-0.257);
    let trim=length(vec2f(r-2.681,p.y-0.437))-0.216;
    let shaft=max(r-0.417-0.191*cos(2.479*p.y)-0.043*stripe,abs(p.y-1.693)-1.331);
    let lip=length(vec2f(r-1.716,p.y-2.936))-0.124;
    let rim=length(vec2f(r-0.691,p.y-2.147))-0.137;
    let bowl=max(abs(p.y-2.094-0.293*r*r+0.047*stripe)-0.129,r-1.773);
    let pool=max(r-1.707,abs(p.y-2.912)-0.06);
    let lower=max(r-2.561,abs(p.y-0.587)-0.071);
    let stem=max(r-0.131,abs(p.y-3.413)-0.712);
    let q=fxFold(p.xz,8.0);
    let leaf=vec3f(fxRotate(-0.913)*(vec2f(q.x,p.y)-vec2f(0.368,4.037)),q.y);
    let petal=(length(leaf/vec3f(0.651,0.119,0.187))-1.0)*0.119;
    var hit=vec2f(min(base,min(shaft,bowl*0.63)),1.0);
    let band=min(min(trim,lip),min(rim,min(stem,petal)));
    if(band<hit.x){hit=vec2f(band,2.0);}
    if(min(pool,lower)<hit.x){hit=vec2f(min(pool,lower),3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.494*ro;
    var col=fxFloor(o,rd,vec3f(0.031,0.211,0.147),3.12);
    let b=boxRange(o,rd,vec3f(-3.117,0,-3.117),vec3f(3.117,4.917,3.117));
    var s=b.x;
    var end=100.0;
    for(var i=0;i<124 && s<b.y;i++){
        let p=o+s*rd;
        let h=fountain(p);
        if(h.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*fountain(p+e.xyy).x+e.yxy*fountain(p+e.yxy).x+
                e.yyx*fountain(p+e.yyx).x+e.xxx*fountain(p+e.xxx).x);
            let light=0.431+0.561*max(0.0,dot(n,normalize(vec3f(-0.597,0.781,0.516))));
            let marble=fbm3(p*2.61);
            let stone=mix(vec3f(0.319,0.469,0.396),vec3f(0.931,0.883,0.697),smoothstep(0.217,0.631,marble));
            col=stone*light;
            if(h.y>1.5){col=fxBrass(n,rd,vec3f(0.89,0.623,0.247));}
            if(h.y>2.5){
                let ripple=pow(0.5+0.5*cos(21.34*length(p.xz)-7.14*time+4.43*marble),6.0);
                col=vec3f(0.019,0.57,0.463)+vec3f(0.211,0.311,0.214)*ripple;
            }
            break;
        }
        s+=0.744*h.x;
    }
    for(var j=0;j<24;j++){
        let k=f32(j);
        let upper=j<8;
        let a=select(k*0.392699,k*0.785398+0.311*time,upper);
        var prev=vec3f(0);
        var best=vec2f(99,0);
        for(var i=0;i<=17;i++){
            let u=f32(i)/17.0;
            let r=select(1.687+0.831*u,0.133+1.39*u,upper);
            let y=select(3.009+0.511*u-2.914*u*u,4.131+6.33*u-7.513*u*u,upper);
            let q=fxPolar(a+0.119*sin(3.14159*u))*r;
            let p=vec3f(q.x,y,q.y);
            let m=fxTrail(o,rd,prev,p);
            if(i>0 && m.z<end && m.x<best.x){best=vec2f(m.x,u+(m.y-1.0)/17.0);}
            prev=p;
        }
        let wisp=pow(0.5+0.5*cos(31.71*best.y-18.174*time+k),4.0);
        let core=fxGlow(best.x,0.037+0.021*wisp);
        col+=vec3f(0.194,0.976,0.746)*core*(0.437+0.61*wisp);
    }
    for(var i=0;i<92;i++){
        let k=f32(i);
        let u=fract(0.263*time+0.618034*k);
        let a=k*3.217+time*0.814;
        let r=1.941+0.89*sin(k*41.71);
        let q=fxPolar(a)*r;
        let p=vec3f(q.x,0.431+5.983*u,q.y);
        let delta=p-o;
        let gap=fxRay(delta,rd);
        if(gap<0.53 && dot(delta,rd)<end){
            let tint=select(vec3f(1.0,0.693,0.161),vec3f(0.309,1.0,0.711),i%3==0);
            let v=vec3f(cos(a+time),0.4+0.31*sin(k),sin(a+time));
            let m=fxTrail(o,rd,p-0.084*v,p+0.084*v);
            let shape=select(fxGlow(m.x,0.021+0.037*sin(m.y*3.14159)),fxStar(delta,rd,0.027),i%3==0);
            col+=tint*shape*sin(u*3.14159);
        }
    }
    for(var i=0;i<84;i++){
        let k=f32(i);
        let age=fract(time*1.731+k*0.618034);
        let q=fxPolar(k*5.813+0.117*time)*(2.411-0.286*age);
        let p=vec3f(q.x,0.691+age*(1.0-age)*(0.613+1.469*hash21(vec2f(k,7.42))),q.y);
        let delta=p-o;
        let r=fxRay(delta,rd);
        if(r<0.514 && dot(delta,rd)<end){
            col+=vec3f(0.371,0.911,0.731)*fxGlow(r,0.028)*sin(3.14159*age);
        }
    }
    return col;
}
