const pearl=vec3f(0.84,0.94,0.89);
const mint=vec3f(0.084,0.83,0.61);
const copper=vec3f(1.0,0.57,0.127);

fn pressure(p:vec3f,t:f32)->vec4f {
    let r=length(p);
    let n=p/max(0.001,r);
    let wind=fxRotate(0.67*t-4.31*r)*n.xz;
    let q=vec3f(wind.x,n.y,wind.y);
    let coarse=fbm3(3.81*q+vec3f(1.27*t,-1.71*t,0.0));
    let billows=fbm3(q*10.7+vec3f(0.27,t*1.41,0.72));
    let fiber=noise3(q*21.0-vec3f(0.0,t*0.38,0.0));
    let ridge=0.5+0.5*cos(7.0*atan2(wind.y,wind.x)+4.81*coarse);
    let h=r+0.133*(coarse-0.49)+0.04*(billows-0.52)+0.026*ridge;
    let body=fract(1.17*t-4.68*h);
    let pulse=exp(-37.0*(body-0.5)*(body-0.5));
    let boundary=pow(0.5+0.5*cos(32.0*h-7.61*t+billows*0.77),7.0);
    let shape=1.0-smoothstep(0.203,0.343,h);
    let hole=smoothstep(0.018,0.12,r);
    let charge=smoothstep(0.63,1.21,0.69*coarse+0.52*billows+0.197*fiber+0.227*ridge);
    let density=shape*hole*charge*(0.064+1.56*pulse+0.74*boundary);
    let color=mix(mint,pearl,clamp(0.64*boundary+billows*0.63+0.21*pulse,0.0,1.0));
    return vec4f(color*density,density);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let core=vec3f(0,0.321,0);
    let o=ro-core;
    let reach=fxBall(o,rd,0.427);
    var col=fxFloor(ro,rd,vec3f(0.06,0.14,0.113),0.32);
    if reach.x<reach.y {
        let step=(reach.y-reach.x)/99.0;
        var light=vec3f(0);
        var opacity=1.0;
        for(var j=0;j<99;j++) {
            let p=o+rd*(reach.x+(f32(j)+0.5)*step);
            let mist=pressure(p,time);
            light+=opacity*mist.xyz*step*7.31;
            opacity*=exp(-mist.w*step*7.1);
        }
        col=opacity*col+light;
    }
    let pulse=0.5+0.5*cos(7.35*time);
    col+=copper*fxStar(-o,rd,0.013+0.005*pulse)+pearl*fxStar(-o,rd,0.009);
    for(var j=0;j<4;j++) {
        let k=f32(j);
        let h=fract(time*0.586+k*0.25);
        let angle=k*1.57+time*0.57;
        let x=vec3f(cos(angle),0,sin(angle));
        let y=normalize(vec3f(-sin(angle)*0.31,0.91,cos(angle)*0.31));
        let radius=0.062+0.318*h;
        var prior=x*radius;
        var bright=0.0;
        for(var m=1;m<=54;m++) {
            let u=f32(m)/54.0;
            let q=fxPolar(u*fxTau);
            let p=(x*q.x+y*q.y)*radius;
            let s=fxTrail(o,rd,prior,p);
            let fade=0.47+0.42*cos(18.85*u-time*4.14);
            bright=max(bright,fxGlow(s.x,0.0024)*fade);
            prior=p;
        }
        col+=mix(copper,mint,h)*bright*sin(h*3.14159);
    }
    for(var j=0;j<143;j++) {
        let k=f32(j);
        let h=fract(1.51*time+hash21(vec2f(11.3,k)));
        let u=(k+0.5)/71.5-1.0;
        let dir=fxPolar(k*2.4+0.55*time)*sqrt(1.0-u*u);
        let axis=vec3f(dir.x,u,dir.y);
        let start=axis*(0.041+0.344*h);
        let end=start-axis*(0.017+0.087*hash21(vec2f(k,3.8)))*h;
        let s=fxTrail(o,rd,start,end);
        let dye=mix(copper,pearl,hash21(vec2f(1.7,k)));
        col+=dye*(1.0-s.y)*fxGlow(s.x,0.0018)*sin(h*3.14159);
    }
    for(var j=0;j<9;j++){
        let k=f32(j);
        let h=fract(time*0.815+hash21(vec2f(k,1.9)));
        let angle=k*2.4+0.62*time;
        let x=normalize(vec3f(cos(angle),cos(k*1.71),sin(angle)));
        let y=normalize(cross(x,vec3f(0.31,1.0,0.2)));
        var prior=vec3f(0);
        var wind=0.0;
        for(var m=0;m<=24;m++){
            let f=f32(m)/24.0;
            let q=fxPolar(8.67*f)*(0.121-0.102*f);
            let p=x*(0.067+0.21*h+0.083*f+q.x)+y*q.y;
            if m>0 {
                let wire=fxTrail(o,rd,prior,p);
                wind=max(wind,fxGlow(wire.x,0.0039)*sin(3.14159*f));
            }
            prior=p;
        }
        col+=mint*wind*sin(h*3.14159)*0.74;
    }
    return col;
}
