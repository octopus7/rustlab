// Twenty linked triangles share the exact vertices of an icosahedron.
// Every face has its own release delay and tumble. A single time parameter
// drives both paths so the reverse follows precisely the same path.
fn meridian(index: f32, side: f32) -> vec3f {
    let angle=(index+side*0.5)*fxTau/5.0;
    return vec3f(cos(angle)*0.89442719,(1.0-side*2.0)*0.44721360,sin(angle)*0.89442719);
}

fn tumble(p: vec3f, h: f32, index: f32) -> vec3f {
    let v=fxRotate(h*3.2*sin(index*3.8))*p.xy;
    return vec3f(v.x,fxRotate(h*4.1*cos(index*1.275))*vec2f(v.y,p.z));
}

fn hourShard(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let k=0.5-0.5*cos(fxTau*time/4.9);
    let yaw=fxRotate(-time*0.49);
    let tilt=fxRotate(0.39*sin(time*0.7));
    let eye=ro-fxCenter-vec3f(0,0.03*sin(1.4*time),0);
    let a=yaw*eye.xz;
    let b=yaw*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,eye.y),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let azure=vec3f(0.07,0.52,1.0);
    let gold=vec3f(1.0,0.49,0.10);
    var col=fxFloor(ro,rd,vec3f(0.036,0.18,0.34),0.34);
    var limit=5.0;
    let nucleus=fxBall(o,d,0.079+0.015*k);
    if nucleus.x<nucleus.y {
        let n=normalize(o+d*nucleus.x);
        col=vec3f(1.0,0.45,0.041)*(0.54+0.82*fbm3(3.3*n+time));
        col+=vec3f(0.43,0.97,1.0)*pow(abs(dot(n,d)),3.0);
        limit=nucleus.x;
    }
    var glitter=vec3f(0.0);
    for(var i=0;i<20;i++) {
        let j=f32(i%5);
        let row=i/5;
        let f=f32(i);
        let seed=hash21(vec2f(f,4.1));
        let h=smoothstep(0.055+0.22*seed,0.82+0.13*seed,k);
        let axis=select(0.0,1.0,row>=2);
        let x=meridian(j,axis);
        let y=meridian(j+1.0,axis);
        let bottom=meridian(j+axis,1.0-axis);
        let z=select(bottom,vec3f(0,1.0-2.0*axis,0),row==0 || row==3);
        let center=(x+y+z)/3.0;
        let radius=0.207+0.161*h+0.086*h*seed;
        let pos=center*radius;
        let radius0=0.207-0.081*h;
        let p=pos+tumble((x-center)*radius0,h,f);
        let q=pos+tumble((y-center)*radius0,h,f);
        let r=pos+tumble((z-center)*radius0,h,f);
        let u=q-p;
        let v=r-p;
        let n=normalize(cross(u,v));
        let t=fxPlane(o,d,n,dot(n,p));
        if t>0 && t<limit {
            let w=o+t*d-p;
            let xw=dot(cross(w,v),n)/length(cross(u,v));
            let yw=dot(cross(u,w),n)/length(cross(u,v));
            let border=min(min(xw,yw),1.0-xw-yw);
            if border>=0.0 {
                limit=t;
                let mat=fxBrass(faceForward(n,d,n),d,vec3f(0.044,0.34,0.81));
                let refraction=fbm3(vec3f(xw,yw,t)*5.0+vec3f(time*0.41));
                let etch=abs(border-0.085);
                col=mat*0.81+vec3f(0.062,0.16,0.54)*refraction;
                col+=azure*fxGlow(border,0.014);
                col+=gold*(0.47+0.41*k)*fxGlow(etch,0.007);
                col+=vec3f(0.86,0.94,1.0)*fxGlow(length(vec2f(xw,yw)-0.333),0.028);
            }
        }
        let offset=pos-o;
        let trail=fxTrail(o,d,normalize(pos)*0.072,pos);
        if trail.z<limit {
            let spark=pow(0.5+0.5*sin(28.0*trail.y-time*8.3+f),4.0);
            glitter+=gold*h*spark*fxGlow(trail.x,0.0018)*0.65;
        }
        if dot(offset,d)<limit+0.022 {
            glitter+=azure*h*fxStar(offset,d,0.003);
        }
    }
    let s=fxRay(o,d);
    let aura=fxGlow(s-0.087,0.01)*(0.2+0.57*k);
    // Trace each tick as a segment, so that a low camera also sees
    // the dial edge. Quarter hours get a lit cap and a longer mark.
    var prev=vec3f(0.0);
    for(var j=0; j<=60; j++){
        let u=fxPolar(f32(j)*fxTau/60.0+0.72*time-3.7*k);
        let e=normalize(vec3f(u.x,-u.x*0.2-0.31*u.y,u.y));
        let tip=e*0.388;
        let major=(j%5)==0;
        let tick=fxTrail(o,d,e*select(0.362,0.331,major),tip);
        if j>0 {
            let rail=fxTrail(o,d,prev,tip);
            if rail.z<limit {glitter+=gold*fxGlow(rail.x,0.0015)*0.31;}
            if tick.z<limit {
                glitter+=gold*fxGlow(tick.x,0.002)*select(0.48,0.84,major);
                if major { glitter+=gold*0.71*fxStar(tip-o,d,0.0036); }
            }
        }
        prev=tip;
    }
    let depth=dot(-o,d);
    return col+glitter+gold*aura*smoothstep(depth-0.146,depth-0.07,limit);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(hourShard(ro,normalize(rd+delta),time)+hourShard(ro,normalize(rd-delta),time));
}
