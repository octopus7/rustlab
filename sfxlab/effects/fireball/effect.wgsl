// Follow the spell in flight. The core pitches and slews slightly, while
// the plume samples its earlier trajectory at every position in the wake.
fn flight(t:f32)->vec2f {
    return vec2f(0.322+0.068*sin(t*3.19),0.051*cos(t*3.77));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let tilt=fxRotate(-0.277+0.115*cos(1.94*time));
    let v=tilt*ro.xz;
    let w=tilt*rd.xz;
    let o=vec3f(v.x,ro.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    let core=vec3f(0.19,flight(time));
    let red=vec3f(1.0,0.083,0.006);
    let gold=vec3f(1.0,0.632,0.056);
    let white=vec3f(1.21,1.17,0.683);
    var col=fxFloor(ro,rd,red*0.213,0.383);
    let ground=fxPlane(o,d,vec3f(0,1,0),0);
    if ground>0.0 {
        let q=(o+d*ground).xz;
        let wind=noise3(vec3f((q.x+1.9*time)*8.61,q.y*58.2,1.7));
        col+=red*wind*exp(-abs(q.y)*16.0-q.x*q.x*7.0)*0.47;
    }
    let span=boxRange(o,d,vec3f(-0.467,0.021,-0.331),vec3f(0.431,0.678,0.331));
    let len=span.y-span.x;
    var depth=8.0;
    if len>0.0 {
        let count=ceil(len/0.0049);
        let ds=len/count;
        let jitter=0.38+0.24*hash21(floor(frame.size*rd.xy*2.77));
        var trans=1.0;
        var light=vec3f(0);
        for(var j=0;j<i32(count) && trans>0.002;j++){
            let t=span.x+(f32(j)+jitter)*ds;
            let p=o+d*t;
            let s=core.x-p.x;
            let h=clamp(s/0.651,0.0,1.0);
            let center=flight(time-h*0.49);
            let q=fxRotate(h*4.31-time*2.51)*(p.yz-center);
            let radius=length(q);
            let flow=vec3f((p.x+1.31*time)*6.47,q*16.7);
            let swirl=noise3(flow)-0.5;
            let curl=fbm3(1.93*flow+vec3f(1.61*swirl))-0.5;
            let fine=noise3(flow*4.32+2.11*curl)-0.5;
            let bead=length(p-core);
            let tongue=sin(4.0*atan2(q.y,q.x)+2.19*curl+3.71*h);
            let field=0.128*swirl+0.164*curl+0.063*fine+0.037*tongue;
            let plume=0.123-0.127*h-radius+field*(0.54+0.83*h);
            let surface=0.145-bead+field*0.36;
            let gas=max(surface,min(s+0.019,plume));
            let wind=1.0-smoothstep(0.71,0.989,h);
            let burn=smoothstep(-0.022,0.054,gas)*wind;
            let heat=clamp(0.147-0.22*h+6.33*gas+0.26*swirl+0.471*exp(-bead*bead*48.0),0.0,1.0);
            let ash=smoothstep(0.011,0.193,curl+swirl)*exp(-abs(gas)*29.0)*h*wind;
            let tint=mix(red*1.51,gold*1.48,smoothstep(0.113,0.72,heat));
            let flame=mix(tint,white*1.41,smoothstep(0.649,0.982,heat));
            let density=33.0*burn+12.0*ash;
            let opacity=1.0-exp(-ds*density);
            let emission=33.0*burn*flame+12.0*ash*vec3f(0.311,0.227,0.237);
            light+=trans*opacity*emission/max(0.0001,density);
            trans*=1.0-opacity;
            if trans<0.55 {depth=min(depth,t);}
        }
        col=col*trans+light;
    }
    let halo=fxRay(core-o,d);
    col+=red*exp(-halo*halo*23.0)*0.34;
    col+=white*exp(-halo*halo*179.0)*0.52;
    for(var i=0;i<156;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,1.71));
        let age=fract(f*0.61803+time*(0.87+0.78*seed));
        let arc=f*2.157+age*1.67+time*1.47;
        let r=0.124+age*(0.051+0.111*seed);
        let yz=flight(time-age*0.49)+fxPolar(arc)*r;
        let point=vec3f(0.294-age*0.723,yz);
        let tail=point+vec3f(0.018+0.038*seed,fxPolar(arc-1.57)*0.017);
        let line=fxTrail(o,d,point,tail);
        if line.z<depth && line.x<0.036 {
            let mask=smoothstep(0.0,0.13,age)*(1.0-smoothstep(0.52,0.993,age));
            let glow=fxGlow(line.x,0.0017+0.0016*seed)*(1.0-0.89*line.y);
            col+=mix(red,gold,seed)*glow*mask;
        }
    }
    return col;
}
