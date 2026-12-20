// Concentric ribs rotate independently. Gate headings are evaluated at
// the exact instants when the traveller crosses each radius.
fn gateAngle(sector: f32, t: f32) -> f32 {
    return 0.53*t+0.62*sector+0.67*sin(sector*2.41)+0.29*sin(1.71*t-1.37*sector);
}

fn maze(p: vec3f, t: f32) -> vec2f {
    let r=length(p.xz);
    let floorDisc=max(abs(p.y+0.031)-0.024,r-0.351)-0.004;
    let bevel=min(length(vec2f(r-0.349,p.y+0.036))-0.016,length(vec2f(r-0.35,p.y))-0.007);
    var hit=vec2f(floorDisc,1.0);
    if bevel<hit.x {hit=vec2f(bevel,2);}
    let sector=clamp(round((r-0.066)/0.053),0.0,5.0);
    let radius=sector*0.053+0.066;
    let turn=fxRotate(-gateAngle(sector,t));
    let q=fxFold(turn*p.xz,3.0+fract(sector*0.5)*2.0);
    let ridge=max(abs(r-radius)-0.0077,abs(p.y-0.033)-0.041);
    let gate=0.023-abs(q.y);
    let wall=max(ridge,gate);
    let post=length(vec2f(q.x-radius,abs(q.y)-0.027))-0.012;
    let crown=max(post,abs(p.y-0.041)-0.044);
    if wall<hit.x {hit=vec2f(wall,3);}
    if crown<hit.x {hit=vec2f(crown,2);}
    return hit;
}

fn driftPoint(t: f32, moment: f32) -> vec3f {
    let age=0.5-0.5*cos(t*0.963);
    let radius=0.038+0.307*age;
    let sector=(radius-0.066)/0.053;
    let k=floor(sector);
    let a=mix(gateAngle(k,moment),gateAngle(k+1.0,moment),smoothstep(0.23,0.77,sector-k));
    let q=fxPolar(a)*radius;
    return vec3f(q.x,0.065+0.012*sin(age*17.0),q.y);
}

fn thoughtMaze(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let tilt=fxRotate(-0.72-0.15*cos(time*1.62));
    let roll=fxRotate(0.29*time);
    let plane=tilt*vec2f(ro.y-0.319,ro.z);
    let vector=tilt*rd.yz;
    let u=roll*vec2f(ro.x,plane.y);
    let v=roll*vec2f(rd.x,vector.y);
    let o=vec3f(u.x,plane.x,u.y);
    let d=vec3f(v.x,vector.x,v.y);
    let gold=vec3f(1.0,0.60,0.22);
    let green=vec3f(0.083,0.84,0.66);
    var color=fxFloor(ro,rd,vec3f(0.03,0.15,0.11),0.38);
    var depth=6.0;
    let bounds=boxRange(o,d,vec3f(-0.374,-0.064,-0.374),vec3f(0.374,0.087,0.374));
    var t=bounds.x;
    for(var i=0;i<137 && t<bounds.y;i++){
        let p=o+d*t;
        let h=maze(p,time);
        if h.x<0.00035 {
            depth=t;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*maze(p+e.xyy,time).x+e.yyx*maze(p+e.yyx,time).x
                +e.yxy*maze(p+e.yxy,time).x+e.xxx*maze(p+e.xxx,time).x);
            let cloud=fbm3(p*35.0);
            if h.y<1.5 {
                color=vec3f(0.039,0.071,0.124)+green*0.074*cloud;
                color+=green*0.67*fxGlow(length(p.xz)-0.039,0.003);
                if p.y< -0.046 {
                    let r=length(p.xz);
                    let index=clamp(round((r-0.066)/0.053),0.0,5.0);
                    let gate=fxFold(fxRotate(-gateAngle(index,time))*p.xz,3.0+fract(index*0.5)*2.0);
                    let ring=abs(r-0.066-index*0.053);
                    let outline=abs(abs(gate.y)-0.022)+ring;
                    color+=gold*fxGlow(outline,0.008);
                    color+=green*fxGlow(ring,0.0027)*smoothstep(0.019,0.026,abs(gate.y));
                    color+=gold*fxGlow(r-0.35,0.005);
                    let echo=driftPoint(time,time);
                    color+=gold*fxGlow(length(p.xz-echo.xz),0.016);
                }
            } else if h.y<2.5 {
                color=fxBrass(n,d,gold)+gold*0.10;
            } else {
                let inlay=0.71+0.29*cos(22.1*cloud+4.8*p.z);
                color=fxBrass(n,d,green*inlay)*0.87+green*inlay*0.18;
                color+=gold*fxGlow(p.y-0.069,0.0018)*0.71;
            }
            break;
        }
        t+=h.x*0.73;
    }
    var prev=driftPoint(time,time);
    if dot(prev-o,d)<depth {
        color+=vec3f(1.0,0.84,0.32)*fxStar(prev-o,d,0.0135);
    }
    for(var j=1;j<=32;j++){
        let age=f32(j)/32.0;
        let p=driftPoint(time-age*1.23,time);
        let s=fxTrail(o,d,prev,p);
        if s.z<depth && distance(p,prev)<0.13 {
            color+=gold*fxGlow(s.x,0.0058*(1.0-age*0.67))*(1.0-age);
        }
        prev=p;
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(thoughtMaze(ro, normalize(rd+offset), time) + thoughtMaze(ro, normalize(rd-offset), time));
}
