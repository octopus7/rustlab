// Project a finite world-space segment onto the plane normal to the ray.
// Returns perpendicular distance, depth, and the closest point along the segment.
fn stroke(o: vec3f, d: vec3f, a: vec3f, b: vec3f) -> vec3f {
    let r = a-o;
    let u = b-a;
    let v = u-d*dot(d,u);
    let h = clamp(-dot(v,r-d*dot(d,r))/max(dot(v,v),1e-9),0.0,1.0);
    let p = r+h*u;
    let t = dot(d,p);
    return vec3f(length(p-d*t),t,h);
}

fn billow(p: vec3f,t: f32) -> f32 {
    let q = p - vec3f(0,5.05,0);
    let n = fbm3(q*1.56-vec3f(0.671*t,0.22*t,0.14*t));
    let layers = max(1.0-length(q*vec3f(0.33,1.3,0.49)),
        1.0-length((q-vec3f(-0.41,0.49,0.11))*vec3f(0.69,0.872,0.75)));
    let billows = max(1.0-length((q-vec3f(1.54,0.212,-0.08))*vec3f(0.87,1.01,0.78)),
        1.0-length((q-vec3f(-1.96,0.07,-0.07))*vec3f(0.88,1.08,1.11)));
    let turbulence = noise3(p*5.7 + vec3f(n,-t*1.1,1.69)) - 0.5;
    let mist = noise3(p*11.5 + vec3f(n*1.2,-t,4.2))-0.5;
    return smoothstep(0.032,0.39,max(layers,billows)+0.98*(n-0.5)+0.296*turbulence+0.127*mist);
}

fn bolt(s: f32, u: f32) -> vec3f {
    let x=0.77*sin(u*2.39)+0.51*sin(10.3*s+u);
    let n=vec2f(noise2(vec2f(s*10.1,u)), noise2(vec2f(s*12.57,u+9.82))) - 0.5;
    return vec3f(x+0.976*n.x,5.38*s,0.61*cos(u+s*6.91)+1.31*n.y);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o=ro*10.0;
    let t=time;
    let cycle=t*1.52+0.037;
    let seed=floor(cycle);
    let age=fract(cycle);
    let energy=0.23+exp(-age*5.5)+0.61*exp(-42.0*abs(age-0.253));
    let flash=bolt(0.95,seed);
    let foot=bolt(0.0,seed);
    var col=studio(rd);
    if (rd.y < -0.001) {
        let q=(o-rd*(o.y/rd.y)).xz;
        let w=q-foot.xz;
        let r=length(w);
        let d=r-3.2*sqrt(age);
        let ring=(exp(-21.0*abs(d)) + 0.48*exp(-52.0*abs(d+0.24))) * (1.0-age);
        let foam=0.57+0.62*fbm(q*4.45+vec2f(0.27*t,0));
        let mirror=exp(-6.1*abs(dot(w,vec2f(-rd.z,rd.x))))*exp(-0.55*r);
        col+=vec3f(0.39,0.47,1.0)*foam*(0.48*ring+energy*(1.4*mirror+0.66*exp(-r*r*0.73)));
    }
    let span=boxRange(o,rd,vec3f(-4.6,-0.28,-3.28),vec3f(4.6,7.73,3.31));
    if (span.x>=span.y) { return col; }
    var dist=vec2f(50.0,0.0);
    var a=foot;
    var forks=0.0;
    for (var j=1;j<=28;j++) {
        let s=f32(j)/28.0;
        let noise=hash21(vec2f(f32(j),seed+0.39))-0.5;
        let b=bolt(s,seed)+vec3f(noise*0.316,0,0.092*sin(s*76.0+seed));
        let point=stroke(o,rd,a,b);
        if (point.x<dist.x) { dist=point.xy; }
        if (j%6==4) {
            let theta=seed*3.53+f32(j)*5.714;
            let dir=vec3f(1.36*cos(theta),-1.11-1.126*s,1.47*sin(theta));
            var x=b;
            var nearest=5.0;
            for(var i=1;i<=9;i++) {
                let h=f32(i)/9.0;
                let y=b+dir*h+vec3f(sin(h*36.0+theta),cos(h*41.0),cos(h*29.0))*0.17;
                if(y.y<0.0){break;}
                let path=stroke(o,rd,x,y);
                nearest=min(nearest,path.x*(1.0+h*0.714));
                x=y;
            }
            forks+=0.78*exp(-nearest*nearest*1140.0)+0.29*exp(-nearest*9.8);
        }
        a=b;
    }
    let color=vec3f(0.433,0.306,1.0);
    col+=energy*(color*(0.36*exp(-dist.x*2.98)+1.74*exp(-dist.x*9.53)+2.24*forks)
        + vec3f(1.52,1.47,1.96)*exp(-dist.x*dist.x*550.0));
    for(var i=0;i<57;i++) {
        let k=f32(i);
        let phase=fract(k*0.618034+time*(1.1+0.58*hash21(vec2f(k,0.76))));
        let pos=vec3f(cos(k*3.33)*2.21-0.54*phase,4.83*(1.0-phase),sin(k*92.04)*1.13);
        let str=stroke(o,rd,pos,pos+vec3f(0.040,0.362,0));
        col+=vec3f(0.17,0.39,0.91)*exp(-str.x*91.0)*sin(3.14159*phase)*(1.0-str.z)*(0.39+energy);
    }
    for (var i=0; i<18; i++) {
        let k=f32(i);
        let dir=vec3f(cos(k*2.4+seed),0.0,sin(k*2.4+seed))*(1.1+hash21(vec2f(seed,k)));
        let h=clamp(age*2.6,0.0,1.0);
        let p=foot+dir*sqrt(age)+vec3f(0,2.4*h*(1.0-h)*(0.2+0.9*hash21(vec2f(k,seed))),0);
        let jet=stroke(o,rd,p,p+dir*0.051+vec3f(0,0.092*(1.0-2.0*h),0));
        col+=vec3f(0.7,0.68,1.0)*exp(-48.0*jet.x)*(1.0-h);
    }
    let box=boxRange(o,rd,vec3f(-4.6,3.41,-3.28),vec3f(4.6,7.73,3.31));
    if(box.x>=box.y) { return col; }
    let n=min(118.0,ceil((box.y-box.x)/0.054));
    let step=(box.y-box.x)/n;
    let sun=normalize(vec3f(-0.685,1.0,0.22));
    var trans=1.0;
    var light=vec3f(0.0);
    for (var i=0; i<i32(n); i++) {
        let p=o+rd*(box.x+(f32(i)+0.5)*step);
        let vapor=billow(p,t);
        if(vapor<=0.0) {continue;}
        let edge=billow(p+sun*0.326,t);
        let under=billow(p+sun*0.85,t);
        let direct=exp(-1.47*edge-1.89*under);
        let lining=clamp((p.y-4.2)*0.53,0.0,1.0) * (0.734+0.348*noise3(p*9.8+vec3f(-t,0.0,0.0)));
        let lunar=mix(vec3f(0.022,0.025,0.081),vec3f(0.126,0.183,0.37),lining);
        let bounce=vec3f(0.43,0.31,1.0)*energy*2.14*exp(-distance(p,flash)*0.73);
        let value=lunar+vec3f(0.516,0.723,0.955)*direct*lining+bounce;
        let opacity=1.0-exp(-vapor*step*4.96);
        light+=trans*opacity*value;
        trans*=1.0-opacity;
        if(trans<0.017) {break;}
    }
    return col*trans+light;
}
