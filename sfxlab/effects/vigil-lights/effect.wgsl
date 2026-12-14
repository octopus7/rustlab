const metal=vec3f(0.99,0.53,0.112);
const glass=vec3f(0.068,0.32,0.71);
const spirit=vec3f(0.14,0.91,0.84);

fn stand(p:vec3f)->vec2f {
    let r=length(p.xz);
    let h=p.y;
    let foot=max(abs(h-0.019)-0.019,r-0.118+0.88*h);
    let saucer=length(vec2f(r-0.094,h-0.035))-0.009;
    let stem=max(abs(h-0.217)-0.189,r-0.017-0.009*cos((h-0.073)*65.0));
    let jewel=length(vec3f(p.x,0.64*(h-0.118),p.z))-0.037;
    let collar=length(vec2f(r-0.041,h-0.149))-0.009;
    var hit=vec2f(min(min(foot,saucer),min(stem,collar)),1);
    if jewel<hit.x {hit=vec2f(jewel,2);}
    let q=vec3f(abs(p.x),h,p.z);
    for(var j=0;j<3;j++){
        let f=f32(j);
        let x=0.138*f;
        let y=0.433-0.055*f;
        if j>0 {
            let bend=length(vec2f(q.x-0.5*x,q.y-0.266));
            let curve=max(length(vec2f(bend-0.5*x,q.z))-0.009,q.y-0.267);
            let branch=max(length(vec2f(q.x-x,q.z))-0.009,max(0.266-q.y,q.y-y));
            let joint=length(vec3f(q.x-x,q.y-0.264,q.z))-0.022;
            let d=min(min(curve,branch),joint);
            if d<hit.x {hit=vec2f(d,1);}
        }
        let u=length(vec2f(q.x-x,q.z));
        let bowl=max(abs(q.y-y+0.023)-0.027,u-0.049-0.62*(q.y-y));
        let lip=length(vec2f(u-0.048,q.y-y))-0.006;
        let rim=length(vec2f(u-0.032,q.y-y+0.029))-0.004;
        let base=length(vec3f(q.x-x,0.69*(q.y-y+0.061),q.z))-0.018;
        let gold=min(min(lip,rim),base);
        if bowl<hit.x {hit=vec2f(bowl,2);}
        if gold<hit.x {hit=vec2f(gold,1);}
    }
    return hit;
}
fn gemAt(i:f32,t:f32)->vec3f {
    let wave=sin(3.1*t-1.03*i);
    let z=0.022*cos(i+t*2.3);
    return vec3f(0.138*i,0.518-0.055*abs(i)+0.022*wave,z);
}

fn watch(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.49*cos(0.74*t));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,mix(glass,metal,0.27)*0.18,0.345);
    let bounds=boxRange(o,d,vec3f(-0.348,-0.003,-0.124),vec3f(0.348,0.449,0.124));
    var k=bounds.x;
    var depth=8.0;
    for(var j=0;j<104 && k<bounds.y;j++){
        let p=o+d*k;
        let hit=stand(p);
        if hit.x<0.00042 {
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*stand(p+e.xyy).x+e.yyx*stand(p+e.yyx).x
                          +e.yxy*stand(p+e.yxy).x+e.xxx*stand(p+e.xxx).x);
            let norm=normalize(vec3f(n.x,n.y+0.12,n.z));
            let tint=select(metal,glass,hit.y>1.5);
            col=fxBrass(norm,d,tint)+0.1*tint;
            let nearest=clamp(round(p.x/0.138),-2.0,2.0);
            let q=fxFold(p.xz-vec2f(0.138*nearest,0),12.0);
            let band=abs(abs(q.y)+0.54*abs(p.y-0.418+0.055*abs(nearest))-0.0054);
            col+=metal*fxGlow(band,0.0013);
            col+=spirit*exp(-18.0*length(gemAt(nearest,t)-p))*0.86;
            depth=k;
            break;
        }
        k+=hit.x*0.74;
    }
    let flow=2.0*sin(t*1.73);
    for(var j=-2;j<=2;j++){
        let f=f32(j);
        let head=gemAt(f,t);
        let base=vec3f(0.138*f,0.433-0.055*abs(f),0);
        let pulse=exp(-1.48*(flow-f)*(flow-f));
        let color=mix(spirit,vec3f(0.91,0.56,0.94),pulse);
        let delta=head-o;
        let far=fxBall(o-head,d,0.064);
        let rotation=fxRotate(1.43*t+f);
        var k=far.x;
        for(var m=0;m<26 && k<min(far.y,depth);m++){
            let p=o+d*k-head;
            let v=rotation*p.xz;
            let q=fxFold(v,6.0);
            let dist=(q.x+0.61*abs(p.y)-0.032)*0.77;
            if dist<0.00041 {
                let side=0.41+0.23*sin(q.z*2.1+t)+0.15*sign(p.y);
                col=color*(side+pulse*0.19)+metal*fxGlow(p.y,0.0015);
                col+=vec3f(0.76,0.86,0.94)*fxGlow(abs(q.y)-0.577*q.x,0.0018);
                depth=k;
                break;
            }
            k+=dist;
        }
        if dot(delta,d)<depth+0.057 {
            col+=color*fxGlow(fxRay(delta,d),0.039)*(0.097+0.12*pulse);
            col+=color*fxStar(delta+vec3f(0,0.052,0),d,0.0027+0.0049*pulse);
            let link=fxTrail(o,d,base,head);
            col+=color*fxGlow(link.x,0.0045)*0.46;
        }
        for(var m=0;m<7;m++){
            let s=f32(m);
            let u=fract(0.72*t+s*0.618+f*0.23);
            let v=fxPolar(8.9*u+s*1.01+f)*(0.022+0.026*sin(3.14159*u));
            let p=head+vec3f(v.x,0.138*u-0.022,v.y);
            if dot(p-o,d)<depth {
                col+=color*fxGlow(fxRay(p-o,d),0.0018)*sin(3.14159*u);
            }
        }
    }
    let relay=gemAt(flow,t)+vec3f(0,0.057+0.052*abs(sin(flow*3.14159)),0);
    if dot(relay-o,d)<depth {
        col+=vec3f(0.86,0.97,1)*fxStar(relay-o,d,0.0063);
    }
    var previous=relay;
    for(var j=1;j<=21;j++){
        let u=f32(j)/21.0;
        let f=2.0*sin(t*1.73-0.63*u);
        let p=gemAt(f,t)+vec3f(0,0.057+0.052*abs(sin(f*3.14159)),0);
        let line=fxTrail(o,d,p,previous);
        if line.z<depth {col+=vec3f(0.73,0.83,0.99)*fxGlow(line.x,0.0017)*(1.0-u)*0.27;}
        previous=p;
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(watch(ro,normalize(rd+delta),time)+watch(ro,normalize(rd-delta),time));
}
