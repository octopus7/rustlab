var<private> join:f32;
var<private> drift:f32;

fn ringPoint(p:vec3f,side:f32)->vec3f {
    let gap=0.068+0.136*(1.0-join);
    let xz=fxRotate(side*(0.22+0.425*join))*vec2f(p.x-side*gap,p.z);
    let xy=fxRotate(side*0.387)*vec2f(xz.x,p.y-0.318-side*(0.051+drift));
    return vec3f(xy,xz.y);
}

fn jewelRing(p:vec3f,side:f32)->vec2f {
    let q=ringPoint(p,side);
    let radius=length(q.xy)-0.146;
    let band=max(abs(radius)-0.013,abs(q.z)-0.026)-0.005;
    let lip=length(vec2f(radius,abs(q.z)-0.026))-0.008;
    let collar=length(vec2f(length(q.xz)-0.049,q.y-0.176))-0.009;
    let basket=max(0.61*(length(q.xz)-0.029-0.72*(q.y-0.153)),abs(q.y-0.162)-0.019);
    var hit=vec2f(min(min(band,lip),min(collar,basket)),1);
    let gem=fxFold(q.xz,8.0);
    let lower=0.79*(gem.x-0.061-0.72*(q.y-0.199));
    let upper=0.69*(gem.x-0.061+0.91*(q.y-0.199));
    let crown=max(max(lower,upper),q.y-0.234);
    if crown<hit.x {hit=vec2f(crown,2);}
    let bead=fxFold(q.xy,20.0);
    let diamond=length(vec3f(bead.x-0.146,bead.y,abs(q.z)-0.031))-0.008;
    if diamond<hit.x {hit=vec2f(diamond,3);}
    return hit;
}

fn bondSurface(p:vec3f)->vec2f {
    let a=jewelRing(p,-1.0);
    let b=jewelRing(p,1.0);
    return select(a,b+vec2f(0,3),a.x>b.x);
}

fn bond(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.226);
    join=smoothstep(0.061,0.386,phase)*(1.0-smoothstep(0.72,0.98,phase));
    drift=0.009*cos(time*3.29);
    let rose=vec3f(0.97,0.13,0.38);
    let aqua=vec3f(0.074,0.73,1.0);
    let white=vec3f(0.79,0.89,1.0);
    let turn=fxRotate(0.32*sin(time*1.18)-0.065);
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(rose,aqua,0.55)*0.27,0.341);

    let span=boxRange(o,d,vec3f(-0.432,0.061,-0.235),vec3f(0.432,0.691,0.235));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<94 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=bondSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*bondSurface(p+e.xyy).x+e.yyx*bondSurface(p+e.yyx).x+
                            e.yxy*bondSurface(p+e.yxy).x+e.xxx*bondSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let right=mat>=4;
            let side=select(-1.0,1.0,right);
            let metal=select(gold,white,right);
            let jewel=select(rose,aqua,right);
            let q=ringPoint(p,side);
            let r=length(q.xy);
            let a=atan2(q.y,q.x);
            if mat==1 || mat==4 {
                let weave=cos(a*30.0+0.76*sin(146.0*q.z));
                col=fxBrass(n,d,metal)+metal*(0.13+0.23*light);
                if abs(q.z)<0.024 {
                    col*=0.82+0.14*weave;
                    col+=metal*fxGlow(abs(q.z)-0.018,0.0012)*0.61;
                } else {
                    col+=metal*fxGlow(abs(r-0.146)-0.01,0.0016)*0.76;
                }
            }
            if mat==2 || mat==5 {
                let sector=fxFold(q.xz,8.0);
                let plane=select(0.91,0.46,sector.y<0.0);
                col=fxBrass(n,d,jewel)*plane+jewel*(0.32+0.22*rim);
                col+=white*fxGlow(q.y-0.198,0.0016)*0.43;
            }
            if mat==3 || mat==6 {col=fxBrass(n,d,white)+jewel*(0.26+0.48*join);}
            break;
        }
        depth+=hit.x*0.85;
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.017);
    if floorT>0 && floorT<last {
        let q=(o+d*floorT).xz;
        let redRing=length(vec2f(q.x+0.118,q.y));
        let blueRing=length(vec2f(q.x-0.118,q.y));
        col+=rose*fxGlow(redRing-0.174,0.0036)*0.47;
        col+=aqua*fxGlow(blueRing-0.174,0.0036)*0.47;
    }
    for(var i=0;i<2;i++){
        let side=f32(i)*2.0-1.0;
        let tilt=fxRotate(-side*0.387)*vec2f(0,0.218);
        let u=fxRotate(-side*(0.22+0.425*join))*vec2f(tilt.x,0);
        let center=vec3f(u.x+side*(0.068+0.136*(1.0-join)),0.318+side*(0.051+drift)+tilt.y,u.y);
        let delta=center-o;
        if dot(delta,d)<last+0.071 {col+=mix(rose,aqua,f32(i))*join*fxStar(delta,d,0.017);}
    }
    for(var j=0;j<43;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,11.43));
        let age=fract(0.43*time+seed);
        let dir=fxPolar(2.39996*k+1.36*age);
        let xz=dir*(0.16+0.142*age);
        let delta=vec3f(xz.x,0.092+age*0.59,xz.y)-o;
        if dot(delta,d)>=last {continue;}
        let tint=mix(rose,aqua,seed);
        let energy=sin(3.14159*age)*join;
        if j%3!=0 {
            col+=tint*fxStar(delta,d,0.0036)*energy;
        } else {
            let n=normalize(vec3f(0.69*sin(k+time*2.7),0.28*cos(k),1));
            let t=fxPlane(-delta,d,n,0.0);
            let point=t*d-delta;
            let e=normalize(cross(n,vec3f(0,1,0)));
            let f=cross(e,n);
            let q=vec2f(abs(dot(point,e)),dot(point,f))/1.17;
            let lobes=length(q-vec2f(0.006,0.005))-0.008;
            let pointy=max(q.x-0.77*(q.y+0.014),q.y-0.002);
            let heart=min(lobes,pointy);
            if t>0.0 && t<last && heart<0.0 {col=mix(col,rose+gold*fxGlow(heart,0.0014),energy);}
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(bond(ro,normalize(rd+footprint),time) + bond(ro,normalize(rd-footprint),time));
}
