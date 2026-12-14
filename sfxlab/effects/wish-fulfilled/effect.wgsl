var<private> sway:mat2x2f;
var<private> answered:f32;

fn doll(p:vec3f)->vec3f {
    let q=p-vec3f(0,0.238,0);
    return vec3f(sway*q.xy,q.z);
}

fn promiseSurface(p:vec3f)->vec2f {
    let q=doll(p);
    let r=length(q.xz);
    let body=max(length(vec3f(q.x,q.y*0.93,q.z))+0.072*q.y-0.236,-q.y-0.226)*0.89;
    let face=length(vec3f(q.x,1.37*(q.y-0.067),1.55*(q.z-0.159)))-0.183;
    let eye=length(vec3f(abs(q.x)-0.072,q.y-0.086,1.68*(q.z-0.259)))-0.043;
    let collar=length(vec2f(r-0.126,q.y+0.215))-0.014;
    var hit=vec2f(body,1);
    if 0.613*face<hit.x {hit=vec2f(0.613*face,2);}
    if eye*0.59<hit.x {hit=vec2f(eye*0.59,3);}
    if collar<hit.x {hit=vec2f(collar,4);}
    return hit;
}

fn promise(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.22);
    answered=smoothstep(0.217,0.386,phase)*(1.0-smoothstep(0.81,0.98,phase));
    let bounce=0.36*sin(time*5.77)*(1.0-0.86*answered);
    sway=fxRotate(bounce);
    let red=vec3f(0.91,0.054,0.073);
    let paper=vec3f(1.0,0.88,0.66);
    let ink=vec3f(0.066,0.036,0.036);
    let turn=fxRotate(0.39*sin(1.39*time));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,red*0.29,0.341);

    let span=boxRange(o,d,vec3f(-0.318,0,-0.264),vec3f(0.318,0.534,0.31));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<74 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=promiseSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*promiseSurface(p+e.xyy).x+e.yyx*promiseSurface(p+e.yyx).x+
                            e.yxy*promiseSurface(p+e.yxy).x+e.xxx*promiseSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=doll(p);
            if mat==1 {
                col=red*(0.51+0.33*light+0.073*noise3(p*97.0))+fxBrass(n,d,red)*0.27;
                let side=fxFold(q.xz,4.0);
                let v=vec2f(side.y,q.y+0.112);
                let lobe=fxFold(v,5.0);
                let bloom=length(lobe.xy-vec2f(0.032,0.0))-0.022;
                let ring=length(v)-0.064;
                col+=gold*fxGlow(ring,0.0023)*0.73;
                if bloom<0 {col=gold*(0.84+0.19*light);}
                let panel=fxFold(q.xz,16.0);
                let stripe=abs(panel.y)+0.14*abs(q.y-0.052);
                let end=abs(q.y-0.052);
                if end<0.08 {col+=gold*fxGlow(stripe-0.017,0.002)*0.72;}
                col+=gold*fxGlow(end-0.08,0.0019)*0.59;
            }
            if mat==2 {
                col=paper*(0.73+0.29*light+0.049*noise3(q*169.0));
                let x=abs(q.x);
                let y=q.y;
                let brow=max(abs(y-0.142-0.49*(x-0.066)+4.7*(x-0.066)*(x-0.066))-0.011,abs(x-0.071)-0.061);
                let beard=max(abs(y-0.014+0.024*sin(x*54.0))-0.01,abs(x-0.062)-0.054);
                if brow<0 || beard<0 {col=ink;}
                if abs(y+0.018)<0.005 && x<0.023 {col=red;}
            }
            if mat==3 {
                let r=length(vec2f(abs(q.x)-0.072,q.y-0.086));
                let pupil=select(1.0,answered,q.x>0);
                col=vec3f(0.97,0.96,0.86)*(0.87+0.22*light);
                if r<0.024*pupil {col=ink;}
                if r>0.037 {col=ink;}
                col+=vec3f(pow(max(0.0,dot(n,normalize(vec3f(-0.37,0.48,0.83)))),62.0));
            }
            break;
        }
        depth+=hit.x*0.85;
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.012);
    if floorT>0 && floorT<last {
        let r=length((o+d*floorT).xz);
        col+=gold*fxGlow(abs(r-0.268)-0.021,0.0027)*answered;
    }
    for(var i=0;i<67;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,2.327));
        let age=fract(time*0.54+seed);
        let xz=fxPolar(k*2.4+age*1.72)*(0.216+0.131*seed);
        let delta=vec3f(xz.x,0.083+age*0.57,xz.y)-o;
        if dot(delta,d)<last {col+=mix(red,gold,seed)*fxStar(delta,d,0.0024+0.0037*seed)*answered*sin(3.14159*age);}
    }
    let wish=vec3f(0,0.574,0)-o;
    if dot(wish,d)<last {col+=gold*fxStar(wish,d,0.024)*answered;}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(promise(ro,normalize(rd+footprint),time) + promise(ro,normalize(rd-footprint),time));
}
