fn leaflet(q:vec2f,t:f32)->vec2f {
    let u=clamp((q.y+0.212)/0.481,0.0,1.0);
    let width=0.193*pow(max(0.00001,sin(3.14159*u)),0.71)*(1.34-0.73*u);
    let z=0.039*sin(4.1*u)-0.364*abs(q.x)+0.016*sin(4.67*t+q.x*19.2)*u;
    return vec2f(width,z);
}
fn scorch(p:vec3f,t:f32)->vec3f {
    let v=leaflet(p.xy,t);
    let vein=p.y-0.69*abs(p.x);
    let serrate=0.007*cos(139.0*vein);
    let rib=length(vec2f(p.x,p.z-v.y-0.006))-max(0.0024,0.008-0.02*p.y);
    let trunk=fxRod(p,vec3f(0,-0.212,0),vec3f(0.043,-0.302,-0.091))-0.009;
    var m=vec3f(min(trunk,max(rib,max(-p.y-0.223,p.y-0.268))),1,0);
    let sheet=max(max(abs(p.x)-v.x-serrate,abs(p.z-v.y)-0.006),max(-0.212-p.y,p.y-0.269));
    let fray=fbm3(vec3f(p.xy*23.1,0.157*t));
    let pulse=0.212*cos(t*1.737)+0.048;
    let rot=pulse-p.y+0.173*(fray-0.49);
    let hole=0.087*(fray-0.54)-0.039*smoothstep(0.029,0.227,rot);
    let capillary=abs(sin(127.1*(p.y+0.28*abs(p.x))));
    let filaments=min(0.0013-0.019*capillary,0.009-0.046*abs(sin(69.5*vein)));
    let fibers=max(filaments,max(0.0048-abs(sin(69.5*vein))*0.041,0.0032-abs(abs(p.x)-v.x-serrate)));
    let fleck=max(max(hole,0.021-rot),fibers);
    let d=max(sheet,-fleck);
    if d<m.x {m=vec3f(d,2,rot);}
    return m;
}
fn fade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let violet=vec3f(0.717,0.139,1.0);
    let green=vec3f(0.29,0.857,0.232);
    let white=vec3f(0.931,0.832,1);
    let center=vec3f(0,0.363+0.017*cos(t*2.51),0);
    let roll=fxRotate(0.35*sin(t*1.819));
    let yaw=fxRotate(0.663*sin(t*1.471));
    let p=vec3f(yaw*(ro-center).xz,ro.y-center.y).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let start=vec3f(roll*p.xy,p.z);
    let dir=vec3f(roll*d.xy,d.z);
    let span=boxRange(start,dir,vec3f(-0.241,-0.323,-0.161),vec3f(0.241,0.281,0.073));
    var z=span.x;
    var stop=5.0;
    var color=fxFloor(ro,rd,violet*0.17,0.307);
    for(var i=0;i<145 && z<span.y;i++){
        let q=start+dir*z;
        let m=scorch(q,t);
        if m.x<0.00053 {
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*scorch(q+e.xyy,t).x+e.yyx*scorch(q+e.yyx,t).x+
                            e.yxy*scorch(q+e.yxy,t).x+e.xxx*scorch(q+e.xxx,t).x);
            let light=0.54+0.41*abs(dot(n,normalize(vec3f(-0.67,0.64,0.54))));
            let vein=q.y-0.69*abs(q.x);
            let rib=pow(max(0.0,cos(139.0*vein)),9.0);
            let tissue=fbm3(q*76.0);
            let ash=vec3f(0.431,0.097,0.713)*(0.47+tissue);
            let leaf=green*(0.47+0.61*tissue+0.34*rib)*light;
            color=mix(leaf,ash,smoothstep(-0.032,0.023,m.z));
            color+=violet*fxGlow(m.z,0.0096)*0.81+white*fxGlow(m.z,0.0019);
            color+=violet*0.48*pow(clamp(1.0+dot(dir,n),0.0,1.0),2.35);
            if m.y==1.0 {
                color=mix(green,vec3f(0.476,0.039,0.96),smoothstep(0.01,0.054,0.212*cos(t*1.737)+0.048-q.y))*light;
            }
            stop=z;
            break;
        }
        z+=0.49*m.x;
    }
    for(var j=0;j<147;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,53.98));
        let age=fract(t*0.723+0.618034*f);
        let born=t-age/0.723;
        let y=clamp(0.212*cos(born*1.737)+0.048+0.091*(seed-0.5),-0.203,0.263);
        let width=leaflet(vec2f(0,y),born).x;
        let x=width*sin(2.53*f);
        let origin=vec3f(x,y,leaflet(vec2f(x,y),born).y);
        let air=fxPolar(2.39996*f+2.78*age);
        let reach=age*(0.098+0.127*seed);
        let q=origin+vec3f(air*reach,age*(0.198-0.879*y)+0.033*sin(7.2*age)).xzy;
        let away=q-start;
        if dot(away,dir)>stop {continue;}
        let light=mix(green,violet,smoothstep(-0.49,0.37,-sin(born*1.737)));
        let power=smoothstep(0.0,0.119,age)*(1.0-smoothstep(0.53,0.96,age));
        color+=light*power*fxGlow(fxRay(away,dir),0.0019+0.0021*seed);
        if j%11==0 {color+=light*power*fxStar(away,dir,0.0037);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(fade(ro,normalize(rd+dx),t)+fade(ro,normalize(rd-dx),t));
}
