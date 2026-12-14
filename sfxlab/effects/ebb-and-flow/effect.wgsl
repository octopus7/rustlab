fn current(p:vec3f,t:f32)->vec2f {
    let r=length(p.xy);
    let a=atan2(p.y,p.x+0.00001);
    let dx=p.x;
    let top=length(p.xy-vec2f(0,1.237))-1.237;
    let bottom=length(p.xy+vec2f(0,1.237))-1.237;
    let divide=max(min(dx,top),-bottom);
    let h=0.221+0.051*sin(3.0*a-2.41*t)+0.237*exp(-abs(divide));
    let body=max(max(r-2.473,0.127-abs(divide)),abs(p.z)-h);
    let pearl=length(vec3f(p.x,abs(p.y)-1.237,p.z))-0.674;
    let hole=length(vec2f(p.x,abs(p.y)-1.237))-0.674;
    var m=vec2f(max(body,-hole),select(1.0,2.0,divide>0.0));
    if(pearl<m.x){m=vec2f(pearl,select(3.0,4.0,p.y>0.0));}
    return vec2f(m.x*0.681,m.y);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.741+0.471*cos(1.49*time);
    let xz=fxRotate(yaw)*ro.xz*10.674;
    let ray=fxRotate(yaw)*rd.xz;
    let spin=time*0.987;
    let o=vec3f(fxRotate(spin)*vec2f(xz.x,ro.y*10.674-3.441),xz.y);
    let d=vec3f(fxRotate(spin)*vec2f(ray.x,rd.y),ray.y);
    var col=fxFloor(ro*10.674,rd,vec3f(0.033,0.141,0.297),2.681);
    let b=boxRange(o,d,vec3f(-2.71,-2.71,-0.817),vec3f(2.71,2.71,0.817));
    var s=b.x;
    var end=99.0;
    for(var i=0;i<117 && s<b.y;i++){
        let p=o+d*s;
        let m=current(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*current(p+e.xyy,time).x+e.yxy*current(p+e.yxy,time).x+
                e.yyx*current(p+e.yyx,time).x+e.xxx*current(p+e.xxx,time).x);
            let r=reflect(d,n);
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),1.761);
            let key=max(0.0,dot(n,normalize(vec3f(-0.671,0.511,0.419))));
            let glint=pow(max(0.0,dot(r,normalize(vec3f(0.416,0.711,0.659)))),21.0);
            let f=fbm3(p*2.473+vec3f(time*0.273,0.617*time,0));
            let lace=exp(-29.0*abs(f-0.573));
            let night=vec3f(0.019,0.073,0.281)+vec3f(0.043,0.379,0.621)*(f+0.653*lace);
            let day=vec3f(0.437,0.681,0.771)*(0.693+0.376*key)+vec3f(0.361,0.374,0.413)*(0.631*f+0.43*lace);
            col=select(night,day,m.y==1.0 || m.y==3.0);
            if(m.y>2.5){col=select(vec3f(0.817,0.944,1.0),vec3f(0.011,0.093,0.331),m.y==4.0)*(0.57+0.481*key);}
            col+=vec3f(0.467,0.781,1.0)*(rim+glint+0.471*exp(-21.0*abs(r.y-0.183)));
            break;
        }
        s+=m.x;
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        var prev=vec3f(0);
        var nearest=vec2f(99,0);
        for(var i=0;i<=57;i++){
            let u=f32(i)/57.0;
            let a=3.571*u+time*1.683+3.14159*f32(j);
            let p=vec3f(fxPolar(a)*(2.807+0.461*u),side*0.741*sin(u*5.71-time));
            let m=fxTrail(o,d,prev,p);
            if(i>0 && m.x<nearest.x && m.z<end){nearest=vec2f(m.x,u);}
            prev=p;
        }
        let hue=select(vec3f(0.076,0.617,1.0),vec3f(0.861,0.957,1.0),j==1);
        col+=hue*fxGlow(nearest.x,0.023+0.059*nearest.y)*nearest.y;
    }
    for(var i=0;i<113;i++){
        let k=f32(i);
        let u=fract(time*0.376+0.618034*k);
        let a=5.371*k+1.814*time;
        let q=fxPolar(a)*(2.617+0.914*u);
        let delta=vec3f(q,0.581*sin(2.0*a+k))-o;
        let r=fxRay(delta,d);
        if(r<0.63 && dot(delta,d)<end){
            let flash=select(fxGlow(r,0.021),fxStar(delta,d,0.027),i%9==0);
            col+=vec3f(0.471,0.846,1.0)*flash*sin(3.14159*u);
        }
    }
    return col;
}
