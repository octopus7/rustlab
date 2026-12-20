fn arch(p:vec3f,t:f32)->f32 {
    let z=abs(p.z);
    let q=vec2f(p.x,max(0.0,p.y-2.773));
    let r=length(q);
    let edge=max(abs(r-2.761)-0.617,z-0.879);
    let ridge=0.317*(fbm3(p*2.117)-0.517);
    var h=edge+ridge;
    let x=round(3.041*p.x)/3.041;
    if(abs(x)<2.141){
        let base=2.771+sqrt(max(0.0,4.91-x*x));
        let u=0.621+0.916*hash21(vec2f(x,14.71))+0.237*sin(t*1.411+x*7.31);
        let v=vec2f(p.x-x,z-0.729);
        let tip=max(length(v)-0.164*(1.0+(p.y-base)/u),p.y-base-0.139);
        h=min(h,tip);
    }
    return h*0.586;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.714+0.417*cos(time*1.791);
    let xz=fxRotate(yaw)*ro.xz;
    let v=fxRotate(yaw)*rd.xz;
    let o=10.683*vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(v.x,rd.y,v.y);
    var col=fxFloor(o,d,vec3f(0.071,0.216,0.414),3.513);
    var end=99.0;
    if(d.y< -0.0001){
        end=-o.y/d.y;
        let q=o.xz+d.xz*end;
        let n=fbm(q*4.317-time*0.211);
        let r=length(q*vec2f(0.821,1.37));
        let wake=pow(0.5+0.5*cos(16.417*r-7.71*time+4.231*n),6.0);
        col+=vec3f(0.107,0.733,0.981)*(0.317*n+wake*n)*(1.0-smoothstep(2.341,3.693,r));
    }
    let b=boxRange(o,d,vec3f(-3.73,0,-1.179),vec3f(3.73,6.57,1.179));
    var s=b.x;
    for(var i=0;i<160 && s<min(b.y,end);i++){
        let p=o+d*s;
        let h=arch(p,time);
        if(h<0.0027){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*arch(p+e.xyy,time)+e.yxy*arch(p+e.yxy,time)+e.yyx*arch(p+e.yyx,time)+e.xxx*arch(p+e.xxx,time));
            let light=0.417+0.58*max(dot(n,normalize(vec3f(-0.531,0.719,0.547))),0.0);
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.273);
            let frost=fbm3(p*vec3f(6.47,2.17,3.731));
            let vein=exp(-47.0*abs(frost-0.597));
            col=mix(vec3f(0.063,0.173,0.469),vec3f(0.317,0.719,0.917),frost)*light;
            col+=vec3f(0.581,0.849,1.0)*(rim+0.491*vein+0.411*smoothstep(0.57,0.831,n.y));
            let inner=length(vec2f(p.x,max(0.0,p.y-2.771)));
            col+=vec3f(0.231,0.397,0.441)*(1.0-smoothstep(1.931,2.683,inner));
            col+=vec3f(0.093,0.347,0.431)*pow(0.5+0.5*sin(3.741*inner-2.571*time),6.0);
            break;
        }
        s+=h;
    }
    let extent=min(b.y,end)-b.x;
    if(extent>0.0){
        let ds=extent/69.0;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<69;i++){
            let p=o+d*(b.x+(f32(i)+0.5)*ds);
            let n=fbm3(p*vec3f(6.141,1.17,3.133)+vec3f(0,7.143*time,0));
            let v=abs(p.z-0.217*sin(3.13*p.x+1.613*time)-0.141*n);
            let water=1.0-smoothstep(0.17,0.349,v+0.414*(n-0.5));
            let dense=water*(1.0-smoothstep(1.717,2.183,abs(p.x)))*(1.0-smoothstep(4.173,5.312,p.y));
            let a=1.0-exp(-ds*dense*3.427);
            let foam=smoothstep(0.417,0.791,n+0.317*exp(-2.31*p.y));
            let hue=mix(vec3f(0.029,0.497,0.611),vec3f(0.799,0.993,1.0),foam);
            sum+=hue*trans*a;
            trans*=1.0-a;
        }
        col=col*trans+sum;
    }
    for(var i=0;i<163;i++){
        let k=f32(i);
        let age=fract(time*0.911+k*0.618034);
        let x=4.27*(hash21(vec2f(k,13.17))-0.5);
        let y=age*(1.0-age)*(1.361+3.541*hash21(vec2f(k,6.41)));
        let p=vec3f(x,y,(0.41+1.63*age)*sin(13.714*k));
        let r=fxRay(p-o,d);
        if(r<0.481 && dot(p-o,d)<end){
            col+=vec3f(0.437,0.864,1.0)*sin(age*3.14159)*fxGlow(r,0.031);
        }
    }
    for(var i=0;i<81;i++){
        let k=f32(i);
        let u=fract(0.213*time+0.618034*k);
        let p=vec3f(6.871*(hash21(vec2f(k,1.231))-0.5),6.741*(1.0-u),1.11+0.436*sin(k*14.17+time));
        let delta=p-o;
        let r=fxRay(delta,d);
        if(r<0.591 && dot(delta,d)<end){
            col+=vec3f(0.497,0.873,1.0)*sin(3.14159*u)*select(fxGlow(r,0.023),fxStar(delta,d,0.027),i%9==0);
        }
    }
    return col;
}
