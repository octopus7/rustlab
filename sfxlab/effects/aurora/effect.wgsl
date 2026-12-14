// Distance to a moving point from a unit camera ray and its depth along it.
fn mote(o: vec3f, d: vec3f, center: vec3f) -> vec2f {
    let v = center-o;
    let s = dot(v,d);
    let off = v-d*s;
    return vec2f(dot(off,off),s);
}

// A rocky island with a ridgeline eroded by successively smaller folds.
fn alpine(p:vec2f)->f32{
    let r=length(p*vec2f(0.93,1.28));
    let ridge=abs(2.0*fbm(p*vec2f(1.62,1.97))-1.0);
    let peak=max(2.61-length((p-vec2f(-0.81,0.52))*vec2f(1.24,1.66)),
        max(1.89-length((p-vec2f(1.1,-0.67))*vec2f(1.27,1.32)),
            1.62-length((p-vec2f(-1.9,0.04))*vec2f(1.5,1.21))));
    let toe=0.74-0.136*r;
    let snow=0.57*ridge + 0.15*abs(2.0*noise2(p*vec2f(9.21,4.16))-1.0);
    return (max(peak,toe)+snow)*(1.0-smoothstep(2.3,3.52,r));
}
fn rock(p:vec3f)->f32 {
    let r=length(p.xz*vec2f(0.93,1.28));
    return max(p.y-alpine(p.xz),max(-p.y-0.49+0.153*r,r-3.52));
}

// The lower edges of the curtains follow different paths through space.
// Rays at high elevation integrate their overlap from the top.
fn silk(p:vec3f,t:f32,k:f32)->vec3f{
    let x=p.x;
    let y=p.y;
    let phase=0.81*x-0.69*t+k*2.79;
    let fold=sin(phase)*1.23+0.387*sin(2.93*phase+0.41*t)+0.178*sin(5.04*phase);
    let z=fold+0.216*(y-3.0)+0.679*(k-0.99);
    let lower=3.18+0.41*k+0.48*sin(phase*1.27)+0.32*cos(2.63*phase)-0.216*x;
    let h=y-lower;
    let band=exp(-abs(p.z-z)*(6.71-0.41*h));
    let edge=1.0-smoothstep(2.71,4.08,abs(x));
    let tail=1.0-smoothstep(5.21,7.41,y);
    let flow=0.347*noise2(vec2f(x*11.7+k,t*1.03))+0.653*noise2(vec2f(x*3.9+k,t*0.86));
    let beams=0.39+1.5*flow*flow;
    let hi=exp(-0.559*max(0.0,h))*smoothstep(-0.16,0.17,h);
    let value=beams*tail*band*edge*hi;
    let base=mix(vec3f(0.041,1.23,0.579),vec3f(0.024,0.612,1.0),k*0.39);
    let tint=mix(base,vec3f(0.863,0.121,0.834),smoothstep(0.17,1.9,h));
    return tint*value;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let o=ro*10.0;
    let t=time;
    var col=studio(rd);
    let bounds=boxRange(o,rd,vec3f(-3.91,-0.68,-2.93),vec3f(3.91,3.57,2.93));
    var depth=92.0;
    // The lagoon picks up broken streaks from the curtains above.
    if(rd.y < -0.0001){
        let q=o.xz-o.y*rd.xz/rd.y;
        let r=length(q*vec2f(0.93,1.28));
        let wave=fbm(q*vec2f(5.2,16.0)+vec2f(-t*0.63,t*0.71));
        let foam=exp(-6.5*abs(r-3.52-0.27*wave));
        let glint=pow(clamp(wave*1.32,0.0,1.0),3.0);
        let wash=mix(vec3f(0.084,0.85,0.69),vec3f(0.52,0.23,0.91),0.5+0.5*sin(q.x*2.15-t));
        col+=(wash*(0.16+glint*0.73)+vec3f(0.45,0.93,1.0)*foam*wave)*(1.0-smoothstep(3.49,4.69,r));
    }
    var s=bounds.x;
    for(var i=0;i<109 && s<bounds.y;i++){
        let p=o+rd*s;
        let h=rock(p);
        if(h<0.005){
            let delta=vec2f(0.018,0.0);
            let n=normalize(vec3f(rock(p+delta.xyy)-rock(p-delta.xyy),
                rock(p+delta.yxy)-rock(p-delta.yxy),rock(p+delta.yyx)-rock(p-delta.yyx)));
            let frost=smoothstep(1.23,1.86,p.y+0.65*n.y+0.87*(noise3(p*vec3f(22,8,19))-0.5));
            let beam=clamp(0.5+0.5*dot(n,normalize(vec3f(-0.87,0.58,0.13))),0.0,1.0);
            let granite=mix(vec3f(0.014,0.026,0.084),vec3f(0.112,0.257,0.392),beam);
            let ice=mix(vec3f(0.234,0.26,0.52),vec3f(0.617,1.0,0.941),beam);
            col=mix(granite,ice,frost)*(0.451+0.58*noise3(p*vec3f(21.53,7.85,17.1)));
            col+=vec3f(0.07,0.21,0.172)*(0.54+0.46*sin(p.x-0.998*t))*max(0.0,n.y);
            depth=s;
            break;
        }
        s+=max(0.004,h*0.217);
    }
    let sky=boxRange(o,rd,vec3f(-4.19,1.23,-3.24),vec3f(4.19,7.46,3.86));
    let extent=min(sky.y,depth)-sky.x;
    if(extent>0.0) {
        let n=min(134.0,ceil(extent/0.068));
        let ds=extent/n;
        var glow=vec3f(0);
        for(var i=0;i<i32(n);i++){
            let p=o+rd*(sky.x+(f32(i)+0.5)*ds);
            glow+=ds*(silk(p,t,0.0)+0.83*silk(p,t,1.0)+0.766*silk(p,t,2.0));
        }
        col+=1.0-exp(-glow*1.95);
    }
    for(var i=0;i<85;i++) {
        let k=f32(i);
        let center=vec3f((hash21(vec2f(k,7.41))-0.5)*7.67,1.8+5.07*hash21(vec2f(k,41.37)),2.1*sin(1.872*k));
        let star=mote(o,rd,center);
        if(star.x<0.81 && star.y<depth) {
            let shine=0.597+0.423*sin(t*2.64+7.31*k);
            col+=vec3f(0.71,0.886,1.0)*shine*select(exp(-star.x*2270.0)+0.18*exp(-star.x*146.0),0.48*fxStar(center-o,rd,0.029),i%8==0);
        }
    }
    return col;
}
