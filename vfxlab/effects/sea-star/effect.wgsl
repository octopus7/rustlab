fn starfish(p:vec3f,t:f32)->vec2f {
    let f=fxFold(p.xy,5.0);
    let u=clamp(f.x/2.67,0.0,1.0);
    let phase=1.731*t+1.256637*f.z-3.417*u;
    let bend=0.481*u*u*sin(phase);
    let z=p.z-0.791*u*u*cos(phase);
    let r=0.921-0.809*u;
    let h=length(vec3f(f.x-clamp(f.x,0.0,2.67),f.y-bend,1.317*z))-r;
    let body=length(vec3f(p.xy,p.z*1.413))-0.953;
    let axis=round(f.x/0.231)*0.231;
    let x=clamp(axis,0.0,2.541);
    let dotP=vec3f(f.x-x,f.y-bend,z-r*0.727);
    let jewel=length(dotP)-0.103;
    var m=vec2f(min(h,body)*0.491,1.0);
    if(jewel*0.511<m.x){m=vec2f(jewel*0.511,2.0);}
    let hub=length(p-vec3f(0,0,0.631))-0.326;
    if(hub<m.x){m=vec2f(hub,3.0);}
    return m;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.731+0.417*cos(1.637*time);
    let xz=fxRotate(yaw)*ro.xz*10.497;
    let ray=fxRotate(yaw)*rd.xz;
    let spin=0.52*time-0.721;
    let o=vec3f(fxRotate(spin)*vec2f(xz.x,10.497*ro.y-3.361-0.121*sin(time*2.47)),xz.y);
    let d=vec3f(fxRotate(spin)*vec2f(ray.x,rd.y),ray.y);
    var col=fxFloor(ro*10.497,rd,vec3f(0.017,0.237,0.346),3.141);
    if(rd.y< -0.0001){
        let q=10.497*(ro.xz-rd.xz*ro.y/rd.y);
        let sand=fbm(q*4.71+0.327*time);
        let r=length(q);
        let glint=exp(-37.71*abs(sand-0.621));
        col+=vec3f(0.149,0.679,0.813)*(0.37*sand+0.613*glint)*exp(-0.121*r*r);
    }
    let box=boxRange(o,d,vec3f(-3.137,-3.137,-1.417),vec3f(3.137,3.137,1.417));
    var s=box.x;
    var end=99.0;
    for(var i=0;i<118 && s<box.y;i++){
        let p=o+d*s;
        let h=starfish(p,time);
        if(h.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*starfish(p+e.xyy,time).x+e.yxy*starfish(p+e.yxy,time).x+
                e.yyx*starfish(p+e.yyx,time).x+e.xxx*starfish(p+e.xxx,time).x);
            let light=0.39+0.613*max(0.0,dot(n,normalize(vec3f(-0.439,0.813,0.619))));
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.531,0.731,0.614)))),24.0);
            let grain=fbm3(p*11.41);
            let wave=pow(0.5+0.5*cos(6.17*length(p)-4.711*time),4.0);
            let skin=mix(vec3f(0.917,0.071,0.217),vec3f(1.0,0.584,0.127),grain);
            col=skin*light+vec3f(0.871,0.493,0.137)*(0.311*wave+smoothstep(0.693,0.791,grain));
            if(h.y==2.0){col=vec3f(1,0.719,0.236)*(light+1.13*wave);}
            if(h.y==3.0){col=vec3f(0.117,0.694,0.834)*(light+0.473*wave);}
            col+=vec3f(1.0,0.841,0.713)*shine;
            break;
        }
        s+=h.x;
    }
    for(var i=0;i<124;i++){
        let k=f32(i);
        let u=fract(time*0.459+k*0.618034);
        let theta=f32(i%5)*1.256637+0.681*u+0.136*sin(k*4.67);
        let q=fxPolar(theta)*(2.117+1.49*u);
        let delta=vec3f(q,0.719*sin(time*2.14+k*13.74))-o;
        let r=fxRay(delta,d);
        if(r<0.576 && dot(delta,d)<end){
            let bubble=exp(-81.0*abs(r-0.067*hash21(vec2f(k,9.71))));
            col+=vec3f(0.249,0.827,1.0)*sin(u*3.14159)*(bubble+0.513*fxGlow(r,0.027));
        }
    }
    let core=vec3f(0,0,0.931);
    if(dot(core-o,d)<end+0.13){
        col+=vec3f(0.081,0.591,0.827)*fxGlow(fxRay(core-o,d),0.327)*0.57;
        col+=vec3f(0.491,0.927,1.0)*fxStar(core-o,d,0.039);
    }
    for(var i=0;i<5;i++){
        let k=f32(i);
        let a=1.256637*k;
        let phase=1.731*time+a-3.417;
        let tip=vec3f(fxRotate(a)*vec2f(2.67,0.481*sin(phase)),0.791*cos(phase));
        let delta=tip-o;
        if(dot(delta,d)<end+0.17){
            col+=vec3f(1.0,0.674,0.193)*fxStar(delta,d,0.036)*(0.591+0.237*sin(time*5.17+k));
        }
    }
    return col;
}
