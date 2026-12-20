fn floret(p:vec3f,t:f32)->vec2f {
    let y=p.y;
    let axis=vec2f(0.217*sin(1.49*y),0.182*sin(1.376*y));
    let stem=length(p.xz-axis)-0.076;
    var m=vec2f(max(stem,y-4.48),1.0);
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let v=vec3f(side*p.x,fxRotate(0.443*side)*vec2f(y-1.317-0.523*f32(j),side*p.z));
        let u=fxRotate(-0.371)*(v.xy-vec2f(0.979,0.382));
        let rim=length(vec2f(u.x,v.z*1.791))-0.916;
        let leaf=max(abs(u.y+0.237*v.z-0.123*u.x*u.x)-0.053,rim);
        let blade=fxRod(v,vec3f(0,0,0),vec3f(1.72,0.716,0))-0.059;
        if(min(leaf,blade)<m.x){m=vec2f(min(leaf,blade),1.0);}
    }
    let head=p-vec3f(-0.057,3.437,-0.086);
    let q=vec3f(head.x,fxRotate(-0.27)*head.yz);
    let r=length(q.xz);
    let h=q.y;
    for(var j=0;j<5;j++){
        let k=f32(j);
        let n=7.0-floor(k*0.571);
        let u=fxFold(fxRotate(k*2.347+0.207*h)*q.xz,n);
        let flare=0.249-0.038*k+0.064*sin(t*2.137-k*0.61);
        let reach=1.087-0.177*k+0.537*h-0.173*h*h+flare*pow(max(0.0,h-0.431),2.0);
        let lip=1.491+0.217*k+0.133*sin(u.z*5.74+k);
        let f=abs(u.y)/(0.921-0.117*k);
        let face=r-reach+0.407*f*f+0.156*u.y;
        let margin=h-lip+0.786*f*f;
        let d=max(abs(face)-0.087,max(margin,-h-0.273+0.091*k))*0.443;
        if(d<m.x){m=vec2f(d,2.0+0.127*k);}
    }
    let inner=length(vec3f(q.x,(q.y-1.218)*0.43,q.z))-0.477;
    if(inner<m.x){m=vec2f(inner,2.51);}
    return m;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.481*time-0.917;
    let xz=fxRotate(yaw)*ro.xz;
    let ray=fxRotate(yaw)*rd.xz;
    let o=9.713*vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let thaw=3.46+2.137*sin(1.342*time);
    var col=fxFloor(o,d,vec3f(0.096,0.219,0.317),2.57);
    if(d.y< -0.0001){
        let q=o.xz-d.xz*o.y/d.y;
        let grain=fbm(q*3.317+0.371*time);
        let r=length(q);
        let rings=pow(0.5+0.5*cos(16.193*r-5.427*time+2.63*grain),5.0);
        col+=vec3f(0.179,0.664,0.763)*(0.431*grain+0.741*rings)*exp(-0.266*r*r);
    }
    let b=boxRange(o,d,vec3f(-2.813,0,-2.813),vec3f(2.813,6.437,2.813));
    var s=b.x;
    var end=100.0;
    for(var i=0;i<175 && s<b.y;i++){
        let p=o+d*s;
        let h=floret(p,time);
        if(h.x<0.0023){
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*floret(p+e.xyy,time).x+e.yxy*floret(p+e.yxy,time).x+
                e.yyx*floret(p+e.yyx,time).x+e.xxx*floret(p+e.xxx,time).x);
            let light=0.371+0.621*max(0.0,dot(n,normalize(vec3f(-0.457,0.821,0.547))));
            let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),2.273);
            let noise=fbm3(p*3.719);
            let distance=p.y-thaw+0.674*(noise-0.5);
            let veins=exp(-41.0*abs(noise-0.563));
            let red=vec3f(1.0,0.054,0.139)*(light+0.16*(h.y-2.0))+vec3f(0.611,0.176,0.127)*edge;
            let leaf=vec3f(0.071,0.539,0.317)*light+vec3f(0.247,0.517,0.116)*veins;
            let ice=vec3f(0.093,0.571,0.946)*light+vec3f(0.491,0.893,1.0)*(0.21+0.814*edge+0.327*veins);
            col=mix(select(leaf,red,h.y>1.5),ice,smoothstep(-0.043,0.043,distance));
            col+=vec3f(1.0,0.497,0.131)*fxGlow(distance,0.042);
            end=s;
            break;
        }
        s+=h.x*0.776;
    }
    for(var i=0;i<81;i++){
        let k=f32(i);
        let age=fract(0.359*time+k*0.618034);
        let q=fxPolar(k*4.39+0.374*time)*(0.791+1.151*hash21(vec2f(k,7.17)));
        let y=5.893*(1.0-age*age);
        let delta=vec3f(q.x,y,q.y)-o;
        let r=fxRay(delta,d);
        if(r<0.679 && dot(delta,d)<end){
            let warm=1.0-smoothstep(-0.371,0.371,y-thaw);
            let tint=mix(vec3f(0.397,0.836,1.0),vec3f(1.0,0.554,0.117),warm);
            col+=tint*select(fxGlow(r,0.027),fxStar(delta,d,0.033),i%7==0)*sin(3.14159*age);
        }
    }
    for(var i=0;i<17;i++){
        let k=f32(i);
        let age=fract(0.673*time+0.618034*k);
        let xzDrop=fxPolar(2.34*k)*(0.671+0.694*hash21(vec2f(7.13,k)));
        let p=vec3f(xzDrop.x,3.52*(1.0-age*age),xzDrop.y);
        let radius=0.043+0.031*hash21(vec2f(k,52.76));
        let drop=fxBall(o-p,d,radius);
        if(drop.x<drop.y && drop.x<end){
            let n=normalize(o+d*drop.x-p);
            let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),1.71);
            col=vec3f(0.137,0.659,0.827)+vec3f(0.711,0.893,1.0)*(edge+max(0.0,n.y));
            end=drop.x;
        }
    }
    return col;
}
