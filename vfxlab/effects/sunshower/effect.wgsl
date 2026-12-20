fn cloud(p:vec3f,t:f32)->f32 {
    let q=p-vec3f(-0.437,4.913,0);
    let l=length(q-vec3f(-1.157,-0.287,0.031))-1.127;
    let r=length(q-vec3f(1.161,-0.417,0.032))-1.012;
    let crest=length(q-vec3f(0.141,0.251,0))-1.321;
    let floorD=length((q-vec3f(-0.114,-0.661,0.36))*vec3f(0.631,1.331,0.87))-0.967;
    let n=fbm3(q*2.398+vec3f(-0.61*t,0.157*t,0.277*t));
    return min(min(l,r),min(crest,floorD))+0.697*(n-0.5);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=0.747+0.226*cos(1.741*time);
    let xz=fxRotate(angle)*ro.xz;
    let ray=fxRotate(angle)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.814;
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(o,d,vec3f(0.041,0.184,0.311),3.41);
    var floorP=vec2f(100);
    if(d.y< -0.0001){
        floorP=o.xz-d.xz*o.y/d.y;
        let n=fbm(floorP*4.83+0.31*time);
        let r=length(floorP);
        col+=vec3f(0.043,0.433,0.591)*(0.51+n*0.473)*exp(-0.144*r*r);
    }
    let sun=vec3f(1.773+0.217*cos(time*1.279),5.683+0.217*sin(time*1.438),-0.471);
    let rSun=fxRay(sun-o,d);
    col+=vec3f(1.0,0.571,0.132)*(fxGlow(rSun,0.979)*0.761+0.323*exp(-rSun*0.614));
    let disc=fxBall(o-sun,d,0.951);
    var end=100.0;
    if(disc.x<disc.y){
        end=disc.x;
        col=vec3f(1.0,0.816,0.173)+vec3f(1.0,0.237,0.364)*exp(-1.61*rSun);
    }
    for(var i=0;i<15;i++){
        let a=6.283185*f32(i)/15.0+0.439*time;
        let v=vec3f(cos(a),sin(a),-0.081*cos(a));
        let m=fxTrail(o,d,sun+v*1.081,sun+v*(1.501+0.101*sin(3.21*time+2.14*f32(i))));
        col+=vec3f(1.0,0.658,0.117)*fxGlow(m.x,0.069*(1.0-0.641*m.y))*0.761;
    }
    let bbox=boxRange(o,d,vec3f(-3.171,3.171,-1.847),vec3f(2.361,6.921,1.91));
    let extent=min(end,bbox.y)-bbox.x;
    if(extent>0.0){
        let count=ceil(extent/0.076);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        let light=normalize(vec3f(0.716,0.637,0.176));
        for(var i=0;i<i32(count);i++){
            let s=bbox.x+ds*(f32(i)+0.5);
            let p=o+d*s;
            let h=cloud(p,time);
            if(h<0.229){
                let density=1.0-smoothstep(-0.167,0.229,h);
                let probe=cloud(p+light*0.287,time);
                let brightness=clamp(0.49+1.91*(probe-h),0.0,1.0);
                let tint=mix(vec3f(0.381,0.547,0.817),vec3f(1.0,0.947,0.817),brightness);
                let a=1.0-exp(-ds*density*4.216);
                sum+=tint*a*trans;
                trans*=1.0-a;
                if(trans<0.541){end=min(end,s);}
                if(trans<0.011){break;}
            }
        }
        col=sum+col*trans;
    }
    let colors=array<vec3f,7>(vec3f(0.601,0.141,0.864),vec3f(0.231,0.161,0.842),
        vec3f(0.071,0.417,0.971),vec3f(0.091,0.907,0.571),vec3f(0.949,0.876,0.113),
        vec3f(1.0,0.447,0.057),vec3f(0.894,0.091,0.153));
    for(var j=0;j<7;j++){
        let r=2.439+0.119*f32(j)+0.089*sin(2.311*time);
        var last=vec3f(0);
        var nearest=vec2f(99,0);
        for(var i=0;i<=39;i++){
            let theta=3.14159*f32(i)/39.0;
            let p=vec3f(r*cos(theta),r*0.843*sin(theta),0.371+0.241*sin(theta)-0.071*r*cos(theta));
            let m=fxTrail(o,d,last,p);
            if(i>0 && m.z<end && m.x<nearest.x){nearest=vec2f(m.x,mix(last.y,p.y,m.y));}
            last=p;
        }
        let fade=smoothstep(0.0,0.419,nearest.y);
        let band=exp(-nearest.x*nearest.x*151.0)+0.123*exp(-nearest.x*nearest.x*29.0);
        col+=colors[j]*0.599*fade*band;
    }
    for(var i=0;i<157;i++){
        let k=f32(i);
        let u=fract(time*(0.917+0.374*hash21(vec2f(k,5.31)))+0.618034*k);
        let base=fxPolar(5.173*k)*sqrt(hash21(vec2f(k,71.41)))*vec2f(2.16,1.01);
        let p=vec3f(base.x-0.51+0.31*u,4.418*(1.0-u*u),base.y);
        let m=fxTrail(o,d,p,p+vec3f(-0.017,0.317,0));
        if(m.z<end && m.x<0.211){
            col+=vec3f(0.317,0.733,1.0)*fxGlow(m.x,0.014)*(1.0-m.y)*0.813;
        }
        let phase=u;
        let gap=length(floorP-base-vec2f(-0.21,0));
        if(gap<0.61){
            col+=vec3f(0.089,0.438,0.614)*fxGlow(gap-0.391*phase,0.018)*(1.0-phase);
        }
    }
    return col;
}
