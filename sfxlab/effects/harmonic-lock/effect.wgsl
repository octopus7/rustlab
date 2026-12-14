// The two vibrating tines drive a standing wave. A glowing Lissajous
// figure sweeps between them and locks onto a new pattern at each chord.
fn fork(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let phase=sin(t*28.0);
    let range=clamp((q.y+0.048)/0.351,0.0,1.0);
    let vibration=0.009*range*range*phase;
    let arm=fxBox(q-vec3f(0.12+vibration,0.138,0),vec3f(0.014,0.156,0.013))-0.007;
    let bend=length(vec2f(length(q.xy-vec2f(0,-0.019))-0.12,q.z))-0.0208;
    let arch=max(bend,q.y+0.018);
    let neck=max(length(q.xz)-0.019,abs(q.y+0.208)-0.067);
    let tip=length(q-vec3f(0,-0.286,0))-0.031;
    let silver=min(min(arm,arch),min(neck,tip));
    let collar=max(length(q.xz)-0.029,abs(abs(q.y+0.207)-0.058)-0.008);
    let gap=abs(fract((q.y+0.225)*52.0)-0.5);
    let twist=max(length(q.xz)-0.019-0.006*(1.0-gap),abs(q.y+0.208)-0.053);
    let weight=fxBox(q-vec3f(0.12+vibration,0.272,0),vec3f(0.021,0.024,0.019))-0.005;
    let jewel=length(vec3f(q.x-0.12-vibration,q.y-0.272,abs(q.z)-0.024))-0.012;
    let gold=min(min(weight,collar),twist);
    if jewel<min(silver,gold) {return vec2f(jewel,3);}
    return select(vec2f(silver,1),vec2f(gold,2),gold<silver);
}

fn figure(a: f32, t: f32) -> vec3f {
    let phase=0.49+0.5*sin(t*1.21);
    let q=vec2f(cos(3.0*a+2.0*phase),sin(2.0*a+4.0*phase));
    let tip=fxRotate(0.47*sin(2.0*t))*q;
    let radial=fxPolar(a*5.0+t*2.1);
    return vec3f(0.068*tip.x,0.101+0.124*cos(2.0*a+0.54*t),0.129*tip.y+radial.x*0.035);
}

fn attune(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(time*0.32-0.5);
    let tilt=fxRotate(-0.18+0.08*sin(time*2.1));
    let eye=ro-fxCenter-vec3f(0,0.025+0.016*sin(time*2.8),0);
    let a=turn*eye.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,eye.y),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.58,0.14);
    let ink=vec3f(0.06,0.95,0.71);
    let violet=vec3f(0.46,0.19,0.93);
    var col=fxFloor(ro,rd,ink*0.1,0.266);
    var stop=10.0;
    let domain=boxRange(o,d,vec3f(-0.18,-0.33,-0.059),vec3f(0.18,0.32,0.059));
    var t=domain.x;
    for(var i=0;i<81 && t<domain.y;i++){
        let p=o+d*t;
        let s=fork(p,time);
        if s.x<0.00041 {
            stop=t;
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*fork(p+e.xyy,time).x+e.yyx*fork(p+e.yyx,time).x
                        +e.yxy*fork(p+e.yxy,time).x+e.xxx*fork(p+e.xxx,time).x);
            col=fxBrass(n,d,select(vec3f(0.64,0.74,0.91),gold,s.y>1.5));
            if s.y>2.5 {col=fxBrass(n,d,ink)+ink*0.38;}
            let stripe=fxGlow(abs(p.x)-0.12-0.009*pow(clamp((p.y+0.048)/0.351,0.0,1.0),2.0)*sin(28.0*time),0.00168);
            if p.y>0.0 && p.y<0.226 {col+=ink*stripe*(0.54+0.45*sin(time*8.1-p.y*24.0));}
            break;
        }
        t+=s.x*0.89;
    }
    var prev=figure(0.0,time);
    var sub=vec3f(0.0);
    for(var i=1;i<=156;i++){
        let angle=f32(i)*fxTau/156.0;
        let point=figure(angle,time);
        let ray=fxTrail(o,d,prev,point);
        if ray.z<stop {
            let a1=(f32(i)-1.0+ray.y)*fxTau/156.0;
            let shine=pow(0.5+0.5*cos(3.0*a1-time*3.7),5.0);
            let accent=mix(ink,violet,0.5+0.5*cos(a1+time*1.17));
            sub=max(sub,(0.52+0.75*shine)*accent*fxGlow(ray.x,0.0029+0.002*shine));
        }
        prev=point;
    }
    col+=sub;
    for(var i=0;i<64;i++) {
        let k=f32(i);
        let phase=k*fxTau/64.0+time*1.23;
        let speed=hash21(vec2f(k,5.1));
        let p=figure(phase,time)+vec3f(cos(phase*9.0),sin(k*2.8),sin(phase*9.0))*0.024;
        let ray=p-o;
        let trail=sin(phase*4.0+time*2.2);
        if dot(ray,d)<stop {
            let bright=fxGlow(fxRay(ray,d),0.00154+0.00142*speed);
            col+=mix(ink,gold,speed)*bright*trail*trail;
        }
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let spike=vec3f(side*(0.12+0.009*sin(time*28.0)),0.274,0.0);
        let z=fxPlane(o,d,vec3f(0,0,1),0.0);
        if z>0 && z<stop {
            let p=o+z*d;
            let delta=p.xy-spike.xy;
            for(var k=0;k<3;k++){
                let h=fract(time*0.78+f32(k)/3.0);
                let arc=fxGlow(length(delta*vec2f(1.0,1.43))-0.191*h,0.0026);
                let cut=smoothstep(0.006,0.079,side*delta.x);
                col+=ink*cut*arc*(1.0-h);
            }
        }
        let hit=spike-o;
        if dot(hit,d)<stop+0.06 {col+=ink*fxGlow(fxRay(hit,d),0.039)*0.25;}
    }
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0 && floorT<stop {
        let r=length((ro+rd*floorT).xz);
        let age=fract(time*1.56);
        col+=ink*0.41*fxGlow(r-0.32*age,0.0045)*sin(age*3.14159);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(attune(ro,normalize(rd+0.23*(du+dv)),time)
             + attune(ro,normalize(rd-0.23*(du+dv)),time));
}
