// All four folded fingers share a palm but retain different lengths.
// Local X runs from the pinky to the thumb.
fn bevelBox(p:vec3f,w:vec3f,b:f32)->f32{
    let d=abs(p)-w;
    let bevel=max(max(d.x+d.y,d.x+d.z),d.y+d.z);
    return max(max(d.x,max(d.y,d.z)),0.707*(bevel+b));
}

fn knuckle(p:vec3f)->vec2f{
    let wedge=p.x*0.07;
    let palm=bevelBox(p-vec3f(-0.014,-0.073,-0.025),vec3f(0.165,0.125+wedge,0.089),0.033);
    let r=fxFold(p.xz,8.0).x;
    let forearm=max((r-0.126-0.083*(p.y+0.27))*0.87,p.y+0.089);
    var hit=vec2f(min(palm,forearm),1);
    let cuff=max(abs(p.y+0.218)-0.031,r-0.151);
    let guard=max(abs(p.y+0.327)-0.044,r-0.143);
    if min(cuff,guard)<hit.x {hit=vec2f(min(cuff,guard),2);}
    for(var j=0;j<4;j++){
        let k=f32(j);
        let h=0.007*k-0.011*(k-1.8)*(k-1.8);
        let q=p-vec3f((k-1.5)*0.086-0.014,h,0.043);
        let first=bevelBox(q-vec3f(0,0.052,-0.039),vec3f(0.039,0.057,0.089),0.019);
        let roll=fxRotate(-0.22)*q.yz;
        let end=bevelBox(vec3f(q.x,roll)-vec3f(0,-0.014,0.053),vec3f(0.039,0.059,0.046),0.013);
        let pad=bevelBox(q-vec3f(0,-0.046,0.021),vec3f(0.038,0.034,0.041),0.014);
        let finger=min(min(first,end),pad);
        if finger<hit.x {hit=vec2f(finger,1);}
        let stripe=bevelBox(q-vec3f(0,0.066,0.058),vec3f(0.032,0.015,0.018),0.008);
        if stripe<hit.x {hit=vec2f(stripe,3);}
    }
    let q=p-vec3f(0.158,-0.086,0.068);
    let base=bevelBox(vec3f(fxRotate(-0.21)*q.xy,q.z),vec3f(0.061,0.074,0.077),0.033);
    let tip=p-vec3f(0.097,-0.026,0.159);
    let thumb=bevelBox(vec3f(fxRotate(0.39)*tip.xy,tip.z),vec3f(0.097,0.049,0.033),0.026);
    if min(base,thumb)<hit.x {hit=vec2f(min(base,thumb),1);}
    return hit;
}

fn force(o:vec3f,d:vec3f,time:f32)->vec3f{
    let phase=fract(time*0.41+0.404);
    let burst=smoothstep(0.026,0.195,phase)*(1.0-smoothstep(0.49,0.91,phase));
    let lift=mix(0.022,0.468,burst)+0.041*exp(-67.0*pow(abs(phase-0.182),2.0));
    let yaw=fxRotate(0.39-0.74*(1.0-burst));
    let a=yaw*o.xz;
    let b=yaw*d.xz;
    let ro=vec3f(a.x,o.y-lift,a.y);
    let rd=vec3f(b.x,d.y,b.y);
    let bounds=boxRange(ro,rd,vec3f(-0.25,-lift,-0.224),vec3f(0.25,0.16,0.224));
    let cyan=vec3f(0.21,0.79,1.0);
    let bronze=vec3f(0.95,0.51,0.22);
    var c=fxFloor(o,d,cyan*0.16,0.42);
    var depth=6.0;
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    if ground>0.0 {
        let p=(o+d*ground).xz;
        let r=length(p);
        let a0=atan2(p.y,p.x);
        let groundNoise=fbm3(vec3f(p*18.0,8.0));
        let crack=abs(sin(8.0*a0+groundNoise*3.8));
        let radius=0.11+0.38*max(0.0,phase-0.04)*1.67;
        let wave=fxGlow(r-radius,0.006)+0.68*fxGlow(r-radius*0.79,0.005);
        let fall=1.0-smoothstep(0.24,0.45,r);
        c+=fall*(vec3f(0.23,0.21,0.25)*groundNoise+cyan*(wave+0.63*fxGlow(crack,0.11))*burst);
        depth=ground;
    }
    var l=bounds.x;
    for(var j=0;j<91 && l<min(bounds.y,depth);j++){
        let p=ro+rd*l;
        let sample=knuckle(p);
        if sample.x<0.00032 {
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*knuckle(p+e.xyy).x+e.yyx*knuckle(p+e.yyx).x
                            +e.yxy*knuckle(p+e.yxy).x+e.xxx*knuckle(p+e.xxx).x);
            let stone=vec3f(0.57,0.59,0.67);
            let grain=fbm3(vec3f(p.x,p.y*1.7,p.z)*35.4);
            let mica=noise3(p*317.0);
            let sun=0.26+0.69*max(0.0,dot(n,normalize(vec3f(-0.54,0.81,0.56))));
            let seam=abs(fbm3(17.0*p)-0.545+0.061*(grain-0.5));
            let glow=fxGlow(seam,0.017)*(0.29+burst*0.71);
            c=stone*sun*(0.46+0.91*grain+0.23*mica)+cyan*glow;
            if sample.y==2.0 {
                let sector=fxFold(p.xz,8.0);
                let seal=min(abs(abs(sector.y)*0.59+abs(p.y+0.218)-0.023),abs(abs(p.y+0.327)-0.022+0.012*cos(sector.y*84.0)));
                c=fxBrass(n,rd,bronze)*(0.71+grain*0.38)+cyan*fxGlow(seal,0.0032);
            }
            if sample.y==3.0 {c=fxBrass(n,rd,cyan)*0.64+0.47*cyan;}
            c*=0.23+0.77*smoothstep(0.0,0.113,p.y+lift);
            depth=l;
            break;
        }
        l+=0.81*sample.x;
    }
    // Fragments keep their launch azimuth while tumbling independently.
    for(var i=0;i<28;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,3.0));
        let age=clamp((phase-0.034-0.076*seed)*2.24,0.0,1.0);
        let impulse=sin(3.14159*age);
        if impulse<0.01 {continue;}
        let dir=fxPolar(2.4*k);
        let pos=dir*(0.231+0.186*age+0.067*seed);
        let h=0.034+age*(1.0-age)*(0.78+1.8*hash21(vec2f(k,7.0)));
        let center=vec3f(pos.x,h,pos.y);
        let r=(0.008+0.022*seed)*sqrt(impulse);
        let delta=o-center;
        let spin=fxRotate(3.1*k+10.0*age);
        let q=vec3f(spin*delta.xy,delta.z);
        let v=vec3f(spin*d.xy,d.z);
        let box=boxRange(q,v,-r*vec3f(0.69,1.07,1),r*vec3f(0.69,1.07,1));
        if box.x<box.y && box.x<depth {
            let cube=r*vec3f(0.69,1.07,1);
            var cut=box.x;
            for(var j=0;j<6;j++){
                let a=abs((q+v*cut)/cube);
                let delta=(a.x+a.y+a.z-1.82)*r*0.46;
                if delta<0.0003 {break;}
                cut+=delta;
            }
            if cut>min(depth,box.y) {continue;}
            let face=(q+v*cut)/cube;
            let edge=abs(face.x)+abs(face.y)+abs(face.z);
            let faceLight=0.28+0.17*face.y+0.24*noise3(face*4.0);
            c=faceLight*vec3f(0.72,0.78,0.86)+cyan*0.61*fxGlow(edge-1.76,0.027);
            depth=cut;
        }
    }
    for(var i=0;i<61;i++){
        let k=f32(i);
        let u=fract(phase*2.0+0.618*k);
        let pos=fxPolar(2.399*k)*(0.17+0.19*u);
        let h=0.032+u*(0.29+0.24*hash21(vec2f(k,1.9)));
        let q=vec3f(pos.x,h,pos.y);
        let streak=fxTrail(o,d,q,q-vec3f(0,0.056,0));
        if streak.z<depth {
            c+=cyan*burst*fxGlow(streak.x,0.0022)*sin(3.14159*u)*(1.0-streak.y);
        }
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let v=0.22*(dpdx(rd)-dpdy(rd));
    return 0.5*(force(ro,normalize(rd+v),time)+force(ro,normalize(rd-v),time));
}
