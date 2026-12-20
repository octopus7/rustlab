fn sulfur(p: vec3f,t: f32) -> f32 {
    let h=clamp((p.y-0.038)/0.653,0.0,1.0);
    let q=p.xz-vec2f(0.063*sin(t*1.8+h*7.1),0.074*cos(t*1.23+h*2.7))*h;
    let a=fxRotate(3.7*h-t*0.77)*q;
    let w=0.064+0.217*pow(h,0.76);
    let vol=vec3f(a.x,p.y,a.y);
    let k=fbm3(vol*8.59-vec3f(0,2.14*t,0.24*t));
    let dust=fbm3(vol*24.3-vec3f(0.51*t,4.9*t,-0.19*t));
    let r=length(a);
    let shape=1.0-smoothstep(0.033,0.614,abs(h-0.57));
    let cap=0.699-0.72*r*r+0.064*(k-0.5);
    let opacity=1.0-r/w+(k-0.58)*1.97+(dust-0.5)*0.65;
    let fade=smoothstep(0.022,0.119,p.y)*(1.0-smoothstep(min(0.514,cap-0.12),cap,p.y));
    return clamp(opacity,0.0,1.0)*fade*(0.49+0.71*shape);
}

fn brimstone(p: vec3f) -> f32 {
    let polar=fxFold(p.xz,6.0);
    let q=fxRotate(0.68)*(vec2f(polar.x,p.y)-vec2f(0.12,0.056));
    let column=fxFold(vec2f(q.x,polar.y),5.0).x;
    let tip=max(column-0.038,abs(q.y)+column*0.78-0.089);
    let centre=max(polar.x-0.064,abs(p.y-0.062)+polar.x-0.107);
    return max(-p.y,min(tip,centre));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let t=time;
    let yellow=vec3f(1.0,0.82,0.149);
    let ochre=vec3f(0.86,0.297,0.036);
    let azure=vec3f(0.137,0.74,1.0);
    var c=fxFloor(ro,rd,ochre*0.27,0.261);
    let stones=boxRange(ro,rd,vec3f(-0.24,-0.009,-0.24),vec3f(0.24,0.196,0.24));
    var depth=stones.x;
    var cut=8.0;
    for(var i=0;i<56 && depth<stones.y;i++) {
        let p=ro+rd*depth;
        let sd=brimstone(p);
        if sd<0.00034 {
            cut=depth;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*brimstone(p+e.xyy)+e.yyx*brimstone(p+e.yyx)
                            +e.yxy*brimstone(p+e.yxy)+e.xxx*brimstone(p+e.xxx));
            let glow=fxGlow(fbm3(p*29.0)-0.48,0.016);
            let pulse=0.57+0.41*sin(9.4*t+24.0*p.y);
            c=fxBrass(n,rd,yellow)*0.53+ochre*0.34+yellow*0.19;
            c+=azure*glow*pulse;
            break;
        }
        depth+=sd*0.63;
    }
    let range=boxRange(ro,rd,vec3f(-0.431,0.02,-0.431),vec3f(0.431,0.709,0.431));
    let sun=normalize(vec3f(-0.59,0.79,0.41));
    let ds=(min(range.y,cut)-range.x)/82.0;
    let spark=0.34+0.69*pow(0.5+0.5*cos(13.7*t-2.32),8.0);
    let bolt=vec3f(0.123*cos(3.12*t),0.41+0.096*sin(5.1*t),0.096*sin(2.9*t));
    var transmit=1.0;
    var vapor=vec3f(0);
    if ds>0.0 {
        for(var i=0;i<82;i++) {
            let p=ro+rd*(range.x+(f32(i)+0.5)*ds);
            let cloud=sulfur(p,t);
            if cloud<0.001 {continue;}
            let shadow=sulfur(p+sun*0.038,t)+sulfur(p+sun*0.093,t);
            let light=exp(-2.31*shadow);
            let hot=exp(-7.3*max(0.0,p.y-0.11));
            let tint=mix(vec3f(0.11,0.068,0.135),yellow,light*0.91);
            let opacity=1.0-exp(-cloud*ds*31.0);
            let ion=exp(-13.1*length(p-bolt))*spark;
            vapor+=transmit*opacity*(tint+ochre*hot+azure*ion*2.73);
            transmit*=1.0-opacity;
            if transmit<0.014 {break;}
        }
    }
    c=c*transmit+vapor;
    for(var i=0;i<74;i++) {
        let f=f32(i);
        let seed=hash21(vec2f(f*13.1,17.2));
        let a=fract(t*(0.38+0.284*seed)+f*0.618);
        let side=fxPolar(f*2.4+a*2.14)*(0.07+0.27*seed*sqrt(a));
        let p=vec3f(side.x,0.021+0.59*a,side.y);
        let tail=fxTrail(ro,rd,p,p-vec3f(-p.z,0.51,p.x)*0.034);
        let fade=sin(a*3.14159)*mix(transmit,1.0,smoothstep(0.02,0.12,dot(fxCenter-ro,rd)-tail.z));
        c+=mix(ochre,yellow,seed)*fxGlow(tail.x,0.00137)*(1.0-tail.y)*fade;
        if i%5==0 {c+=yellow*fxStar(p-ro,rd,0.0024)*fade;}
    }
    return c;
}
