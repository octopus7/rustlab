const azure=vec3f(0.13,0.61,0.94);
const gold=vec3f(1.0,0.61,0.11);
const pearl=vec3f(0.68,0.96,1.0);
const violet=vec3f(0.76,0.049,0.72);

// Compare the twelve icosahedron vertices and twenty face centers.
// The nearest two spherical sites determine the joined cell boundary.
fn lattice(n:vec3f)->vec3f {
    var hi=-1.0;
    var lo=-1.0;
    var picked=0.0;
    for(var j=0;j<32;j++){
        var axis=vec3f(0);
        let u=select(-1.0,1.0,j%2==0);
        let v=select(-1.0,1.0,(j/2)%2==0);
        let w=select(-1.0,1.0,(j/4)%2==0);
        if j<24 {
            let a=select(vec3f(0,0.525731*u,0.850651*v),vec3f(0,0.934172*u,0.356822*v),j>11);
            axis=select(select(a,a.yzx,(j/4)%3==1),a.zxy,(j/4)%3==2);
        }else {axis=vec3f(u,v,w)*0.57735;}
        let similarity=dot(axis,n);
        if similarity>hi {
            picked=f32(j);
            lo=hi;
            hi=similarity;
        }else {lo=max(lo,similarity);}
    }
    return vec3f(hi-lo,hi,picked);
}

fn dome(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let center=vec3f(0,0.104,0);
    let radius=0.36+0.008*cos(3.1*t);
    let base=fxPlane(ro,rd,vec3f(0,1,0),0.013);
    let age=fract(t/1.76)*1.76;
    let cycle=floor(t/1.76);
    let dir=fxPolar(cycle*2.4-1.79);
    let normal=normalize(vec3f(dir.x*0.69,1.0,dir.y*0.69));
    let impact=center+normal*radius;
    var col=fxFloor(ro,rd,azure*0.121,0.397);
    if base>0.0 {
        let q=(ro+rd*base).xz;
        let f=fxFold(fxRotate(-0.23*t)*q,12.0);
        let r=length(q);
        let petal=abs(abs(f.x-0.127)*0.35+abs(f.y)-0.023);
        let curl=abs(length(f.xy-vec2f(0.239,0.042))-0.056);
        let band=abs(abs(r-0.322)-0.019);
        let key=abs(abs(f.x-0.315)*0.4+abs(f.y)-0.011);
        let seal=min(min(petal,curl),min(key,band));
        col+=gold*fxGlow(seal,0.0027)*0.75;
        col+=azure*0.17*exp(-4.2*r);
    }
    let core=vec3f(0,0.175+0.025*cos(3.7*t),0);
    col+=gold*fxStar(core-ro,rd,0.014);
    for(var j=0;j<16;j++){
        let v=fxPolar(f32(j)*0.392699+t*0.6)*0.099;
        let p=core+vec3f(v.x,0.018*cos(f32(j)*1.57+2.77*t),v.y);
        let tail=fxTrail(ro,rd,p,core);
        col+=pearl*fxGlow(tail.x,0.0015)*(1.0-tail.y)*0.38;
    }
    let cap=fxBall(ro-center,rd,radius);
    if cap.x<cap.y {
        for(var j=1;j>=0;j--){
            let p=ro+rd*cap[j];
            if p.y<0.013 {continue;}
            let n=normalize(p-center);
            let v=fxRotate(0.26*t)*n.xz;
            let cell=lattice(vec3f(v.x,n.y,v.y));
            let facet=hash21(vec2f(cell.z,0.61));
            let show=0.15+0.85*smoothstep(-0.74,0.41,sin(1.23*t+facet*2.1+4.9*n.y));
            let spread=length(p-impact);
            let wave=fxGlow(spread-0.69*age,0.014);
            let ripple=fxGlow(spread-0.69*age+0.091,0.009);
            let ray=0.06+0.19*facet+0.18*pow(1.0-abs(dot(rd,n)),2.0);
            let edge=fxGlow(cell.x,0.005);
            let bevel=fxGlow(cell.x-0.014,0.0021);
            let spark=fxGlow(cell.y-0.997,0.00037)+0.87*fxGlow(cell.y-1.0,0.0003);
            let rim=fxGlow(p.y-0.043,0.0042);
            let tint=mix(vec3f(0.085,0.27,0.72),azure,facet);
            let intensity=select(1.0,0.46,j==1);
            col*=1.0-show*ray*intensity;
            col+=intensity*show*(tint*ray+edge*pearl*0.51+bevel*azure*0.36+gold*spark*0.67);
            col+=gold*rim*intensity;
            col+=(pearl*wave+violet*ripple)*intensity*0.81;
        }
    }
    let next=fxPolar((cycle+1.0)*2.4-1.79);
    let incoming=normalize(vec3f(next.x*0.69,1.0,next.y*0.69));
    let eta=1.76-age;
    if eta<0.61 {
        let p=center+incoming*(radius+0.17*eta);
        let k=smoothstep(0.0,0.31,0.61-eta);
        let trail=fxTrail(ro,rd,p,p+incoming*0.066);
        col+=violet*(fxStar(p-ro,rd,0.012)+fxGlow(trail.x,0.009)*(1.0-trail.y))*k;
    }
    for(var j=0;j<33;j++){
        let f=f32(j);
        let u=clamp((0.97+0.76*fract(f*0.41))*age,0.0,1.0);
        let a=fxPolar(f*2.396);
        let tangent=normalize(cross(normal,vec3f(0,1,0)));
        let velocity=tangent*a.x+cross(normal,tangent)*a.y;
        let p=impact+velocity*0.213*u+normal*0.238*u*(1.0-u);
        let trail=fxTrail(ro,rd,p,mix(p,impact,0.23));
        col+=mix(gold,pearl,fract(f*0.31))*fxGlow(trail.x,0.0022)*sin(3.14159*u)*(1.0-u);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(dome(ro,normalize(rd+v),time)+dome(ro,normalize(rd-v),time));
}
