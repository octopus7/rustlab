const blue=vec3f(0.081,0.34,0.98);
const mint=vec3f(0.132,0.93,0.71);
const white=vec3f(0.87,0.98,1);

fn wave(x:f32,h:f32,t:f32)->vec3f {
    let u=sin(13.0*x-2.93*t+0.74*h);
    let v=cos(38.0*x+2.21*t+0.51*h);
    let z=0.087*u+0.034*v+0.093*sin(t*1.83)+0.054*h*h;
    let top=0.394+0.067*sin(11.2*x+t*1.94)+0.058*v;
    let bottom=0.089+0.041*u;
    return vec3f(bottom,top,z);
}

fn sheet(p:vec3f,t:f32)->vec4f {
    let h0=(p.y-0.089)/0.394;
    let curve=wave(p.x,h0,t);
    let h=(p.y-curve.x)/curve.y;
    let drift=vec3f(p.x*18.0-1.77*t,p.y*4.34-2.83*t,p.z*6.5);
    let fib=fbm3(drift*1.27);
    let wisps=noise3(drift*vec3f(4.7,1.3,2.0));
    let rim=1.0-smoothstep(0.279,0.365,abs(p.x)+0.033*(fib-0.43));
    let height=smoothstep(-0.083,0.036,h)*(1.0-smoothstep(0.89,1.067,h+0.15*(fib-0.44)));
    let dist=abs(p.z-curve.z+0.037*(fib-0.5));
    let depth=exp(-777.0*dist*dist);
    let vertical=0.5+0.5*sin(157.0*p.x+t*3.8+10.1*fib);
    let filament=0.068+fib*0.69+wisps*0.37+vertical*0.45;
    let fringe=exp(-18.0*abs(h))+exp(-14.0*abs(1.0-h));
    let density=rim*height*depth*(filament*filament+fringe);
    let dye=mix(blue,mint,smoothstep(-0.31,1.27,h+fib*0.44));
    let tint=dye*(filament*0.71+fringe)+white*0.27*fringe;
    return vec4f(tint*density,density);
}

fn electrode(x:f32,h:f32,t:f32)->vec3f {
    let sample=wave(x,h,t);
    let y=sample.x+sample.y*h;
    let q=wave(x,(y-0.089)/0.394,t);
    return vec3f(x,y,q.z);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.33*sin(1.41*time)+0.18);
    let x=yaw*ro.xz;
    let y=yaw*rd.xz;
    let o=vec3f(x.x,ro.y,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    let span=boxRange(o,d,vec3f(-0.39,-0.039,-0.346),vec3f(0.39,0.73,0.391));
    var col=fxFloor(ro,rd,vec3f(0.041,0.156,0.19),0.34);
    if span.x<span.y {
        let step=(span.y-span.x)/96.0;
        var light=vec3f(0);
        var opacity=1.0;
        for(var j=0;j<96;j++) {
            let p=o+d*(span.x+(f32(j)+0.5)*step);
            let sample=sheet(p,time);
            light+=opacity*sample.xyz*step*11.1;
            opacity*=exp(-sample.w*step*9.11);
        }
        col=opacity*col+light;
    }
    for(var j=0;j<7;j++){
        let k=f32(j);
        let a=fract(0.76*time+k/7.0);
        let power=pow(0.5+0.5*cos(2.17*k+time*6.43),3.0);
        let strength=(0.24+0.74*power)*sin(a*3.14159);
        let root=0.648*(a-0.5);
        var prior=electrode(root,0.0,time);
        col+=blue*fxStar(prior-o,d,0.009)*strength;
        var distance=1.0;
        for(var l=1;l<=31;l++) {
            let h=f32(l)/31.0;
            let jitter=0.049*(noise3(vec3f(k,f32(l),time*8.83))-0.5);
            let x1=root+(jitter+0.043*sin(k+h*4.7))*sin(3.14159*h);
            let p=electrode(x1,h,time);
            distance=min(distance,fxTrail(o,d,prior,p).x);
            prior=p;
        }
        col+=strength*(mint*fxGlow(distance,0.0063)+white*fxGlow(distance,0.0023));
        col+=mint*fxStar(prior-o,d,0.011)*strength;
    }
    for(var i=0;i<89;i++){
        let k=f32(i);
        let h=fract(1.23*time+hash21(vec2f(k,0.64)));
        let x1=0.683*(hash21(vec2f(k,0.124))-0.5);
        let p=electrode(x1,h*1.28,time)+vec3f(0,0,0.091*cos(k));
        let s=fxTrail(o,d,p,p-vec3f(0.005*cos(k),0.039,0));
        col+=mix(mint,blue,0.5+0.5*cos(k))*(1.0-s.y)*sin(h*3.14159)*fxGlow(s.x,0.00166);
    }
    for(var i=0;i<2;i++){
        let h=f32(i);
        var prior=electrode(-0.343,h,time);
        var energy=0.0;
        for(var j=1;j<=71;j++){
            let u=f32(j)/71.0;
            let p=electrode(0.686*(u-0.5),h,time);
            let s=fxTrail(o,d,prior,p);
            let pulse=0.62+0.38*cos(31.0*u-time*7.81);
            energy=max(energy,fxGlow(s.x,0.0024)*pulse*sin(u*3.14159));
            if j%7==0 {
                col+=vec3f(1.0,0.59,0.22)*pulse*fxStar(p-o,d,0.0052)*sin(u*3.14159);
            }
            prior=p;
        }
        col+=mix(white,vec3f(1.0,0.57,0.17),h)*energy*0.91;
    }
    return col;
}
