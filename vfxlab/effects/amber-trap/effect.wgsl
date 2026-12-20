fn seal(t:f32)->f32{
    return smoothstep(-0.91,0.72,cos(1.73*t+0.06));
}

fn slimeFrame(p:vec3f,t:f32)->vec3f{
    let trap=seal(t);
    let hop=pow(abs(sin(3.43*t)),1.19)*(1.0-trap);
    let yaw=fxRotate(0.23*sin(t*2.26));
    let xz=yaw*p.xz;
    let size=0.89+0.27*hop-0.057*trap;
    let y=(p.y-0.154-0.152*hop)/size;
    return vec3f(xz.x+0.21*y*sin(t*4.46),y,xz.y);
}

fn captive(p:vec3f,t:f32)->vec2f{
    let q=slimeFrame(p,t);
    let u=vec3f(abs(q.x),q.yz);
    let r=length(q.xz);
    let jelly=length(vec2f(r,0.93*q.y))-0.164+0.24*q.y;
    let toe=fxFold(q.xz,7.0);
    let lobe=length(vec3f(toe.xy,q.y)-vec3f(0.137,0,-0.062))-0.066;
    let body=min(jelly,lobe)-0.009*exp(-75.0*abs(jelly-lobe));
    let top=length(q-vec3f(0.015*sin(t*5.3),0.142,-0.008))-0.047;
    let cap=length(q-vec3f(0.033*sin(t*5.3),0.183+0.017*cos(t*6.0),-0.013))-0.019;
    var hit=vec2f(min(body,min(top,cap)),0);
    let eye=length((u-vec3f(0.073,0.016,0.143))*vec3f(1.0,0.69,1.3))-0.026;
    let cheek=length((u-vec3f(0.106,-0.014,0.127))*vec3f(0.76,1.37,1.0))-0.022;
    let mouth=length((q-vec3f(0.0,-0.018,0.16))*vec3f(1.37,1.0,0.78))-0.035;
    if min(eye,mouth)<hit.x {hit=vec2f(min(eye,mouth),1);}
    if cheek<hit.x {hit=vec2f(cheek,2);}
    let catchlight=length(u-vec3f(0.069,0.03,0.159))-0.008;
    if catchlight<hit.x {hit=vec2f(catchlight,3);}
    return hit;
}

// Each jet grows up from the pool and then folds over the captive.
fn resin(p:vec3f,t:f32)->f32{
    let twist=fxRotate(0.31*t+1.49*p.y);
    let sector=fxFold(twist*p.xz,7.0);
    let k=atan2(p.z,p.x);
    let height=0.134+0.396*seal(t)+0.026*sin(2.17*t+3.0*k);
    let y=clamp(p.y,0.0,height);
    let f=y/height;
    let curve=0.275+0.051*sin(f*3.14159)-0.184*pow(y/0.56,3.0);
    let width=0.025+0.022*(1.0-f)+0.006*sin(39.4*y-4.0*t+k);
    let local=vec3f(sector.x-curve,sector.y,p.y-y);
    let stream=length(local)-width;
    let capRadius=0.275-0.184*pow(height/0.56,3.0);
    let bulb=length(vec3f(sector.x-capRadius,sector.y,p.y-height))-0.042;
    let pool=length(p.xz)-0.329-0.017*cos(6.0*atan2(p.z,p.x)+t);
    let foot=length(vec2f(max(pool,0.0),p.y*1.18))-0.039;
    return min(min(stream,bulb),foot);
}

fn gloss(n:vec3f,rd:vec3f)->vec2f{
    let r=reflect(rd,n);
    let sun=normalize(vec3f(-0.59,0.83,0.54));
    let beam=pow(max(0.0,dot(r,sun)),21.0);
    let window=exp(-66.0*(r.x+0.51)*(r.x+0.51))*max(0.0,r.y);
    let rim=pow(1.0-abs(dot(n,rd)),2.0);
    return vec2f(beam+0.37*window,rim);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let honey=vec3f(1.0,0.47,0.048);
    let glow=vec3f(1.0,0.81,0.37);
    let bounds=boxRange(ro,rd,vec3f(-0.41,0,-0.41),vec3f(0.41,0.68,0.41));
    let e=vec2f(0.00071,-0.00071);
    var z=bounds.x;
    var col=fxFloor(ro,rd,honey*0.22,0.42);
    var depth=7.0;
    for(var j=0;j<89 && z<bounds.y;j++){
        let p=ro+z*rd;
        let hit=captive(p,time);
        if hit.x<0.00031 {
            let n=normalize(e.xyy*captive(p+e.xyy,time).x+e.yyx*captive(p+e.yyx,time).x
                +e.yxy*captive(p+e.yxy,time).x+e.xxx*captive(p+e.xxx,time).x);
            let light=gloss(n,rd);
            let sun=0.67+0.31*n.y-0.21*n.x;
            col=vec3f(0.96,0.054,0.093)*sun;
            if hit.y==1.0 {col=vec3f(0.041,0.021,0.039);}
            if hit.y==2.0 {col=vec3f(1.0,0.41,0.34);}
            if hit.y==3.0 {col=vec3f(1.0,0.98,0.89);}
            col+=vec3f(1,0.91,0.89)*(0.61*light.x+0.33*light.y);
            depth=z;
            break;
        }
        z+=0.53*hit.x;
    }
    z=bounds.x;
    for(var j=0;j<138 && z<min(depth,bounds.y);j++){
        let p=ro+z*rd;
        let hit=resin(p,time);
        if hit<0.00029 {
            let n=normalize(e.xyy*resin(p+e.xyy,time)+e.yyx*resin(p+e.yyx,time)
                +e.yxy*resin(p+e.yxy,time)+e.xxx*resin(p+e.xxx,time));
            let light=gloss(n,rd);
            let flow=fbm3(p*vec3f(21,14,21)-vec3f(0,time*3.61,0));
            let base=mix(vec3f(0.61,0.14,0.016),honey,flow+n.y*0.33);
            let film=0.31+0.28*light.y+0.087*sin(41.0*p.y-6.0*time);
            let alpha=select(film,0.97,depth>5.0 || p.y<0.061);
            col=mix(col,base,alpha)+glow*(0.61*light.y+light.x+0.25*flow);
            depth=z;
            break;
        }
        z+=0.43*hit;
    }
    for(var j=0;j<57;j++){
        let k=f32(j);
        let seed=hash21(vec2f(11,k));
        let f=fract(0.83*time+hash21(vec2f(k,18)));
        let xz=fxPolar(k*2.41+time*0.31)*(0.28+0.133*seed-0.19*f*f*seal(time));
        let h=0.029+f*(1.0-f)*(0.46+1.84*seed)*(0.46+0.59*seal(time));
        let at=vec3f(xz.x,h,xz.y);
        let w=0.0041+0.0127*seed;
        let hit=fxBall(ro-at,rd,w);
        if hit.x<hit.y && hit.x<depth {
            let n=normalize(ro+rd*hit.x-at);
            let light=gloss(n,rd);
            col=honey*(0.86+0.42*n.y)+glow*(light.x+0.74*light.y);
            depth=hit.x;
        }
        if dot(at-ro,rd)<depth+w {col+=glow*fxStar(at-ro,rd,0.0018)*seed;}
    }
    return col;
}
