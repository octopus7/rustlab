fn wind(y:f32,time:f32)->vec2f{
    let sway=y*(0.102+0.052*sin(y*11.0-time*1.7));
    return vec2f(sin(y*7.41-time*1.64)*sway,0.058*sin(time*1.53-5.6*y));
}
fn funnel(y:f32)->f32{
    return 0.045+0.24*pow(max(0.0,1.44*y),1.55)+0.101*exp(-21.0*y);
}

// A conical wall and a train of helical vortices in cylindrical coordinates.
// Warp the coordinates before sampling the grains, so they travel with the eddies.
fn grit(p:vec3f,time:f32)->vec4f{
    let y=p.y;
    let center=p.xz-wind(y,time);
    let r=length(center);
    let radius=funnel(y);
    if (r>radius+0.157) {return vec4f(0);}
    let speed=3.5*time-y*12.5;
    let turn=vec2f(cos(speed),sin(speed));
    let q=vec3f(dot(turn,center),y-time*0.29,dot(vec2f(-turn.y,turn.x),center));
    let shear=fbm3(q*vec3f(12,19,12))-0.5;
    let texture=noise3(q*vec3f(48,95,48));
    let a=atan2(center.y,center.x)-time*3.6+y*17.0+shear*0.73;
    let spiral=sin(a*3.0+0.7*sin(a*2.0));
    let wall=r-radius-0.018*spiral-0.15*shear;
    let soft=exp(-631.0*wall*wall);
    let detail=clamp(0.16+0.43*texture+0.83*shear+0.36*spiral,0,1);
    let strand=exp(-1960.0*(wall-0.017)*(wall-0.017))*pow(0.5+0.5*spiral,1.8);
    let cap=1.0-smoothstep(0.563,0.736,y+shear*0.103);
    let core=(1.0-smoothstep(0.0,radius,r))*exp(-1.57*y);
    let density=cap*(soft*(5.8+19.1*detail)+strand*24.0+core*14.0);
    let shade=0.52+0.41*dot(center/max(r,0.001),vec2f(-0.78,0.62))+0.25*detail;
    let dust=mix(vec3f(0.185,0.088,0.047),vec3f(0.92,0.671,0.383),clamp(shade*0.74+0.16*strand+0.17*texture,0,1));
    let glow=vec3f(0.64,0.31,0.021)*(strand+0.46*core+0.115*detail);
    return vec4f((dust+glow)*(0.83+0.30*texture)*density,density);
}

fn effect(origin:vec3f,rd:vec3f,time:f32)->vec3f{
    let ro=(origin-vec3f(0,0.30,0))*1.061+vec3f(0,0.321,0);
    let tFloor=select(12.0,-ro.y/min(-0.00001,rd.y),rd.y<0.0);
    let sand=ro+tFloor*rd;
    let r=length(sand.xz);
    let spin=atan2(sand.x,sand.z);
    let fine=noise3(sand*358.0);
    let ripples=sin(99.0*r+3.0*sin(7.0*spin-7.9*r+time*2.72)+5.0*noise3(sand*18.0));
    let wave=exp(-147.0*abs(r-0.28-0.034*sin(4.0*spin+2.63*time)));
    let floorColor=vec3f(0.947,0.61,0.22)*exp(-10.1*r*r)*(0.34+0.24*fine+0.13*ripples+0.48*wave);
    var color=studio(rd)+floorColor;
    let span=boxRange(ro,rd,vec3f(-0.49,0,-0.47),vec3f(0.49,0.79,0.47));
    let width=min(tFloor,span.y)-span.x;
    if(width<0.0){return color;}
    let samples=min(97.0,ceil(width*135.0));
    let stepSize=width/max(samples,1.0);
    var transmitted=1.0;
    var scattered=vec3f(0);
    for(var j=0;j<i32(samples);j++){
        let p=ro+rd*(span.x+(f32(j)+0.5)*stepSize);
        let air=grit(p,time);
        let decay=exp(-air.w*stepSize);
        scattered+=air.rgb*((1.0-decay)/max(0.00001,air.w))*transmitted;
        transmitted*=decay;
        if(transmitted<0.014){break;}
    }
    color=scattered+color*transmitted;
    // Sun glints on tumbling grains; occlude rear grains through the core.
    for(var j=0;j<180;j++){
        let id=f32(j);
        let start=hash21(vec2f(id,9.3));
        let age=fract(start+time*(0.297+0.106*hash21(vec2f(id,0.18))));
        let y=age*0.754;
        let a=id*2.39996+time*4.79-4.1*y;
        let heading=vec2f(cos(a),sin(a));
        let ring=funnel(y)+0.024+0.093*hash21(vec2f(id,1.73));
        let v=wind(y,time)+ring*heading;
        let point=vec3f(v.x,y,v.y);
        let delta=point-ro;
        let t=dot(delta,rd);
        let offset=delta-rd*t;
        if(dot(offset,offset)>0.0013){continue;}
        let tangent=vec3f(-heading.y,0.14,heading.x)*(0.006+0.021*start);
        let strip=tangent-rd*dot(tangent,rd);
        let along=clamp(dot(offset,strip)/max(1.0e-6,dot(strip,strip)),0.0,1.0);
        let d=length(offset-strip*along);
        let glint=exp(-d*d*335000.0)+0.24*exp(-d*d*27500.0);
        let front=mix(1.0,transmitted,smoothstep(0.08,0.48,dot(heading,rd.xz)));
        let weight=sin(age*3.14159)*(1.0-along*0.71)*(0.57+0.44*sin(time*7.1+id));
        color+=vec3f(1.7,1.37,0.89)*glint*front*weight;
    }
    return color;
}
