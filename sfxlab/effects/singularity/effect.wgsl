// Integrate a refracted ray through a central potential in world space.
// The broken annulus at the back becomes visible above and below the void.
fn accretion(p: vec3f, d: vec3f, t: f32) -> vec3f {
    let r=max(0.01,length(p.xz));
    let a=atan2(p.z,p.x);
    let q=fxRotate(-t*0.56 - 0.44/(r+0.09)) * p.xz;
    let density=fbm3(vec3f(q*26.0,12.9+t*0.64));
    let lane=sin(255.0*r + 7.4*density + 4.0*a + t*3.0);
    let wisps=fbm3(vec3f(q*58.0,5.1+t*0.3));
    let light=(0.13+1.64*density*density+0.34*wisps*wisps)*(0.85+0.23*lane);
    let forward=0.67+0.49*dot(d.xz,normalize(vec2f(-p.z,p.x)));
    let hot=1.0-smoothstep(0.129,0.34,r);
    let tint=mix(vec3f(0.40,0.095,0.98),vec3f(1.0,0.41,0.07),hot);
    return light*forward*(tint+vec3f(1.0,0.89,0.55)*pow(hot,4.0));
}

fn cosmos(rd: vec3f, t: f32) -> vec3f {
    let field=fbm3(rd*4.6+vec3f(17.0,2.0,1.7));
    var col=studio(rd)+vec3f(0.17,0.08,0.38)*pow(field,3.0);
    for(var i=0;i<2;i++){
        let pos=rd*(60.0+f32(i)*85.0);
        let cell=floor(pos);
        let seed=hash21(cell.xy+cell.z*3.7);
        let offset=fract(pos)-0.2-0.6*vec3f(hash21(cell.yz),hash21(cell.zx),hash21(cell.xy));
        let energy=exp(-dot(offset,offset)*56.0)*smoothstep(0.68,1.0,seed);
        col+=vec3f(0.61,0.72,1.0)*energy*(0.8+0.2*sin(seed*31.0+t*2.0));
    }
    return col;
}

fn lens(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tilt=fxRotate(0.31+0.18*sin(time*0.43));
    let position=ro-fxCenter;
    let origin=vec3f(tilt*position.xy, position.z);
    let dir=vec3f(tilt*rd.xy,rd.z);
    let reach=fxBall(origin,dir,0.71);
    if reach.x>reach.y {return cosmos(dir,time);}
    var p=origin+dir*reach.x;
    var d=dir;
    var color=vec3f(0);
    var throughput=1.0;
    var closest=1.0;
    for(var i=0;i<126;i++) {
        let r=length(p);
        closest=min(closest,r);
        if r<0.088 {throughput=0.0; break;}
        if r>0.708 && dot(p,d)>0.0 {break;}
        let ds=clamp(0.20*(r-0.069),0.005,0.042);
        let bend=0.050/(r*r*r) * (1.0-smoothstep(0.51,0.71,r));
        d=normalize(d - ds*bend*p);
        let prev=p;
        p+=d*ds;
        if prev.y*p.y<=0.0 && abs(d.y)>1e-6 {
            let pt=prev-d*prev.y/d.y;
            let dist=length(pt.xz);
            let alpha=smoothstep(0.104,0.122,dist)*(1.0-smoothstep(0.26,0.400,dist))*smoothstep(0.01,0.082,abs(d.y));
            color+=throughput*accretion(pt,d,time)*alpha*1.83;
            throughput*=1.0-0.74*alpha;
        }
        let disc=exp(-62.0*abs((p.y+prev.y)*0.5))*(1.0-smoothstep(0.19,0.42,r))*smoothstep(0.09,0.14,r);
        if disc>0.005 && abs(d.y)<0.115 {
            color+=throughput*accretion(p,d,time)*disc*ds*10.0*(1.0-smoothstep(0.02,0.115,abs(d.y)));
        }
        color+=throughput*vec3f(1.0,0.29,0.09)*disc*ds*3.8;
    }
    color+=throughput*cosmos(d,time);
    color+=vec3f(0.87,0.39,0.11)*fxGlow(closest-0.095,0.003)*smoothstep(0.088,0.093,closest);
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let v=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(lens(ro,normalize(rd+v),time)+lens(ro,normalize(rd-v),time));
}
