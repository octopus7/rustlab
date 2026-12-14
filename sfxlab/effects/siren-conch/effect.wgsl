fn curl(u:f32)->vec3f {
    let f=1.0-u;
    let q=fxPolar(-19.371*u-0.517)*(0.884*pow(f,1.213));
    let h=-0.941+4.183*u-0.542*u*u;
    return vec3f(q.x,h,q.y);
}
fn local(p:vec3f,t:f32)->vec3f {
    let xz=fxRotate(0.074+0.105*sin(t*1.524))*p.xz;
    let y=p.y-3.459-0.197*sin(1.617*t);
    return vec3f(fxRotate(-0.493)*vec2f(xz.x,y),xz.y);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let world=10.571*ro;
    let o=local(world,time);
    let d=normalize(local(world+rd,time)-o);
    var col=fxFloor(world,rd,vec3f(0.067,0.196,0.274),2.743);
    if(rd.y< -0.0001){
        let q=world.xz-rd.xz*world.y/rd.y;
        let r=length(q);
        let ripple=0.5+0.5*cos(13.144*r+4.171*fbm(q*3.641)-6.713*time);
        col+=vec3f(0.093,0.743,0.874)*pow(ripple,6.0)*exp(-0.123*r*r);
    }
    var end=100.0;
    let first=curl(0.0);
    var last=first;
    for(var i=1;i<=108;i++){
        let u=f32(i)/108.0;
        let p=curl(u);
        let m=fxTrail(o,d,last,p);
        let f=u+(m.y-1.0)/108.0;
        let radius=0.071+1.227*pow(1.0-f,1.327);
        if(m.x<radius+0.121){
            let amp=0.073*(1.0-f);
            let flute=0.5+0.5*cos(271.74*f);
            let r=radius+amp*flute;
            let center=mix(last,p,m.y);
            let hit=fxBall(o-center,d,r);
            if(hit.x<hit.y && hit.x<end){
                let v=o+d*hit.x-center;
                let point=center+v;
                let n=normalize(v);
                let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),2.341);
                let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.77,0.51,0.671)))),19.0);
                let pattern=0.5+0.5*cos(13.0*atan2(point.z,point.x+0.00001));
                let stripe=pow(0.5+0.5*sin(17.14*point.y+2.97*sin(23.34*f)),4.0);
                let spot=fbm3(point*6.814);
                let rose=mix(vec3f(0.826,0.231,0.176),vec3f(0.997,0.759,0.461),clamp(0.571*pattern+0.631*spot,0.0,1.0));
                let shell=mix(rose,vec3f(1.0,0.918,0.873),0.673*stripe);
                let light=0.411+0.569*max(0.0,dot(n,normalize(vec3f(-0.613,0.792,0.581))));
                col=shell*light+vec3f(1.0,0.761,0.437)*(0.621*edge+0.721*shine);
                end=hit.x;
            }
        }
        last=p;
    }
    // Hollow mouth facing the listener, with an undulating nacre lip.
    let a=normalize(vec3f(0.639,-0.281,0.724));
    let mouth=first+0.951*a;
    let b=normalize(cross(a,vec3f(0,1,0)));
    let n=normalize(cross(b,a));
    var prevLip=vec3f(0);
    for(var j=0;j<=91;j++){
        let angle=6.283185*f32(j)/91.0;
        let radius=1.028*(1.0+0.067*sin(13.0*angle));
        let p=mouth+a*0.536+radius*(b*cos(angle)+n*1.136*sin(angle));
        let m=fxTrail(o,d,p,prevLip);
        let z=m.z-sqrt(max(0.0,0.010404-m.x*m.x));
        if(j>0 && m.x<0.102 && z<end){
            end=z;
            col=vec3f(1.0,0.718,0.412)*(0.628+0.54*sqrt(max(0.0,1.0-m.x*m.x/0.010404)));
        }
        prevLip=p;
    }
    let plane=fxPlane(o-mouth,d,a,0.553);
    if(plane>0.0 && plane<end){
        let q=o+plane*d-mouth;
        let uv=vec2f(dot(q,b),dot(q,n)*0.88);
        let t=atan2(uv.y,uv.x+0.00001);
        let r=length(uv)/(1.0+0.071*sin(13.0*t));
        if(r<1.084){
            let rim=exp(-18.47*abs(r-1.026));
            let shell=mix(vec3f(0.209,0.017,0.091),vec3f(1.0,0.443,0.362),smoothstep(0.14,1.061,r));
            col=shell+vec3f(1.0,0.864,0.421)*(0.761*rim+0.397*exp(-7.91*r*r));
            end=plane;
        }
    }
    for(var i=0;i<4;i++){
        let u=fract(time*0.736+0.25*f32(i));
        let p=mouth+a*(0.731+1.581*u);
        let s=fxPlane(o-p,d,a,0.0);
        if(s>0.0 && s<end){
            let q=o+s*d-p;
            let r=length(q);
            let ring=fxGlow(r-0.159-1.471*u,0.024);
            col+=vec3f(1.0,0.724,0.246)*ring*(1.0-u)*1.29;
        }
    }
    for(var i=0;i<78;i++){
        let k=f32(i);
        let u=fract(time*0.214+0.618034*k);
        let q=fxPolar(5.71*k+1.57*time)*(1.261+1.33*hash21(vec2f(k,4.83)));
        let delta=vec3f(q.x,5.87*u-2.814,q.y)-o;
        let r=fxRay(delta,d);
        if(r<0.58 && dot(delta,d)<end){
            let light=select(fxGlow(r,0.026),fxStar(delta,d,0.033),i%7==0);
            col+=vec3f(0.714,0.896,1.0)*light*sin(u*3.14159);
        }
    }
    return col;
}
