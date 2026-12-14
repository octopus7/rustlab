// Faceted talons point inward while the smaller, vertical crystal counterturns.
fn markShape(p: vec3f, time: f32, closed: f32) -> vec2f {
    let uv=fxRotate(-time*0.34)*p.xy;
    let s=fxFold(uv,4.0);
    let bias=cos(3.141593*s.z)*0.041;
    let v=vec3f(s.x-(0.197+0.067*closed),abs(s.y),p.z-bias);
    let wedge = (abs(v.x-v.y*0.83)-0.040+0.17*v.y)*0.69;
    let line = max(wedge, v.y-0.104);
    let chevron=max(line,(abs(v.z)+0.22*v.y-0.041)+0.25*line);
    let edge=max(abs(line)-0.006,abs(v.z)-0.021)-0.0018;
    let gem=fxFold(fxRotate(1.83*time)*p.xz,6.0);
    let crystal=(gem.x+0.65*abs(p.y)-0.093)*0.81;
    var hit=vec2f(crystal,1);
    if chevron<hit.x {hit=vec2f(chevron,2);}
    if edge<hit.x {hit=vec2f(edge,3);}
    return hit;
}

fn markRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let closed=pow(0.5+0.5*sin(3.1*time),1.9);
    let phase=1.0-closed;
    let rot=fxRotate(0.31*sin(1.64*time)-0.24);
    let center=vec3f(0,0.31+0.022*sin(time*2.12),0);
    let q=rot*(ro-center).xz;
    let w=rot*rd.xz;
    let o=vec3f(q.x,ro.y-center.y,q.y);
    let d=vec3f(w.x,rd.y,w.y);
    let red=vec3f(1.0,0.026,0.113);
    let hot=vec3f(1.0,0.63,0.35);
    var col=fxFloor(ro,rd,red*(0.09+0.16*phase),0.27);
    var stop=5.0;
    let domain=fxBall(o,d,0.49);
    var t=domain.x;
    for (var i=0;i<94 && t<domain.y;i++){
        let p=o+d*t;
        let h=markShape(p,time,closed);
        if h.x<0.00048{
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*markShape(p+e.xyy,time,closed).x+e.yyx*markShape(p+e.yyx,time,closed).x
                    +e.yxy*markShape(p+e.yxy,time,closed).x+e.xxx*markShape(p+e.xxx,time,closed).x);
            let facing=max(0.0,dot(-d,n));
            stop=t;
            if h.y==1.0 {
                let light=reflect(d,n);
                let ridge=fxFold(fxRotate(1.83*time)*p.xz,6.0);
                let facets=min(abs(p.y),abs(abs(ridge.y)-ridge.x*0.57735));
                let core=fxRay(-o,d);
                col=red*(0.51+0.42*light.x+0.26*light.y);
                col+=hot*(0.42*fxGlow(facets,0.0018)+0.85*fxGlow(core,0.023));
                col+=vec3f(0.17,0.02,0.26)*(1.0-facing);
            }else if h.y==2.0{
                let sector=fxFold(fxRotate(-time*0.34)*p.xy,4.0);
                let u=sector.x-(0.197+0.067*closed)-abs(sector.y)*0.83;
                col=red*(0.44+0.56*facing);
                col+=hot*(0.69*fxGlow(u,0.004)+0.14*facing);
            }else{
                col=fxBrass(n,d,vec3f(0.96,0.56,0.23));
            }
            break;
        }
        t+=max(0.00028,h.x*0.78);
    }
    for(var i=0;i<3;i++){
        let angle=f32(i)*fxTau/3.0+time*0.83;
        let n=normalize(vec3f(cos(angle)*0.57,sin(angle)*0.57,1.0));
        let x=normalize(cross(n,vec3f(0,1,0)));
        let y=cross(n,x);
        let depth=fxPlane(o,d,n,0);
        if depth<0.0 || depth>stop {continue;}
        let pos=o+d*depth;
        let r=length(pos);
        let a=atan2(dot(pos,y),dot(pos,x))-time*1.67;
        let sweep=pow(0.5+0.5*cos(a*2.0),2.0);
        let intensity=fxGlow(r-0.157-closed*0.018,0.0020)*(0.27+sweep);
        col+=mix(red,hot,sweep*0.52)*intensity*0.74;
    }
    let d0=fxRay(-o,d);
    col+=red*phase*fxGlow(d0,0.12)*0.34;
    col+=hot*pow(phase,8.0)*fxStar(-o,d,0.022)*0.91;
    for(var i=0;i<36;i++){
        let k=f32(i);
        let u=fract(k*0.61+time*0.73);
        let a=k*2.4+time*0.81;
        let v=vec3f(fxPolar(a),sin(k)*0.6);
        let pointA=v*(0.37-0.25*u);
        let pointB=pointA+v*0.028;
        let s=fxTrail(o,d,pointA,pointB);
        if s.z<stop && s.x<0.03 {
            col+=mix(red,hot,0.46)*fxGlow(s.x,0.0021)*sin(3.14159*u)*(1.0-s.y);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (markRay(ro, normalize(rd + diagonal), time)
                + markRay(ro, normalize(rd - diagonal), time));
}
