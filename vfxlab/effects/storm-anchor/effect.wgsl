// All chain links live in local coordinates along a taut line between
// a floor anchor and the levitating stone. Adjacent links turn a quarter turn.
fn shackle(p:vec3f,height:f32,spin:f32)->vec2f {
    let q=fxFold(p.xz,4.0);
    let remote=vec3f(0.342,0.034,0);
    let attached=vec3f(0.096,height-0.063,0);
    let u=attached-remote;
    let distance=length(u);
    let az=u.xy/distance;
    let rel=vec3f(q.x,p.y,q.y)-remote;
    let line=dot(rel.xy,az);
    let index=round(line/distance*10.0);
    let side=dot(rel.xy,vec2f(-az.y,az.x));
    var metal=1.0;
    for(var i=-1;i<=1;i++) {
        let k=clamp(index+f32(i),0.0,10.0);
        let y=line-distance*k/10.0;
        let bend=0.5*fxTau/2.0*k + 0.21*sin(spin*2.0+k*0.6);
        let xz=fxRotate(bend)*vec2f(side,q.y);
        let rim=length(vec2f(max(abs(y)-0.009,0.0),xz.x))-0.013;
        metal=min(metal,length(vec2f(rim,xz.y))-0.0047);
    }
    let base=length(vec2f(q.x-remote.x,q.y));
    metal=min(metal,max(abs(p.y-0.016)-0.013,base+0.38*p.y-0.055));
    metal=min(metal,length(vec2f(base-0.031,p.y-0.038))-0.009);
    let stone=p-vec3f(0,height,0);
    let r=length(stone);
    let axis=(fxRotate(spin)*stone.xz);
    let band=max(abs(stone.y)-0.027,r-0.157);
    metal=min(metal,min(band,length(vec2f(length(axis)-0.154,abs(stone.y)-0.028))-0.007));
    let cell=fxFold(axis,9.0);
    let gem=dot(abs(vec3f(cell.x-0.155,p.y-height,cell.y)),vec3f(0.75,0.57,0.74))-0.014;
    let face=max(r-0.149,0.03-abs(stone.y));
    let cap=length(vec2f(length(axis)-0.071,abs(stone.y)-0.133))-0.009;
    metal=min(metal,cap);
    var result=vec2f(metal,1.0);
    if face<result.x {result=vec2f(face,2);}
    if gem<result.x {result=vec2f(gem,3);}
    return result;
}

fn anchorRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let height=0.389+0.021*sin(2.17*t);
    let tilt=fxRotate(0.57);
    let a=tilt*ro.xz;
    let b=tilt*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let tint=vec3f(1.0,0.24,0.03);
    let cool=vec3f(0.14,0.37,1.0);
    var col=fxFloor(ro,rd,vec3f(0.12,0.067,0.062),0.37);
    let base=fxPlane(o,d,vec3f(0,1,0),0.0);
    if base>0 {
        let p=(o+d*base).xz;
        let f=fxFold(p,4.0);
        let radial=length(f.xy-vec2f(0.342,0));
        col+=tint*(0.42*fxGlow(radial-0.068,0.002)+0.18*exp(-10.3*radial));
        col+=cool*fxGlow(length(p)-0.28,0.0017)*0.24;
    }
    let span=boxRange(o,d,vec3f(-0.413,-0.002,-0.413),vec3f(0.413,0.611,0.413));
    var travel=span.x;
    var cutoff=8.0;
    for(var j=0;j<128 && travel<span.y;j++){
        let p=o+d*travel;
        let shape=shackle(p,height,t);
        if shape.x<0.00039 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*shackle(p+e.xyy,height,t).x+e.yyx*shackle(p+e.yyx,height,t).x
                  +e.yxy*shackle(p+e.yxy,height,t).x+e.xxx*shackle(p+e.xxx,height,t).x);
            cutoff=travel;
            let pos=p-vec3f(0,height,0);
            let grain=noise3(p*164.0);
            let fitting=length(pos)<0.186;
            col=fxBrass(n,d,select(vec3f(0.55,0.61,0.74),vec3f(0.84,0.42,0.10),fitting))*(0.79+0.29*grain);
            if shape.y==2.0 {
                let q=fxRotate(t)*pos.xz;
                let cell=fxFold(q,9.0);
                let line=abs(abs(cell.y)-0.5*abs(abs(pos.y)-0.092));
                let veins=abs(fbm3(vec3f(q*36.0,pos.y*33.0))-0.44);
                col=fxBrass(n,d,vec3f(0.13,0.18,0.37))*0.58;
                col+=cool*(0.74*fxGlow(line,0.0025)+0.34*fxGlow(veins,0.016));
            }
            if shape.y==3.0 {col=tint+vec3f(0.43,0.51,0.24)*(0.52+n.y);}
            if !fitting {
                let charge=fract(0.84*t-p.y*2.18);
                col+=tint*(0.05+0.93*exp(-100.0*(charge-0.5)*(charge-0.5)));
            }
            break;
        }
        travel+=shape.x*0.762;
    }
    for(var n=0;n<4;n++){
        let k=f32(n);
        let dir=fxPolar(k*fxTau/4.0);
        let root=vec3f(0.342*dir.x,0.044,0.342*dir.y);
        let summit=vec3f(0,height+0.169,0);
        var last=root;
        var distance=1.0;
        for(var j=1;j<=26;j++){
            let h=f32(j)/26.0;
            let r=0.342*(1.0-h*h);
            let h0=0.044+(summit.y-0.044)*sin(h*1.57);
            let delta=vec3f(noise3(vec3f(k,t*5.3,f32(j))),noise3(vec3f(f32(j),k,t*6.7)),0.61)-0.5;
            let p=vec3f(dir.x*r,h0,dir.y*r)+0.082*sin(h*3.14159)*delta;
            let ray=fxTrail(o,d,last,p);
            if ray.z<cutoff {distance=min(distance,ray.x);}
            last=p;
        }
        let pulse=0.18+0.76*pow(0.5+0.5*cos(k*1.57+t*3.33),4.0);
        col+=pulse*(vec3f(0.87,0.89,1)*fxGlow(distance,0.0022)+cool*fxGlow(distance,0.0059));
        if dot(root-o,d)<cutoff+0.012 {col+=tint*fxStar(root-o,d,0.007);}
    }
    let sky=vec3f(0,height+0.169,0);
    if dot(sky-o,d)<cutoff+0.002 {col+=cool*fxStar(sky-o,d,0.013);}
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(anchorRay(ro,normalize(rd+r),time)+anchorRay(ro,normalize(rd-r),time));
}
