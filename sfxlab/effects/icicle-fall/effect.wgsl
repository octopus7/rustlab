// Clip the camera ray against a hexagonal pyramid with a short bevel at
// its crown. The exit depth controls the blue absorption through the ice.
fn shard(o:vec3f,d:vec3f,h:f32,w:f32,t:f32)->vec4f {
    var near=0.0;
    var far=99.0;
    var n=vec3f(0);
    for(var j=0;j<12;j++){
        let q=fxPolar(1.047198*f32(j)+t);
        let bevel=j>=6;
        let normal=vec3f(q.x,select(-w/h,1.171,bevel),q.y);
        let plane=select(0.0,1.171*h+w,bevel);
        let denom=dot(normal,d);
        let s=(plane-dot(normal,o))/select(denom,1e-7,abs(denom)<1e-7);
        if(denom<0.0 && s>near){near=s;n=normalize(normal);}
        if(denom>=0.0){far=min(far,s);}
    }
    if(near>far){return vec4f(0,0,0,100);}
    let p=o+near*d;
    let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.143);
    let key=max(0.0,dot(n,normalize(vec3f(-0.71,0.421,0.514))));
    let scratch=exp(-47.0*abs(fbm3(p*vec3f(8.9,2.73,8.9))-0.612));
    let glass=exp(-2.981*(far-near));
    let ice=mix(vec3f(0.071,0.196,0.588),vec3f(0.267,0.831,0.991),key);
    let cold=vec3f(0.573,0.927,1.0)*(0.673*glass+0.621*rim+0.343*scratch);
    return vec4f(ice+cold,near);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.697*ro;
    var col=fxFloor(o,rd,vec3f(0.066,0.123,0.338),3.416);
    var end=100.0;
    var floorP=vec2f(50);
    if(rd.y< -0.0001){
        end=-o.y/rd.y;
        floorP=o.xz+rd.xz*end;
        let crack=exp(-42.0*abs(fbm(floorP*2.51)-0.481));
        col+=vec3f(0.077,0.447,0.843)*crack*exp(-0.113*dot(floorP,floorP));
    }
    let y=6.221+0.173*sin(time*2.71);
    let top=fxPlane(o,rd,vec3f(0,1,0.227),y);
    if(top>0.0){
        let p=o.xz+rd.xz*top;
        let r=length(p);
        let q=fxFold(fxRotate(0.271*time)*p,12.0);
        let marks=abs(abs(q.x-2.811)+1.371*abs(q.y)-0.253);
        let orbit=fxGlow(r-3.171,0.029)+0.71*fxGlow(r-2.531,0.031);
        let lattice=fxGlow(abs(q.y)-0.491*abs(q.x-2.231),0.023)*(1.0-smoothstep(2.1,2.61,r));
        col+=vec3f(0.423,0.297,0.901)*orbit+vec3f(0.311,0.786,1.0)*(0.517*lattice+fxGlow(marks,0.032));
    }
    var glow=vec3f(0);
    for(var i=0;i<9;i++){
        let k=f32(i);
        let u=fract(time*0.479+0.618034*k);
        let p=fxPolar(k*1.396263-0.311)*(1.147+1.387*abs(sin(k*2.029+0.981)));
        let release=clamp((u-0.324)/0.376,0.0,1.0);
        let impact=clamp((u-0.7)/0.3,0.0,1.0);
        let grow=smoothstep(0.0,0.29,u)*(1.0-smoothstep(0.13,0.79,impact));
        let h=(1.8+1.17*hash21(vec2f(k,51.37)))*grow;
        let height=(y-0.227*p.y-h)*(1.0-release*release)-0.527*impact;
        let origin=vec3f(p.x,height,p.y);
        let tip=origin+vec3f(0,h,0);
        let m=fxTrail(o,rd,origin,tip);
        let d=length(floorP-p);
        let warning=fxGlow(d-0.793+0.329*release,0.029)+0.33*fxGlow(d-0.167,0.039);
        if(d<1.74 && abs(o.y+rd.y*end)<0.02){
            let ring=fxGlow(d-1.517*sqrt(impact),0.047);
            col+=mix(vec3f(0.951,0.397,0.084),vec3f(0.114,0.774,1.0),release)*(warning+ring)*grow;
        }
        if(m.x<0.61 && h>0.034){
            let hit=shard(o-origin,rd,h,0.364*grow,time*1.21+k);
            if(hit.w<min(end,99.0)){end=hit.w;col=hit.xyz;}
        }
        let streak=fxTrail(o,rd,tip,vec3f(p.x,y-0.227*p.y,p.y));
        if(streak.z<end && streak.x<2.79){
            glow+=vec3f(0.243,0.411,1.0)*fxGlow(streak.x,0.139)*grow*(1.0-streak.y)*(1.0-smoothstep(0.91,2.467,streak.x));
        }
        if(impact>0.0){
            for(var j=0;j<19;j++){
                let z=f32(j);
                let axis=fxPolar(z*2.39996+k);
                let q=p+axis*impact*(1.174+0.739*hash21(vec2f(k,z)));
                let alt=impact*(1.0-impact)*(2.743+3.661*hash21(vec2f(z,7.327)));
                let v=vec3f(q.x,alt,q.y);
                let hit=fxTrail(o,rd,v,v+vec3f(0.13*axis.x,0.314-0.628*impact,0.13*axis.y));
                if(hit.z<end && hit.x<0.41){glow+=vec3f(0.453,0.817,1.0)*fxGlow(hit.x,0.044)*(1.0-impact);}
            }
        }
    }
    for(var i=0;i<79;i++){
        let k=f32(i);
        let u=fract(time*0.452+0.618034*k);
        let q=fxPolar(k*3.14+0.87*k+time*0.31)*(1.73+1.38*sin(13.62*k));
        let p=vec3f(q.x,6.01*(1.0-u),q.y);
        let m=fxTrail(o,rd,p,p+vec3f(0,0.083,0));
        if(m.z<end && m.x<0.413){
            glow+=vec3f(0.22,0.498,0.919)*fxGlow(m.x,0.019)*sin(3.14159*u);
        }
    }
    return col+glow;
}
