fn lunarPoint(t:f32)->vec3f {
    let q=fxPolar(t*0.97)*0.346;
    return vec3f(q.x,0.088*sin(t*0.97+0.72),q.y);
}
fn terrain(n:vec3f,sea:f32,t:f32,sun:vec3f,rd:vec3f)->vec3f {
    let q=fxRotate(0.57*t)*n.xz;
    let landPos=vec3f(q.x,n.y,q.y);
    let r=fbm3(landPos*3.7+vec3f(2,19,4));
    let shelf=fbm3(landPos*12.1+vec3f(3.4));
    let ridge=fbm3(landPos*47.0);
    let altitude=r+0.38*shelf+0.13*ridge-0.754;
    let day=dot(n,sun);
    let lit=smoothstep(-0.21,0.34,day);
    let refl=pow(max(0.0,dot(reflect(rd,n),sun)),74.0);
    let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),3.2);
    let shoreline=smoothstep(-0.072,0.003,altitude);
    let shallow=mix(vec3f(0.027,0.105,0.43),vec3f(0.03,0.82,0.78),shoreline);
    let land=mix(vec3f(0.76,0.68,0.32),vec3f(0.067,0.42,0.17),smoothstep(0.012,0.083,altitude));
    let stone=mix(land,vec3f(0.56,0.38,0.26),smoothstep(0.111,0.20,altitude));
    let minerals=stone*(0.55+0.83*ridge);
    let ocean=shallow+refl*vec3f(1.0,0.96,0.81);
    var world=mix(ocean,minerals,smoothstep(-0.004,0.006,altitude));
    let poles=smoothstep(0.90,0.98,abs(n.y)+0.13*(shelf-0.53)+0.67*max(altitude,0.0));
    world=mix(world,vec3f(0.88,0.96,1.0),poles);
    let lights=pow(smoothstep(0.39,0.93,noise3(landPos*116.0)),4.0);
    let night=vec3f(1.0,0.52,0.08)*lights*exp(-29.0*abs(altitude-0.043))*0.86;
    world=world*(0.14+0.87*lit)*(0.7+0.4*max(day,0.0))+night*(1.0-lit);
    let vapor=fxRotate(0.78*t+0.21*sin(11.0*n.y+0.71*t))*n.xz;
    let cloudPos=vec3f(vapor.x,n.y*1.8,vapor.y);
    let cloud=smoothstep(0.54,0.716,fbm3(cloudPos*6.2)+0.13*noise3(cloudPos*44.0)-0.019);
    world=mix(world,vec3f(0.85,0.92,1.0)*(0.26+0.78*lit),cloud*0.87);
    let fissure=abs(altitude+0.066*(ridge-0.5)+0.018*sin(1.31*t));
    let furnace=vec3f(1.0,0.18,0.011)*(0.074+fxGlow(fissure,0.021))
                +vec3f(0.083,0.042,0.070)*shelf + vec3f(0.99,0.55,0.08)*exp(-fissure*112.0);
    let edge=sea+landPos.y+0.21*(shelf-0.5);
    let transition=fxGlow(edge,0.034)*vec3f(0.86,0.82,0.37);
    let c=mix(furnace,world,smoothstep(-0.08,0.09,edge));
    let sky=mix(vec3f(1.0,0.12,0.02),vec3f(0.13,0.54,1.0),smoothstep(-0.16,0.16,edge));
    return c+sky*(0.11+0.96*rim)+transition;
}

fn worldRay(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let o=ro-fxCenter;
    let sea=1.36*sin(0.81*time-1.42);
    let sun=normalize(vec3f(-0.74,0.44,0.49));
    let moon=lunarPoint(time);
    let sphere=fxBall(o,rd,0.243);
    let satellite=fxBall(o-moon,rd,0.043);
    let k=fxRay(o,rd);
    let gold=vec3f(1.0,0.63,0.20);
    let blue=vec3f(0.20,0.49,1.0);
    let horizon=normalize(o+rd*dot(-o,rd)+vec3f(0.00001));
    let albedo=mix(vec3f(0.86,0.14,0.01),blue,smoothstep(-0.16,0.17,sea+horizon.y));
    var col=studio(rd)+albedo*0.071*exp(-6.0*k);
    var limit=100.0;
    if sphere.x<sphere.y {
        limit=sphere.x;
        let n=normalize(o+sphere.x*rd);
        col=terrain(n,sea,time,sun,rd);
        let polar=dot(n,normalize(moon));
        col*=1.0-0.34*smoothstep(0.968,0.996,polar);
    } else {
        col+=albedo*(0.5*exp(-44.0*abs(k-0.243))+0.24*exp(-16.0*abs(k-0.243)));
    }
    if satellite.x<satellite.y && satellite.x<limit {
        limit=satellite.x;
        let n=normalize(o+rd*limit-moon);
        let m=fbm3(n*3.0+vec3f(18));
        col=vec3f(0.98,0.79,0.61)*(0.16+0.99*max(0.0,dot(n,sun)))*(0.23+1.10*m);
        col+=blue*pow(1.0-clamp(-dot(n,rd),0.0,1.0),3.0)*0.71;
    }
    var prev=moon;
    for(var j=1;j<=84;j++){
        let f=f32(j)/84.0;
        let pt=lunarPoint(time-f*fxTau/0.97);
        let s=fxTrail(o,rd,prev,pt);
        if s.z<limit {
            col+=gold*(0.22+0.81*exp(-f*8.1))*fxGlow(s.x,0.0014);
            if j%7==0 {col+=gold*fxStar(pt-o,rd,0.0023);}
        }
        prev=pt;
    }
    for(var j=0;j<73;j++){
        let f=f32(j);
        let radial=0.32+0.138*hash21(vec2f(f,3.2));
        let u=fxPolar(f*2.4+0.023*time);
        let p=vec3f(u.x,u.y,0.54*sin(f*4.1))*radial;
        if dot(p-o,rd)<limit {
            col+=vec3f(0.68,0.89,1.0)*fxStar(p-o,rd,0.0018)*(0.52+0.35*sin(f+time*1.6));
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let delta=0.21*(dpdx(rd)+dpdy(rd));
    return 0.5*(worldRay(ro,normalize(rd-delta),time)+worldRay(ro,normalize(rd+delta),time));
}
