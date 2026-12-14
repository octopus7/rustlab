fn streakPoint(f:f32,t:f32)->vec3f {
    let angle=f*7.61+0.58*t;
    let radial=0.274-0.071*f;
    let q=radial*fxPolar(angle);
    return vec3f(q.x,0.122+0.452*f+0.017*sin(t*3.86-f*7.0),q.y);
}

fn streak(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract(0.219*time);
    let count=clamp((phase-0.021)*18.1,0.0,7.2);
    let fade=1.0-smoothstep(0.773,0.98,phase);
    let gold=vec3f(1.0,0.69,0.22);
    let ice=vec3f(0.156,0.62,1.0);
    let rose=vec3f(1.0,0.102,0.42);
    var col=fxFloor(ro,rd,mix(rose,ice,0.51)*0.22,0.32);
    var last=8.0;
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.018);
    if floorT>0 {
        let p=(ro+rd*floorT).xz;
        let r=length(p);
        let q=fxFold(fxRotate(0.61*time)*p,7.0);
        let spoke=abs(q.y)+abs(q.x-0.236)*0.57;
        let lit=1.0-smoothstep(count-1.0,count,q.z);
        col+=mix(ice,gold,lit*fade)*fxGlow(spoke-0.031,0.0027);
        col+=ice*(0.29+0.31*fade)*fxGlow(abs(r-0.236)-0.079,0.0037);
        last=floorT;
    }
    for(var i=0;i<7;i++){
        let k=f32(i);
        let f=k/6.0;
        let pos=streakPoint(f,time);
        let pulse=fade*exp(-4.1*abs(count-k-0.42))*smoothstep(0.0,0.21,count);
        let on=fade*smoothstep(k,k+0.814,count);
        let hue=0.51+0.49*cos(vec3f(0,2.094,4.189)+5.29*f);
        let tint=mix(vec3f(0.155,0.19,0.31),hue,on);
        let delta=pos-ro;
        let radius=0.034+0.039*on+0.014*pulse;
        let interval=fxBall(-delta,rd,radius*1.12);
        if interval.x>=interval.y || interval.x>last {continue;}
        let yaw=fxRotate(0.57*sin(1.93*time+k)+3.14159*on);
        let spin=fxRotate(0.314+0.244*sin(time*2.97+k)+1.25664*on);
        var depth=interval.x;
        for(var j=0;j<44 && depth<min(last,interval.y);j++){
            let p=rd*depth-delta;
            let xz=yaw*p.xz;
            let arm=fxFold(spin*vec2f(xz.x,p.y),5.0);
            let star=0.493*arm.x+abs(arm.y)-0.493*radius;
            let sdf=max(star,abs(xz.y)+0.78*star-0.091*radius);
            if sdf<0.00033 {
                let facet=select(0.71,1.13,arm.y>0);
                let gleam=abs(cos(time*3.1+arm.z*1.88));
                col=tint*(facet+0.19*gleam+0.27*on);
                col+=gold*fxGlow(arm.y,0.0016)*0.42*on;
                col+=vec3f(0.91,0.83,0.62)*fxGlow(star,0.0019)*0.57;
                last=depth;
                break;
            }
            depth+=sdf*0.69;
        }
    }
    var old=streakPoint(0.0,time);
    var band=vec3f(0);
    for(var i=1;i<=74;i++){
        let f=f32(i)/74.0;
        let next=streakPoint(f,time);
        let line=fxTrail(ro,rd,old,next);
        let hue=0.53+0.47*cos(vec3f(0,2.094,4.189)+5.29*f);
        let on=fade*(1.0-smoothstep(count-0.66,count,6.0*f));
        if line.z<last {
            band=max(band,mix(ice*0.22,hue,on)*fxGlow(line.x,0.0036));
            band+=hue*on*fxGlow(line.x,0.014)*0.024;
        }
        old=next;
    }
    col+=band;
    for(var i=0;i<86;i++){
        let k=f32(i);
        let f=fract(k/86.0+time*0.162);
        let next=streakPoint(f,time);
        let hue=0.58+0.42*cos(vec3f(0,2.094,4.189)+5.29*f);
        let seed=hash21(vec2f(k,2.63));
        let orbit=fxPolar(2.39996*k+time*2.75)*(0.034+seed*0.052);
        let delta=next+vec3f(orbit.x,0.054*sin(k*2.19+time),orbit.y)-ro;
        let lit=1.0-smoothstep(count-0.47,count,f*6.0);
        let intensity=lit*fade*sin(f*3.14159);
        if dot(delta,rd)<last {
            col+=hue*intensity*fxStar(delta,rd,0.002+0.004*seed);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(streak(ro,normalize(rd+footprint),time) + streak(ro,normalize(rd-footprint),time));
}
