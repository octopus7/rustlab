// Height field with a recessed crater. Channels share the same winding
// coordinates as the hot surface material so the flow stays within the cuts.
fn volcano(q: vec2f) -> vec3f {
    let r=length(q);
    let warp=fbm3(vec3f(q*17.0,2.44));
    let a=atan2(q.y,q.x);
    let radius=r+(warp-0.5)*0.036+0.018*sin(5.0*a+r*11.0);
    let valley=abs(sin(a*4.0+warp*1.58+3.5*r+0.45*sin(a*8.0)));
    let flow=1.0-smoothstep(0.064,0.21+warp*0.14,valley);
    let slope=0.212-0.71*(radius-0.12)+0.093*(warp-0.5);
    let height=slope-0.019*flow*smoothstep(0.08,0.15,r);
    let inside=0.189+0.048*smoothstep(0.066,0.117,radius)+0.006*warp;
    return vec3f(min(height,inside),flow,warp);
}

fn floorRay(ro: vec3f,rd: vec3f, time: f32) -> vec4f {
    let ember=vec3f(1.0,0.106,0.004);
    let glow=vec3f(1.0,0.81,0.09);
    let bounds=boxRange(ro,rd,vec3f(-0.48,0.0,-0.48),vec3f(0.48,0.26,0.48));
    var u=bounds.x;
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var bg=fxFloor(ro,rd,vec3f(0.101,0.021,0.015),0.40);
    for(var i=0;i<125 && u<bounds.y;i++){
        let p=ro+u*rd;
        let terrain=volcano(p.xz);
        let height=p.y-terrain.x;
        if height<0.00062 {
            let delta=vec2f(0.0027,0.0);
            let slope=vec2f(volcano(p.xz+delta).x-volcano(p.xz-delta).x,
                            volcano(p.xz+delta.yx).x-volcano(p.xz-delta.yx).x);
            let n=normalize(vec3f(-slope.x,0.0054,-slope.y));
            let l=max(0.0,dot(n,normalize(vec3f(0.66,0.6,0.28))));
            let r=length(p.xz);
            let grain=fbm3(p*96.0);
            let soot=mix(vec3f(0.076,0.041,0.052),vec3f(0.21,0.212,0.22),grain)*(0.31+0.71*l);
            let core=smoothstep(0.079,0.117,r);
            let flux=fbm3(p*vec3f(51.0,38.0,48.0)+vec3f(0,time*2.1,0));
            let rupture=terrain.y*core*(0.3+0.7*smoothstep(0.0,0.08,p.y));
            let channel=mix(1.0,rupture,core);
            let pulse=0.5+0.5*sin(36.0*r-4.5*time+8.0*flux);
            let lavaLine=pow(channel,7.0)*pow(0.5+0.5*sin(64.0*r-time*4.2+4.0*flux),4.0);
            let tint=mix(ember,glow,clamp(0.34*pulse+0.62*flux+0.34*lavaLine-0.25*core,0.0,1.0));
            let cracks=1.0-smoothstep(0.01,0.034,abs(grain-0.522));
            let rim=(0.08+0.19*cracks)*(1.0-smoothstep(0.086,0.25,r));
            let outColor=soot+1.39*tint*channel+ember*(rim+0.19*sqrt(channel));
            return vec4f(mix(bg,outColor,smoothstep(0.0,0.008,p.y)),u);
        }
        u+=height*0.34;
    }
    return vec4f(bg,select(8.0,plane,plane>0));
}

fn arc(seed: f32, age: f32, drift: f32) -> vec3f {
    let yaw=2.39996*seed+0.26*drift;
    let spread=0.14+0.099*hash21(vec2f(seed,0.13));
    let speed=0.84+1.01*hash21(vec2f(seed,7.51));
    let q=fxPolar(yaw)*(0.023+spread*age) + vec2f(0.022*age*age,0);
    let y=0.194+speed*age*(1.0-age)-0.074*age;
    return vec3f(q.x,y,q.y);
}

fn ventRay(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let terrain=floorRay(ro,rd,time);
    let o=ro-vec3f(0,0.19,0);
    let blaze=vec3f(1.0,0.12,0.015);
    let hot=vec3f(1,0.68,0.093);
    var col=terrain.rgb;
    let plume=boxRange(o,rd,vec3f(-0.22,0,-0.22),vec3f(0.36,0.60,0.22));
    let ds=(min(plume.y,terrain.w)-plume.x)/53.0;
    if ds>0.0 {
        var mass=vec3f(0);
        var trans=1.0;
        for(var i=0;i<53;i++){
            let p=o+rd*(plume.x+(f32(i)+0.5)*ds);
            let h=p.y/0.58;
            let center=vec2f(h*h*0.16+0.025*sin(7.1*h-time*2.47),0.03*cos(8.0*h-time*1.74));
            let r=length(p.xz-center);
            let cloud=fbm3(vec3f(p.x,p.y-0.41*time,p.z)*14.0);
            let density=0.061+0.083*h-r+(cloud-0.5)*0.18;
            let extinction=smoothstep(-0.038,0.055,density)*(1.0-smoothstep(0.52,1.0,h));
            let emission=(1.0-smoothstep(0.1,0.48,h+0.34*(0.5-cloud)));
            let tint=mix(vec3f(0.32,0.255,0.265)*cloud*1.58,blaze+hot*cloud,emission);
            let opacity=1.0-exp(-extinction*ds*10.4);
            mass+=trans*opacity*tint;
            trans*=1.0-opacity;
        }
        col=mass+trans*col;
    }
    for(var j=0;j<105;j++){
        let id=f32(j);
        let seed=hash21(vec2f(id,11.3));
        let phase=fract(time*(0.68+seed*0.66)+id*0.618034);
        let a=arc(id,phase,time);
        let b=arc(id,max(0.0,phase-0.025-0.039*seed),time);
        let trail=fxTrail(ro,rd,a,b);
        if trail.z>=terrain.w || trail.x>0.052 {continue;}
        let width=(0.0016+0.005*seed)*(1.1-0.51*phase);
        let light=mix(hot,blaze,phase);
        let shape=fxGlow(trail.x,width)*(1.0-0.65*trail.y);
        let intensity=1.0-smoothstep(0.65,1.0,phase);
        col+=light*shape*intensity*(1.0-smoothstep(0.02,0.052,trail.x));
    }
    let delta=vec3f(0.0,0.245,0.0)-ro;
    col+=blaze*0.26*exp(-39.0*pow(fxRay(delta,rd),2.0));
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (ventRay(ro, normalize(rd + offset), time)
                + ventRay(ro, normalize(rd - offset), time));
}
