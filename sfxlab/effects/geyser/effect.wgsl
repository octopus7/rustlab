// A different transit time for every height makes a pressure pulse travel
// up through the throat and spread into the crown before it disperses.
fn pressure(t:f32)->f32 {
    return pow(0.5+0.5*sin(t*2.74),2.0);
}
fn jet(p:vec3f,t:f32)->vec4f {
    let y=p.y;
    let age=t-y*0.119;
    let pulse=pressure(age);
    let summit=4.57+1.87*pulse;
    let f=y/summit;
    let q=p.xz-vec2f(0.17*sin(age*3.8),0.12*cos(age*3.2))*f;
    let r=length(q);
    let radius=0.43+0.27*pulse+0.64*exp(-2.87*y)+1.34*smoothstep(0.49,1.08,f);
    if(r>radius+0.96 || f>1.34){return vec4f(0.0);}
    let stream=vec3f(q.x*3.77,y*1.13-7.74*t,q.y*3.77);
    let n=fbm3(stream);
    let detail=noise3(stream*2.26+vec3f(0.31,0.34*t,0.37));
    let turbulence=n+0.28*detail-0.634;
    let inside=min(radius-r+(0.97+f*1.23)*turbulence,summit-y+3.12*turbulence-0.317*r*r);
    let foam=smoothstep(0.57,1.0,0.34*f+0.36*r/radius+0.39*smoothstep(0.77,1.1,f)+1.11*turbulence);
    let streak=pow(0.5+0.5*cos(14.76*q.x+5.41*q.y+6.14*n),4.0);
    let inner=mix(vec3f(0.006,0.105,0.454),vec3f(0.011,0.692,0.897),0.19+0.41*streak+0.33*f);
    let base=inner+vec3f(0.26,0.683,0.87)*exp(-4.0*abs(inside))*detail;
    let froth=vec3f(0.806,0.995,1.0)*(0.76+0.38*detail);
    let mist=0.086*exp(-3.17*abs(inside))*smoothstep(0.53,0.85,f);
    return vec4f(mix(base,froth,foam),smoothstep(-0.064,0.051,inside)*(3.02+2.7*foam)+mist);
}
fn rock(p:vec3f)->f32 {
    let slice=fxFold(p.xz,13.0);
    let size=0.131+0.658*hash21(vec2f(slice.z,5.42));
    let q=vec3f(slice.x-1.21-0.17*size,p.y,slice.y);
    let h=q.y-size+0.37*q.x+0.173*q.z;
    return 0.79*max(h,max(abs(q.z)-0.248,abs(q.x)+0.39*abs(q.z)+0.12*q.y-0.421));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.67*ro;
    var col=studio(rd);
    if(rd.y< -0.0001){
        let p=o.xz-rd.xz*o.y/rd.y;
        let r=length(p);
        let n=fbm(p*3.41+time*0.46);
        let wake=pow(0.5+0.5*cos(11.3*r+4.61*n-7.7*time),5.0);
        let edge=1.0-smoothstep(2.31,4.17,r+0.34*n);
        col+=(vec3f(0.011,0.34,0.53)*(0.52+n)+vec3f(0.19,0.884,0.942)*(wake*n+0.38*exp(-r)))*edge;
    }
    var end=100.0;
    let cliff=boxRange(o,rd,vec3f(-2.1,0,-2.1),vec3f(2.1,1.09,2.1));
    var s=cliff.x;
    for(var i=0;i<61 && s<cliff.y;i++){
        let p=o+s*rd;
        let h=rock(p);
        if(h<0.003){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*rock(p+e.xyy)+e.yxy*rock(p+e.yxy)+e.yyx*rock(p+e.yyx)+e.xxx*rock(p+e.xxx));
            let ledge=fxBrass(n,rd,vec3f(0.123,0.221,0.286))*(0.54+0.56*noise3(p*13.4));
            col=ledge+vec3f(0.086,0.409,0.51)*max(0.0,dot(n,normalize(vec3f(0,2,0)-p)));
            break;
        }
        s+=h;
    }
    let b=boxRange(o,rd,vec3f(-2.96,0,-2.96),vec3f(2.96,7.78,2.96));
    let len=min(end,b.y)-b.x;
    if(len>0.0){
        let count=ceil(len/0.061);
        let ds=len/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let v=b.x+ds*(f32(i)+0.5);
            let w=jet(o+rd*v,time);
            let a=1.0-exp(-ds*w.w);
            sum+=w.xyz*a*trans;
            trans*=1.0-a;
            if(trans<0.53){end=min(end,v);}
            if(trans<0.008){break;}
        }
        col=col*trans+sum;
    }
    // Ballistic filaments split from the crown and vanish on contact.
    for(var i=0;i<196;i++){
        let k=f32(i);
        let u=fract(time*0.82+hash21(vec2f(k,91.27)));
        let a=fxPolar(k*3.98721+0.413*time);
        let launch=pressure(time-1.22*u-0.53);
        let y0=3.67+1.72*launch;
        let vy=3.13+3.94*hash21(vec2f(k,8.1));
        let y=(1.0-u)*(y0+u*(vy+y0));
        let xz=a*(0.44+u*(1.77+1.76*hash21(vec2f(9.3,k))));
        let p=vec3f(xz.x,y,xz.y);
        let v=vec3f(a.x*2.76,vy-2.0*u*(vy+y0),a.y*2.76);
        let m=fxTrail(o,rd,p,p-0.021*v);
        if(m.z<end && m.x<0.47){
            let width=0.017+0.024*hash21(vec2f(k,17.1));
            col+=vec3f(0.44,0.92,1.0)*fxGlow(m.x,width)*(1.0-0.58*m.y)*sin(3.14159*u);
        }
    }
    return col;
}
