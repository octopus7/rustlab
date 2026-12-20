// Both valves rotate about the same hinge. Ribs radiate from that hinge
// and terminate in a scalloped lip trimmed with a ribbon of gold.
fn valve(p:vec3f, signY:f32) -> vec3f {
    let xz=p.xz*vec2f(0.89,1.0);
    let a=atan2(xz.x,xz.y+0.00001);
    let r=length(xz);
    let rib=cos(19.0*a);
    let fan=clamp(0.5+0.5*cos(min(3.14159,2.21*abs(a))),0.0,1.0);
    let outer=4.29*sqrt(fan)+0.112*rib;
    let f=r/max(outer,0.1);
    let shell=0.66*sin(3.14159*clamp(f,0.0,1.0))*fan+0.11*rib*smoothstep(0.0,1.37,r);
    let seam=r-outer;
    let h=p.y-signY*shell;
    let d=max(max(abs(h)-0.091,seam),-p.z-0.19);
    return vec3f(0.33*d,select(1.0,2.0,seam > -0.096),rib);
}
fn pearlPos(t:f32)->vec3f {
    return vec3f(0,2.86+0.31*sin(t*1.83),0.73);
}
fn shellMap(p:vec3f,t:f32)->vec3f {
    let q=p-vec3f(0,1.05,-1.92);
    let body=valve(q,-1.0);
    let lid=valve(vec3f(q.x,fxRotate(1.31+0.22*sin(1.83*t))*q.yz),1.0);
    var hit=select(body,lid,lid.x<body.x);
    let ball=length(p-pearlPos(t))-1.086;
    if(ball<hit.x){hit=vec3f(ball,3.0,0.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*9.7;
    let heart=pearlPos(time);
    var col=fxFloor(o,rd,vec3f(0.018,0.103,0.19),3.21);
    if(rd.y< -0.0001){
        let q=o.xz-rd.xz*o.y/rd.y;
        let r=length(q);
        let n=fbm(q*3.3-time*0.17);
        let ring=cos(13.0*r+4.5*n-time*4.8);
        col+=vec3f(0.14,0.83,0.92)*exp(-0.126*r*r)*(n*pow(0.5+0.5*ring,5.0)+0.11);
    }
    let span=boxRange(o,rd,vec3f(-3.4,0,-3.61),vec3f(3.4,5.67,2.71));
    var s=span.x;
    var end=100.0;
    for(var i=0;i<123 && s<span.y;i++){
        let p=o+rd*s;
        let m=shellMap(p,time);
        if(m.x<0.003){
            end=s;
            let e=vec2f(0.006,-0.006);
            let n=normalize(e.xyy*shellMap(p+e.xyy,time).x+e.yxy*shellMap(p+e.yxy,time).x+
                e.yyx*shellMap(p+e.yyx,time).x+e.xxx*shellMap(p+e.xxx,time).x);
            let r=reflect(rd,n);
            let edge=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.0);
            let spec=pow(max(0.0,dot(r,normalize(vec3f(-0.66,0.61,0.54)))),16.0);
            let lit=max(0.0,dot(n,normalize(vec3f(-0.4,0.79,0.6))));
            if(m.y>2.5){
                let film=sin(6.6*r.y+3.9*r.x+time+4.8*noise3(n*2.4));
                let silk=mix(vec3f(0.49,0.91,0.99),vec3f(1.0,0.66,0.92),0.5+0.5*film);
                col=silk*(0.64+0.29*lit)+vec3f(0.91,0.92,0.83)*(spec+0.55*edge+0.3*exp(-10.0*abs(r.y+0.19)));
            } else if(m.y>1.5) {
                col=fxBrass(n,rd,vec3f(1.0,0.66,0.34));
            } else {
                let nacre=mix(vec3f(0.247,0.053,0.19),vec3f(0.91,0.472,0.303),0.48+0.45*m.z);
                let glimmer=max(dot(n,normalize(heart-p)),0.0);
                col=nacre*(0.481+0.613*lit)+vec3f(0.172,0.344,0.528)*glimmer+vec3f(1.0,0.87,0.72)*(0.74*spec+0.42*edge);
            }
            break;
        }
        s+=max(m.x,0.003);
    }
    let glint=fxStar(heart-o+vec3f(-0.34,0.49,0.796),rd,0.047);
    col+=vec3f(1.0,0.91,0.77)*glint*(0.34+0.28*sin(3.01*time));
    let aura=fxRay(heart-o,rd);
    col+=vec3f(0.52,0.79,1.0)*0.21*exp(-0.99*aura*aura);
    for(var i=0;i<87;i++){
        let k=f32(i);
        let u=fract(0.21*time+0.618034*k);
        let angle=5.86*u+0.547*time+0.67*sin(k*23.31)+3.141593*f32(i%2);
        let xz=(2.58-1.3*u+0.47*sin(k*41.9))*fxPolar(angle);
        let p=vec3f(xz.x,0.37+5.93*u,xz.y);
        let d=fxRay(p-o,rd);
        if(dot(p-o,rd)>end || d>0.7){continue;}
        let rad=0.024+0.102*pow(hash21(vec2f(k,7.9)),2.0);
        let rim=exp(-81.0*abs(d-rad));
        let shine=fxStar(p-o+vec3f(-rad*0.51,rad*0.62,0),rd,0.018);
        col+=(vec3f(0.316,0.815,0.98)*rim+vec3f(1.0,0.88,0.57)*shine*0.57)*sin(3.14159*u);
    }
    return col;
}
