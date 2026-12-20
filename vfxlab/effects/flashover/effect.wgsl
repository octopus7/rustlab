// The plume and its predecessor share one march. The older smoke continues
// to rise through the leading edge when the next flash touches the ground.
fn plume(p:vec3f,age:f32,time:f32)->vec4f {
    let r=length(p.xz);
    let front=1.0-exp(-age*6.4);
    let lift=0.047+0.227*front+0.17*age;
    let buoy=0.11*age*age;
    let q=vec3f(p.x,p.y-lift-buoy,p.z);
    let size=0.031+0.214*front;
    let dome=length(vec3f(q.x,q.y*0.93,q.z))-size;
    let collar=length(vec2f(r-0.19*front,p.y-0.11*front-0.29*age*age))-0.113*front;
    let up=abs(p.y-0.126*front-0.36*age*age)-0.13;
    let trunk=max(r-0.097*front,up);
    let edge=min(min(collar,trunk),dome);
    if edge>0.129 {return vec4f(0);}
    let flow=q*(8.1/(0.57+0.43*front))+vec3f(0,-time*1.76,0);
    let wind=vec3f(noise3(flow),noise3(flow.yzx+5.7),noise3(flow.zxy+7.6))-0.5;
    let curd=fbm3(flow*1.71+wind*1.36)-0.5;
    let fine=noise3(flow*5.27+wind*4.7)-0.5;
    let texture=0.149*wind.x+0.132*curd+0.058*fine;
    let d=edge-texture;
    let fall=1.0-smoothstep(0.58,1.25,age);
    let mask=(1.0-smoothstep(0.34,0.461,r))*(1.0-smoothstep(0.625,0.775,p.y));
    let density=31.0*smoothstep(-0.019,0.019,-d)*fall*mask;
    let heat=0.61-age*0.86-3.45*d+0.48*curd-0.37*max(q.y,0.0);
    let gas=smoothstep(0.092,0.38,heat);
    let coal=mix(vec3f(0.044,0.035,0.06),vec3f(0.43,0.354,0.34),clamp(0.35+wind.y+curd+q.y,0.0,1.0));
    let orange=mix(vec3f(1.4,0.089,0.002),vec3f(1.6,1.01,0.106),smoothstep(0.19,0.68,heat));
    let hot=mix(orange,vec3f(1.9,1.72,1.11),smoothstep(0.66,0.98,heat));
    return vec4f(mix(coal,hot,gas)*density,density);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let age=fract(0.637*time);
    let spark=vec3f(1.0,0.65,0.115);
    let red=vec3f(1.0,0.113,0.012);
    let flash=exp(-age*11.5);
    let r0=0.42*(1.0-exp(-age*5.0));
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0);
    var col=fxFloor(ro,rd,red*(0.81-0.68*age),0.322);
    if floorT>0.0 {
        let q=(ro+rd*floorT).xz;
        let r=length(q);
        let grit=noise3(vec3f(q*95.0,5.7));
        let line=abs(r-r0-0.013*(grit-0.5));
        let dirt=fxGlow(line,0.0078)*mix(red,spark,0.85-age*0.75);
        let scar=fxGlow(abs(fbm3(vec3f(q*18.3,4.0))-0.526),0.023);
        col+=dirt*(1.0-age)*2.8+red*scar*exp(-r*4.7)*(1.0-age);
    }
    let span=boxRange(ro,rd,vec3f(-0.467,0,-0.467),vec3f(0.467,0.78,0.467));
    let length0=span.y-span.x;
    var median=7.0;
    if length0>0.0 {
        let count=ceil(length0/0.0061);
        let stepSize=length0/count;
        var light=vec3f(0);
        var visibility=1.0;
        let jitter=0.31+0.38*hash21(floor(frame.size*rd.xy*1.83));
        for(var i=0;i<i32(count) && visibility>0.004;i++){
            let travel=span.x+(f32(i)+jitter)*stepSize;
            let p=ro+travel*rd;
            var cloud=plume(p,age,time);
            if age<0.25 {cloud+=plume(p,age+1.0,time);}
            let a=1.0-exp(-stepSize*cloud.w);
            light+=visibility*a*cloud.xyz/max(0.0001,cloud.w);
            visibility*=1.0-a;
            if visibility<0.57 {median=min(median,travel);}
        }
        col=light+col*visibility;
    }
    let center=vec3f(0,0.086+0.39*age,0)-ro;
    let smoke=fxRay(center,rd);
    col+=red*exp(-smoke*smoke*15.0)*(0.39-0.34*age);
    col+=spark*flash*fxStar(center,rd,0.082);
    for(var j=0;j<122;j++){
        let f=f32(j);
        let hash=hash21(vec2f(f,8.95));
        let delay=0.16*hash21(vec2f(f,17.2));
        let v=fract(age-delay);
        let a=fxPolar(2.39*f);
        let rise=0.81+2.06*hash;
        let xz=(0.092+0.375*(1.0-exp(-v*5.8))*(1.0-0.23*hash))*a;
        let y=v*(rise-2.94*v);
        if y<0.0 {continue;}
        let h=vec3f(xz.x,y,xz.y);
        let speed=a*1.34*exp(-3.3*v);
        let tail=h-vec3f(speed.x,rise-5.88*v,speed.y)*(0.021+0.037*delay);
        let path=fxTrail(ro,rd,h,tail);
        if path.x<0.048 && path.z<median {
            let w=0.0019+0.0028*hash21(vec2f(f,3.3));
            let b=(1.0-smoothstep(0.036,0.048,path.x))*fxGlow(path.x,w)*(1.0-0.82*path.y)*(1.0-v);
            col+=mix(red,spark,hash)*b*1.4*smoothstep(0.0,0.026,y);
        }
    }
    return col;
}
