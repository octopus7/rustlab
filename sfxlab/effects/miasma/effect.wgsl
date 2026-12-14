fn gasHead(p: vec3f,t: f32) -> vec3f {
    let h=vec3f(abs(p.x),p.y,p.z);
    let dome=length(vec3f(h.x,1.13*(h.y-0.034),1.08*h.z))-0.195;
    let zygoma=length(vec3f(h.x-0.108,(h.y+0.062)*1.42,h.z-0.054))-0.061;
    let jaw=max(max(h.x-0.116,abs(h.z-0.076)-0.068),abs(h.y+0.099)-0.045);
    let toothx=(fract(h.x/0.040)-0.5)*0.040;
    let bite=fxBox(vec3f(toothx,h.y+0.148,h.z-0.095),vec3f(0.011,0.030,0.031))-0.003;
    let mandible=fxBox(vec3f(toothx,h.y+0.216+0.014*sin(10.0*t),h.z-0.095),vec3f(0.011,0.017,0.028))-0.003;
    let tooth=max(h.x-0.119,min(bite,mandible));
    let outside=min(min(dome,zygoma),min(jaw,tooth));
    let eye=length(vec3f(h.x-0.084,1.08*(h.y+0.007)-0.41*(h.x-0.084),max(0.0,abs(h.z-0.064)-0.066)))-0.065;
    let nose=max(abs(h.y+0.075)-0.031,max(h.x+0.37*(h.y+0.075)-0.022,abs(h.z-0.061)-0.096));
    return vec3f(max(outside,-min(eye,nose)),eye,nose);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let sway=fxRotate(0.39*sin(time*1.71));
    let center=vec3f(0.0,0.411+0.031*cos(time*2.4),0.0);
    let u=sway*(ro-center).xz;
    let v=sway*rd.xz;
    let o=vec3f(u.x,ro.y-center.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let gas=vec3f(0.37,1.0,0.17);
    let haze=vec3f(0.044,0.69,0.47);
    let back=fxFloor(ro,rd,gas*0.097,0.46);
    let box=boxRange(ro,rd,vec3f(-0.48,0.002,-0.48),vec3f(0.48,0.807,0.48));
    if box.x>=box.y { return back; }
    let count=min(116.0,ceil((box.y-box.x)/0.0085));
    let ds=(box.y-box.x)/count;
    let jitter=hash21(floor(rd.xy*frame.size*2.0));
    var through=1.0;
    var c=vec3f(0);
    for(var i=0;i<i32(count);i++) {
        let depth=box.x+(f32(i)+0.18+jitter*0.64)*ds;
        let p=o+d*depth;
        let y=p.y+center.y;
        let r=length(p.xz);
        if r>0.47 {continue;}
        let flow=vec3f(p.x*7.2,y*5.3-time*2.1,p.z*7.2);
        let curl=vec3f(noise3(flow),noise3(flow.yzx+41.3),noise3(flow.zxy+17.1))-0.5;
        let turbul=fbm3(flow*2.51+curl*1.2);
        let q=p+curl*(0.029+0.047*(0.5+0.5*sin(2.19*time)));
        let skull=gasHead(q,time);
        let soft=0.008+0.004*cos(2.74*time);
        let envelope=1.0-smoothstep(-soft,soft,skull.x+0.041*(turbul-0.5));
        let smoke=smoothstep(0.34,0.75,turbul);
        let infection=pow(0.52+0.48*sin(2.19*time),3.0);
        let density=envelope*(0.59+smoke)*(1.0-0.43*infection);
        let cloud=length(p.xz+curl.xz*(0.31+0.29*y));
        let fall=exp(-max(0.0,cloud-0.097)*9.7);
        let mist=smoke*(fall*(1.0-smoothstep(0.36,0.73,y))*0.58+0.94*exp(-19.0*y));
        let wisp=pow(smoke,2.0)*0.73*exp(-21.0*abs(skull.x))*smoothstep(-0.02,0.023,skull.x);
        let low=(mist+wisp)*(1.0-smoothstep(0.27,0.46,r));
        let edges=exp(-104.0*abs(skull.x));
        let socket=1.0-smoothstep(-0.012,0.008,min(skull.y,skull.z));
        let source=mix(vec3f(0.15,0.35,0.024),gas,smoothstep(0.32,0.73,turbul))
            *(0.58+0.86*smoke+0.40*edges)*(1.0-0.975*socket);
        let rim=vec3f(0.25,0.69,0.51)*edges*(0.37+0.53*smoke);
        let lum=low*6.8+density*15.0+socket*14.0;
        let extinction=exp(-ds*lum);
        let flame=(source + rim)*density*15.0 + haze*low*6.8;
        c+=through*flame*(1.0-extinction)/max(lum,0.001);
        through*=extinction;
        if through<0.007 {break;}
    }
    let eye=vec3f(0.084,-0.007,0.099);
    let eyeDist=min(fxRay(eye-o,d),fxRay(vec3f(-eye.x,eye.yz)-o,d));
    let pulse=0.73+0.19*sin(4.41*time);
    c+=vec3f(1.18,0.52,0.025)*fxGlow(eyeDist,0.012)*pulse*smoothstep(0.0,0.68,-d.z);
    for(var k=0;k<46;k++){
        let f=f32(k);
        let age=fract(f*0.618+time*(0.28+0.11*hash21(vec2f(f,4.1))));
        let pos=fxPolar(f*2.37+age*2.31)*(0.21+0.16*hash21(vec2f(f,1.8)));
        let delta=vec3f(pos.x,age*0.69,pos.y)-ro;
        c+=gas*fxGlow(fxRay(delta,rd),0.002)*sin(3.14159*age)*0.93;
    }
    return c+through*back;
}
