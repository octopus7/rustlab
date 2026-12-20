fn turn(p: vec2f, angle: f32) -> vec2f {
    let c = cos(angle);
    let s = sin(angle);
    return vec2f(c*p.x - s*p.y, s*p.x + c*p.y);
}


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

fn wave_space(p:vec3f) -> vec3f {
    let u=turn(p.xz,0.37);
    return vec3f(u.x,p.y,u.y);
}

// The advancing lip wraps around a horizontal axis. Both the curl and
// reach of the breaker vary down its length.
fn water(p: vec3f,t: f32) -> vec4f {
    let size=1.167-0.051*p.z*p.z;
    if(size<0.28){return vec4f(0.0);}
    let roll=0.31*sin(1.85*t+0.73*p.z);
    let arc=vec2f(p.x-0.14+0.33*p.z,p.y/size-2.29);
    let r=length(arc);
    var a=atan2(arc.y,arc.x+1e-7);
    if(a < -1.70){a+=6.2831853;}
    let front=0.31+roll+0.123*sin(4.2*p.z+3.3*t);
    let crest=1.0-smoothstep(front,2.4,a);
    let field=vec3f(1.34*(a*1.4+2.07*t),r*2.19,p.z*3.89);
    let n=fbm3(field);
    let bubbles=fbm3(3.92*field+vec3f(2.21*n,0.12*t,0.3));
    let v=n+0.42*bubbles-0.71;
    let inner=1.69+0.262*cos(2.6+a*1.18)+0.079*sin(1.74*t+a);
    let outer=2.999-0.882*crest + 0.14*sin(0.68*t+4.0*a);
    let strip=min(r-inner,outer-r);
    var shape=min(strip+(0.52+0.76*crest)*v,1.3*(a-front)+v);
    if(arc.y<0.0 && arc.x<0.0){
        let heel=min(-arc.x-1.58+0.14*arc.y*arc.y,3.16+arc.x-0.29*arc.y);
        shape=mix(shape,heel+0.44*v,smoothstep(0.0,0.964,-arc.y));
    }
    if(arc.y < -0.65 && arc.x > -0.66){return vec4f(0.0);}
    shape=min(shape,2.01-abs(p.z)+0.59*v);
    let wet=smoothstep(-0.056,0.048,shape);
    let air=0.63*smoothstep(1.94,2.52,r)+0.47*crest+0.39*(1.0-smoothstep(0.18,0.91,a-front));
    let stripe=sin(18.3*r+4.3*a+2.9*t+3.74*n+1.97*bubbles);
    let froth=smoothstep(0.759,1.12,air+1.53*v+0.11*stripe);
    let shafts=0.5+0.5*sin(p.z*10.72+0.33*a+1.7*n);
    let base=mix(vec3f(0.006,0.038,0.195),vec3f(0.014,0.81,0.814),
        clamp(0.37*crest+0.17*shafts+0.52*p.y/5.1+0.42*v+0.131*stripe,0.0,1.0));
    let glow=vec3f(0.19,0.84,0.73)*(0.82*exp(-4.1*abs(r-inner))+0.58*pow(0.5+0.5*stripe,7.0));
    let color=mix(base+glow,vec3f(0.92,1.0,0.975)*(0.82+0.314*bubbles),froth);
    return vec4f(color,wet*(3.23+4.21*froth));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=wave_space(11.94*ro-vec3f(0,0.762,0));
    let d=wave_space(rd);
    var col=studio(rd);
    let t=time;
    if(d.y < -0.001) {
        let q=(o-d*(o.y/d.y)).xz+vec2f(0.56,0.0);
        let ripple=fbm(q*vec2f(2.46,4.0)-vec2f(t*1.2,0));
        let r=length(q*vec2f(0.856,1.13));
        let alpha=1.0-smoothstep(2.76,4.12,r+0.479*ripple);
        let ridge=0.5+0.5*cos(16.42*r-4.6*t+5.17*ripple);
        let wisp=smoothstep(0.41,0.96,ripple+0.124*ridge);
        let lace=pow(0.5+0.5*cos(14.4*r-4.18*t+5.2*ripple),9.0);
        col+=(mix(vec3f(0.009,0.223,0.39),vec3f(0.12,0.527,0.68),wisp)
             +vec3f(0.42,0.91,0.98)*lace*ripple)*alpha;
    }
    let span=boxRange(o,d,vec3f(-4.4,0,-2.39),vec3f(3.89,7.43,2.39));
    var depth=96.0;
    if(span.x<span.y){
        let count=min(194.0,ceil((span.y-span.x)/0.043));
        let ds=(span.y-span.x)/count;
        var trans=1.0;
        var sum=vec3f(0);
        for(var i=0;i<i32(count);i++){
            let h=span.x+(f32(i)+0.5)*ds;
            let p=o+d*h;
            let w=water(p,t);
            let alpha=1.0-exp(-ds*w.w);
            sum+=trans*alpha*w.xyz;
            trans*=1.0-alpha;
            if(trans<0.56 && depth>90.0){depth=h;}
            if(trans<0.005){break;}
        }
        col=col*trans+sum;
    }
    for(var i=0;i<123;i++){
        let k=f32(i);
        let u=fract(k*0.618034+0.83*t);
        let z=3.58*(hash21(vec2f(k,8.4))-0.5);
        let h=4.13-0.21*z*z+u*(1.54+5.92*hash21(vec2f(k,2.8)))-9.52*u*u;
        let x=0.88-0.33*z+u*(1.93+1.89*hash21(vec2f(k,5.13)));
        let p=vec3f(x,h,z);
        let q=p+vec3f(0.061,0.109-0.31*u,0.0);
        let m=stroke(o,d,p,q);
        if(m.y<depth && h>0.0 && m.x<0.19) {
            col+=vec3f(0.56,0.942,0.97)*(exp(-m.x*m.x*908.0)+0.29*exp(-m.x*17.0))*sin(u*3.14);
        }
    }
    for(var i=0;i<62;i++){
        let k=f32(i);
        let u=fract(1.14*t+k*0.618034);
        let z=3.97*(hash21(vec2f(k,9.71))-0.5);
        let x=1.58+0.94*hash21(vec2f(5.14,k))+0.34*sin(1.8*t+z)-0.33*z;
        let h=(1.4+3.79*hash21(vec2f(23.4,k)))*u*(1.0-u);
        let p=vec3f(x+u*0.95,h,z);
        let m=fxTrail(o,d,p,p+vec3f(0.058,0.19-0.41*u,0.0));
        if(m.z<depth && m.x<0.49){
            col+=vec3f(0.37,0.76,0.877)*(1.0-u)*fxGlow(m.x,0.026+0.02*u);
        }
    }
    return col;
}
