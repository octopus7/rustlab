// A steep body pitch and a delayed tail beat drive the upstream stroke.
fn space(p:vec3f,t:f32)->vec3f {
    let e=fxRotate(0.68+0.18*sin(1.77*t))*p.xz;
    let lift=3.32+0.54*sin(t*2.16);
    let slope=0.93+0.24*cos(t*2.16);
    let xy=fxRotate(-slope)*vec2f(e.x-0.27,p.y-lift);
    return vec3f(xy,e.y-0.594);
}
fn ell(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn fish(p:vec3f,t:f32)->vec2f {
    let k=clamp((1.12-p.x)/3.42,0.0,1.0);
    let bend=0.49*k*k*sin(5.68*t+2.73*p.x)-0.36*k*k;
    let v=vec3f(p.x,p.y,p.z-bend);
    let q=vec3f(v.x,v.y,abs(v.z));
    let taper=clamp(0.872+0.276*q.x,0.41,1.04);
    let body=ell(v-vec3f(0.118,0,0),vec3f(1.54,0.635*taper,0.516*taper));
    let socket=length(q-vec3f(1.156,0.135,0.357))-0.109;
    var hit=vec2f(body,1.0);
    if(socket<hit.x){hit=vec2f(socket,2.0);}
    // Forked tail, dorsal ridge, and a pair of translucent side fins.
    let tailUV=fxRotate(0.585)*(vec2f(q.x,abs(q.y))-vec2f(-1.733,0.285));
    let tail=ell(vec3f(tailUV,v.z),vec3f(0.917,0.241,0.115));
    let dorsal=ell(vec3f(fxRotate(0.13)*(q.xy-vec2f(-0.175,0.47)),v.z),vec3f(0.82,0.278,0.089));
    let flipper=fxRotate(0.64+0.173*sin(5.68*t))*(q.xz-vec2f(0.193,0.642));
    let fin=ell(vec3f(flipper,q.y+0.145-0.164*flipper.x),vec3f(0.729,0.237,0.106));
    let membrane=min(tail,min(fin,dorsal));
    if(membrane<hit.x){hit=vec2f(membrane,3.0);}
    return vec2f(0.72*hit.x,hit.y);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*9.41;
    var col=studio(rd);
    var end=100.0;
    if(rd.y< -0.0001){
        let q=o.xz-rd.xz*o.y/rd.y;
        let r=length(q);
        let n=fbm(q*vec2f(3.71,5.43)-0.21*time);
        let pattern=0.5+0.5*cos(12.1*r+5.54*n-3.36*time);
        let mask=1.0-smoothstep(2.45,4.23,r+0.293*n);
        col+=(vec3f(0.016,0.179,0.27)*(0.58+n)+vec3f(0.077,0.72,0.847)*n*pow(pattern,7.0))*mask;
    }
    // The fall bows outward as it strikes the pool. Independent sheets
    // overlap in depth, each carrying its own streaks of white foam.
    let axis=vec3f(0.628793,0,0.777573);
    for(var j=0;j<31;j++){
        let z=-1.74+0.033*f32(j);
        let s=fxPlane(o,rd,axis,z);
        let p=o+rd*s;
        let x=dot(p,vec3f(axis.z,0,-axis.x));
        if(s<0.0 || p.y<0.0 || p.y>6.4 || abs(x)>3.7){continue;}
        let q=vec3f((x-0.43*cos(p.y*0.76))*5.67,p.y*1.23+time*5.97,z*3.74);
        let n=fbm3(q);
        let h=5.73-0.77*x*x+1.11*(n-0.413);
        let froth=smoothstep(0.49,0.837,n+0.28*exp(-p.y*2.31));
        let fade=smoothstep(0.0,0.91,h-p.y)*smoothstep(0.0,0.23,p.y);
        let fall=mix(vec3f(0.016,0.235,0.427),vec3f(0.39,0.868,1.0),froth);
        col=mix(col,fall,fade*n*0.217);
    }
    for(var i=0;i<61;i++){
        let k=f32(i);
        let u=fract(1.27*time+0.618034*k);
        let x=4.51*(hash21(vec2f(k,63.4))-0.5);
        let xz=fxRotate(-0.68)*vec2f(x,-1.29+1.26*u);
        let p=vec3f(xz.x,0.042+u*(1.0-u)*(0.94+1.86*hash21(vec2f(k,21.1))),xz.y);
        col+=vec3f(0.138,0.52,0.795)*fxGlow(fxRay(p-o,rd),0.059)*(1.0-u);
    }
    {
        let org=space(o,time);
        let d=normalize(space(o+rd,time)-org);
        let bounds=boxRange(org,d,vec3f(-2.71,-1.05,-1.39),vec3f(1.74,1.05,1.39));
        var s=bounds.x;
        let phase=time;
        let accent=vec3f(1.0,0.305,0.049);
        for(var i=0;i<114 && s<min(end,bounds.y);i++){
            let p=org+d*s;
            let hit=fish(p,phase);
            if(hit.x<0.0028){
                end=s;
                let e=vec2f(0.004,-0.004);
                let n=normalize(e.xyy*fish(p+e.xyy,phase).x+e.yxy*fish(p+e.yxy,phase).x+
                    e.yyx*fish(p+e.yyx,phase).x+e.xxx*fish(p+e.xxx,phase).x);
                let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),2.1);
                let light=0.47+0.51*max(0.0,dot(n,normalize(vec3f(0.41,0.77,0.35))));
                let glint=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.31,0.827,0.47)))),21.0);
                if(hit.y<1.5){
                    let pigment=fbm3(p*vec3f(1.84,1.44,2.31));
                    let row=floor(8.6*p.y);
                    let uv=fract(vec2f(p.x*6.61+0.5*row,8.6*p.y))-0.5;
                    let scale=exp(-13.0*abs(length(uv)-0.47))*(1.0-smoothstep(0.0,0.7,p.x));
                    let paint=mix(vec3f(0.944,0.899,0.796),accent,smoothstep(0.394,0.53,pigment+0.17*p.y));
                    col=paint*(light+0.12*scale)+vec3f(1.0,0.912,0.74)*(0.73*glint+0.56*edge+0.083*scale);
                } else if(hit.y<2.5) {
                    col=vec3f(0.017,0.024,0.057)+vec3f(1.0,0.748,0.34)*edge+vec3f(1)*glint;
                } else {
                    let ray=pow(0.5+0.5*cos(34.3*atan2(abs(p.y)+0.37*abs(p.z),p.x-0.81)),5.0);
                    col=accent*(0.62+0.48*light)+vec3f(1.0,0.85,0.54)*(0.54*ray+0.64*edge);
                }
                break;
            }
            s+=hit.x;
        }
        // The streamers stretch to the pool as the fish rises.
        for(var w=0;w<5;w++){
            let offset=f32(w)-2.0;
            var last=vec3f(0);
            var best=vec2f(99,0);
            for(var i=0;i<=23;i++){
                let u=f32(i)/23.0;
                let theta=0.93+0.24*cos(time*2.16);
                let h=3.32+0.54*sin(time*2.16)-1.63*sin(theta);
                let x=0.27-1.63*cos(theta)-1.18*u+0.22*sin(5.11*u-time*3.5);
                let xz=fxRotate(-0.68-0.18*sin(1.77*time))*vec2f(x,0.52+0.193*offset+0.34*cos(u*5.12+time*3.13));
                let p=vec3f(xz.x,h*(1.0-u),xz.y);
                let m=fxTrail(o,rd,last,p);
                if(i>0 && m.z<end && m.x<best.x){best=vec2f(m.x,u);}
                last=p;
            }
            col+=vec3f(0.113,0.683,0.937)*fxGlow(best.x,0.031+0.017*(2.0-abs(offset)))*(1.0-best.y)*0.66;
        }
    }
    for(var i=0;i<82;i++){
        let k=f32(i);
        let u=fract(0.284*time+0.618034*k);
        let xz=fxPolar(k*5.43+time*0.34)*(1.17+1.97*hash21(vec2f(k,13.8)));
        let delta=vec3f(xz.x,5.82*u,xz.y)-o;
        let r=fxRay(delta,rd);
        if(dot(delta,rd)<end && r<0.72){
            let size=0.018+0.057*hash21(vec2f(k,3.7));
            if(i%6==0){col+=vec3f(0.72,0.92,1.0)*fxStar(delta,rd,0.027)*sin(u*3.14159);}
            col+=vec3f(0.411,0.851,1.0)*sin(u*3.14159)*(0.63*exp(-93.0*abs(r-size))+0.39*fxGlow(r,0.026));
        }
    }
    return col;
}
