fn alloy(p:vec3f,t:f32)->vec3f{
    let phase=fract(0.193*t+0.284)*3.0;
    let stage=floor(phase);
    let u=smoothstep(0.059,0.944,fract(phase));
    let pulse=sin(3.14159*u);
    let q=fxRotate(0.43*p.y*pulse+0.26*sin(t))*p.xz;
    let v=vec3f(q.x,p.y,q.y);
    let cube=fxBox(v,vec3f(0.151))-0.036;
    let globe=length(v)-0.235;
    let ring=length(vec2f(length(v.xz)-0.192,v.y))-0.091;
    let a=select(select(cube,globe,stage>0.5),ring,stage>1.5);
    let b=select(select(globe,ring,stage>0.5),cube,stage>1.5);
    let waves=noise3(p*12.0+vec3f(0,t*1.12,0))-0.5;
    let field=mix(a,b,u)-0.052*pulse*(0.38+0.49*waves);
    return vec3f(field*0.67,pulse,waves);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let center=fxCenter+vec3f(0,0.045+0.038*sin(time*2.71),0);
    let yaw=fxRotate(0.73*time-1.1);
    let tilt=fxRotate(-0.71-0.31*sin(time*1.28-1.09));
    let v=yaw*ro.xz;
    let w=yaw*rd.xz;
    let o=vec3f(v.x,tilt*vec2f(ro.y-center.y,v.y));
    let d=vec3f(w.x,tilt*vec2f(rd.y,w.y));
    let copper=vec3f(1.0,0.426,0.063);
    let silver=vec3f(0.61,0.759,0.861);
    var col=fxFloor(ro,rd,vec3f(0.094,0.119,0.172),0.318);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=(ro+rd*floorT).xz;
        let radius=length(q);
        let haze=fxGlow(radius-0.184-0.041*sin(time*3.1),0.0036);
        let interference=fxGlow(abs(fract(radius*21.0-time*0.71)-0.5),0.067);
        col+=copper*haze*0.51+silver*interference*exp(-radius*7.1)*0.37;
    }
    let span=fxBall(o,d,0.352);
    var depth=9.0;
    var t=span.x;
    var gleam=0.0;
    for(var i=0;i<107 && t<span.y;i++){
        let p=o+t*d;
        let h=alloy(p,time);
        if h.x<0.00042 {
            depth=t;
            let e=vec2f(0.0047,-0.0047);
            let n=normalize(e.xyy*alloy(p+e.xyy,time).x+e.yxy*alloy(p+e.yxy,time).x
                           +e.xxx*alloy(p+e.xxx,time).x+e.yyx*alloy(p+e.yyx,time).x);
            let r=reflect(d,n);
            let edge=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
            let lower=exp(-9.7*abs(r.y+0.36));
            let window=pow(max(0.0,dot(r,normalize(vec3f(-0.61,0.83,-0.44)))),13.0);
            let panel=exp(-44.0*abs(r.x-0.37))*smoothstep(-0.26,0.41,r.z);
            let strips=exp(-39.0*abs(abs(r.y-0.29)-0.12))*smoothstep(-0.2,0.51,r.x);
            let warm=vec3f(0.911,0.324,0.052);
            let cool=vec3f(0.143,0.43,0.921);
            col=fxBrass(n,d,silver)*0.56+cool*(0.19+0.42*edge)+warm*lower;
            col+=vec3f(0.92,0.96,1)*(window+panel+strips);
            let uv=vec3f(p.x,p.y,p.z)*7.83;
            let grunge=fbm3(uv+vec3f(0.031*time,0,0));
            let joint=abs(grunge-0.52);
            let wire=fxGlow(joint,0.011);
            let heat=sin(11.0*p.y-2.04*time);
            col=mix(col,warm*1.43,smoothstep(0.0,0.93,wire)*(0.51+0.49*h.y));
            col+=copper*wire*(0.39+0.34*heat);
            gleam=h.y;
            break;
        }
        t+=h.x*0.83;
    }
    for(var i=0;i<48;i++){
        let f=f32(i);
        let age=fract(f*0.618+0.347*time);
        let q=fxPolar(f*2.113+age*4.58+hash21(vec2f(f,7.22)))*0.326;
        let bead=vec3f(q.x,0.061*sin(f+time*3.1),q.y);
        let rad=(0.006+0.011*hash21(vec2f(f,2.53)))*sin(3.14159*age);
        let hit=fxBall(o-bead,d,rad);
        if hit.x<hit.y && hit.x<depth {
            depth=hit.x;
            let n=normalize(o+depth*d-bead);
            col=fxBrass(n,d,mix(silver,copper,age))+copper*0.16;
        }
        if dot(bead-o,d)<depth+0.02 {
            col+=copper*fxGlow(fxRay(bead-o,d),0.0022)*(0.61+gleam)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
