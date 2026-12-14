const enamel=vec3f(0.76,0.038,0.016);
const gold=vec3f(1.0,0.565,0.087);
const turquoise=vec3f(0.054,0.71,0.63);

fn drum(p:vec3f)->vec3f {
    let r=length(p.xz);
    let y=abs(p.y);
    let f=fxFold(p.xz,12.0);
    let body=max(f.x-0.156,y-0.149);
    let bands=max(r-0.171,abs(y-0.119)-0.023);
    let lip=length(vec2f(r-0.171,abs(abs(y-0.119)-0.023)))-0.006;
    let cap=max(r-0.152+2.17*(y-0.151),abs(y-0.174)-0.026);
    let collar=max(r-0.106,abs(y-0.191)-0.006);
    let axle=max(r-0.027,y-0.278);
    var hit=vec3f(body,1,0);
    let rim=min(min(lip,axle),collar);
    if rim<hit.x {hit=vec3f(rim,2,0);}
    if bands<hit.x {hit=vec3f(bands,3,0);}
    if cap*0.42<hit.x {hit=vec3f(cap*0.42,4,0);}
    let pearl=length(vec2f(r,y-0.269))-0.042;
    if pearl<hit.x {hit=vec3f(pearl,5,0);}
    let stud=length(vec3f(f.x-0.165,f.y,y-0.117))-0.015;
    if stud<hit.x {hit=vec3f(stud,5,0);}
    let grain=abs(f.y+0.015*sin(f.z*3.8)-0.13*p.y);
    let curl=abs(length(vec2f(f.y,p.y-0.025))-0.022);
    let notch=abs(p.y+0.033+0.58*f.y);
    let arch=abs(p.y-0.054+0.52*abs(f.y));
    let variant=hash21(vec2f(f.z,1.2));
    let bend=abs(abs(f.y)+0.52*abs(p.y)-0.029);
    let eye=abs(length(vec2f(f.y+0.006,p.y+0.027))-0.017);
    let crown=select(curl,arch,variant>0.47);
    let hook=select(notch,eye,variant>0.69);
    let leg=select(max(grain,abs(p.y)-0.052),bend,variant>0.27 && variant<0.69);
    let mark=min(leg,min(crown,hook));
    let glyph=max(abs(f.x-0.157)-0.0034,max(mark-0.003,abs(f.y)-0.031));
    if glyph<hit.x {hit=vec3f(glyph,6,f.z);}
    return vec3f(hit.x*0.73,hit.yz);
}

fn invocation(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let rate=2.21-1.48*cos(1.57*t);
    let phase=2.21*t-0.943*sin(1.57*t);
    let tilt=fxRotate(0.16*cos(2.74*t));
    let spin=fxRotate(phase-1.19);
    let a=tilt*vec2f(ro.x,ro.y-0.325);
    let b=tilt*rd.xy;
    let x=spin*vec2f(a.x,ro.z);
    let y=spin*vec2f(b.x,rd.z);
    let o=vec3f(x.x,a.y,x.y);
    let d=vec3f(y.x,b.y,y.y);
    var col=fxFloor(ro,rd,enamel*0.14,0.31);
    let zone=boxRange(o,d,vec3f(-0.184,-0.315,-0.184),vec3f(0.184,0.315,0.184));
    var k=zone.x;
    var depth=8.0;
    for(var j=0;j<101 && k<zone.y;j++){
        let p=o+d*k;
        let hit=drum(p);
        if hit.x<0.00038 {
            depth=k;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*drum(p+e.xyy).x+e.yyx*drum(p+e.yyx).x+e.yxy*drum(p+e.yxy).x+e.xxx*drum(p+e.xxx).x);
            let sector=fxFold(p.xz,12.0);
            let theta=atan2(p.z,p.x);
            let metal=fxBrass(n,d,gold);
            let grain=noise3(p*128.0);
            let hot=pow(0.5+0.5*cos(theta-phase+1.4),6.0);
            col=fxBrass(n,d,enamel)*(0.52+0.27*grain)+enamel*0.18;
            if abs(sector.y)>0.036 || abs(abs(p.y)-0.078)<0.002 {col=metal;}
            if hit.y>1.5 {col=metal+gold*0.056;}
            if hit.y>2.5 {
                let edge=abs(abs(p.y)-0.119+0.014*sin(24.0*theta));
                col=metal*0.61;
                if edge>0.004 {col=turquoise*0.56;}
            }
            if hit.y>3.5 {col=metal*(0.72+0.26*cos(36.0*theta));}
            if hit.y>4.5 {col=fxBrass(n,d,turquoise)+turquoise*(0.21+0.26*hot);}
            if hit.y>5.5 {col=metal+gold*(0.46+hot);}
            break;
        }
        k+=0.81*hit.x;
    }
    let speed=clamp((rate-0.73)/2.96,0.0,1.0);
    let lengthArm=0.166;
    let origin=vec3f(0.167,0.119,0);
    let phi=0.37+0.94*speed;
    let axis=normalize(vec3f(sin(phi),-cos(phi),0.23));
    let end=origin+axis*lengthArm;
    let line=fxTrail(o,d,origin,end);
    if line.z<depth && line.x<0.0038 {
        col=gold*(0.73+0.28*cos(line.y*96.0));
        depth=line.z;
    }
    let bead=fxBall(o-end,d,0.029);
    if bead.y>bead.x && bead.x<depth {
        depth=bead.x;
        let n=normalize(o+d*depth-end);
        col=fxBrass(n,d,gold)+gold*0.24;
    }
    if dot(end-o,d)<depth+0.031 {col+=gold*fxStar(end-o,d,0.0045+0.002*speed);}
    for(var i=0;i<49;i++){
        let f=f32(i);
        let q=fract(t*0.461+f*0.618034);
        let v=fxPolar(f*2.4-q*3.1)*(0.184+0.129*q);
        let p=vec3f(v.x,0.43*q-0.182,v.y);
        if dot(p-o,d)<depth {
            col+=mix(turquoise,gold,q)*fxGlow(fxRay(p-o,d),0.0028)*sin(q*3.14159)*(0.47+speed);
        }
    }
    for(var i=0;i<9;i++){
        let f=f32(i);
        let u=fract(t*0.37+f*0.413);
        let axis=fxPolar(f*2.396-2.93*u);
        let n=vec3f(axis.x,0,axis.y);
        let slip=n*(0.186+u*0.154)+vec3f(0,0.215*u-0.093,0);
        let k=fxPlane(o-slip,d,n,0.0);
        if k>0.0 && k<depth {
            let p=o+d*k-slip;
            let local=vec2f(dot(p,vec3f(-axis.y,0,axis.x)),p.y);
            let mark=abs(abs(local.x)+0.54*abs(local.y)-0.013);
            let line=max(abs(local.x),abs(local.y)-0.036);
            let rune=min(mark,line);
            col+=mix(gold,turquoise,u)*fxGlow(rune,0.00141)*sin(u*3.14159)*(0.37+0.38*speed);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(invocation(ro,normalize(rd+v),time)+invocation(ro,normalize(rd-v),time));
}
