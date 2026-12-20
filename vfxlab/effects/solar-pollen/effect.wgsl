// Head coordinates have the disk in XY and the sunward normal along +Z.
fn flowerBase(t:f32)->vec3f {
    return vec3f(0.052*sin(2.1*t),0.409+0.024*cos(4.2*t),0.021*cos(t));
}
fn headBasis(t:f32)->mat3x3f {
    let a=0.72*sin(t*1.47);
    let b=0.42+0.21*cos(t*2.1);
    let front=vec3f(cos(b)*sin(a),sin(b),cos(b)*cos(a));
    let side=vec3f(cos(a),0,-sin(a));
    return mat3x3f(side,cross(front,side),front);
}
fn bloom(p:vec3f,t:f32,base:vec3f,basis:mat3x3f)->vec3f {
    let h=clamp(p.y/base.y,0.0,1.0);
    let stalk=base.xz*h+vec2f(-0.045,-0.053)*sin(h*3.14159);
    let cane=max(max(-p.y,p.y-base.y),length(p.xz-stalk)-0.016+0.006*h);
    var closest=vec3f(cane,0,0);
    // Two curved blades, with one dropping lower on the opposite side.
    for(var j=0;j<2;j++){
        let side=f32(j)*2.0-1.0;
        let anchor=0.21+0.12*f32(j);
        let root=base.xz*anchor+vec2f(-0.045,-0.053)*sin(anchor*3.14159);
        let plane=fxRotate(0.12+side*0.32)*(p.xz-root);
        let u=clamp(side*plane.x/0.225,0.0,1.0);
        let y=base.y*anchor+0.099*sin(2.64*u)-0.48*abs(plane.y)+0.017*u*sin(t*3.8+side);
        let w=0.067*sin(3.14159*u);
        let leaf=max(abs(p.y-y)-0.004,max(abs(plane.y)-w,max(-side*plane.x,side*plane.x-0.225)));
        if leaf<closest.x {closest=vec3f(leaf,1,abs(plane.y));}
    }
    let q=transpose(basis)*(p-base);
    let r=length(q.xy);
    let disk=length(vec3f(q.xy,2.48*q.z))-0.115;
    if disk*0.40<closest.x {closest=vec3f(disk*0.40,2,r);}
    for(var i=0;i<2;i++){
        let layer=f32(i);
        let fold=fxFold(fxRotate(0.131*layer+0.09*sin(t*3.1))*q.xy,23.0);
        let phase=3.2*t+fold.z*2.73+layer*2.7;
        let reach=0.155+0.023*sin(fold.z*4.36)-layer*0.018;
        let x=fold.x-0.087;
        let u=clamp(x/reach,0.0,1.0);
        let w=0.021*sin(u*3.14)+0.007*(1.0-u);
        let z=-0.016+0.022*layer+0.031*sin(u*3.8)+u*u*(0.022+0.024*cos(phase))-abs(fold.y)*0.48;
        let body=max(max(-x,x-reach),max(abs(fold.y)-w,abs(q.z-z)-0.004));
        let border=0.003+abs(0.13745*fold.x-abs(fold.y));
        let d=min(body,max(max(r-0.27,0.081-r),max(abs(q.z)-0.066,border)));
        if d<closest.x {closest=vec3f(d,3.0+u,fold.y);}
    }
    return closest;
}

fn sun(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let honey=vec3f(1.0,0.51,0.084);
    let cream=vec3f(1,0.94,0.39);
    let green=vec3f(0.23,0.59,0.065);
    let base=flowerBase(t);
    let basis=headBasis(t);
    let span=boxRange(ro,rd,vec3f(-0.36,0,-0.34),vec3f(0.36,0.729,0.34));
    var col=fxFloor(ro,rd,honey*0.12,0.27);
    var depth=span.x;
    var block=5.0;
    for(var j=0;j<149 && depth<span.y;j++){
        let p=ro+rd*depth;
        let hit=bloom(p,t,base,basis);
        if hit.x<0.00058 {
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*bloom(p+e.xyy,t,base,basis).x+e.yyx*bloom(p+e.yyx,t,base,basis).x
                         +e.yxy*bloom(p+e.yxy,t,base,basis).x+e.xxx*bloom(p+e.xxx,t,base,basis).x);
            let light=0.33+0.74*max(0.0,dot(n,normalize(vec3f(-0.61,0.86,0.67))));
            let edge=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
            let q=transpose(basis)*(p-base);
            col=green*light*(0.61+0.77*noise3(88.0*p))+cream*0.17*edge;
            if hit.y==1.0 {col+=cream*0.27*fxGlow(hit.z,0.002);}
            if hit.y==2.0 && q.z< -0.006 {
                let bud=fxFold(fxRotate(hit.z*6.3)*q.xy,13.0);
                col*=0.72+0.46*fxGlow(bud.y,0.002)+0.19*cos(hit.z*171.0);
                col+=honey*0.38*fxGlow(hit.z-0.093,0.003);
            }
            if hit.y==2.0 && q.z>=-0.006 {
                let b=atan2(q.y,q.x);
                let r=hit.z;
                // Counter-rotating seed spirals converge on the solar pupil.
                let spiral=vec2f(21.0*b+224.0*r,13.0*b-298.0*r);
                let bead=0.25*(2.0+sin(spiral.x)+sin(spiral.y));
                let pulse=fxGlow(r-0.149*fract(t*0.73),0.008);
                col=mix(vec3f(0.21,0.063,0.014),honey,bead*bead)*(0.54+0.56*light);
                col+=honey*(0.53*pulse+0.45*fxGlow(r-0.103,0.007))+cream*bead*bead*pulse;
            }
            if hit.y>=3.0 {
                let u=hit.y-3.0;
                col=mix(vec3f(0.93,0.22,0.03),cream,u)*(0.61+0.45*light);
                col+=honey*(0.27*fxGlow(hit.z,0.002)+0.09*sin(1150.0*hit.z+5.0*u));
                col+=cream*0.43*edge;
            }
            block=depth;
            break;
        }
        depth+=0.56*hit.x;
    }
    for(var k=0;k<86;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,12.57));
        let a=fract(t*0.73-floor(f/17.2)*0.2-0.12*seed);
        let born=t-a/0.73;
        let v=fxPolar(2.39996*f);
        let reach=0.16+0.17*seed;
        let q=vec3f(v*(0.081+a*reach),0.048+a*(0.28-0.16*seed));
        let at=flowerBase(born)+headBasis(born)*q-vec3f(0,0.29*a*a,0);
        let d=at-ro;
        if dot(d,rd)>block {continue;}
        let glow=smoothstep(0.0,0.058,a)*(1.0-smoothstep(0.46,1.0,a));
        let c=mix(honey,cream,seed);
        col+=c*glow*fxGlow(fxRay(d,rd),0.0021+0.0029*seed);
        if k%5==0 {col+=cream*0.58*glow*fxStar(d,rd,0.0037);}
    }
    let aura=fxRay(base-ro,rd);
    return col+honey*0.18*exp(-33.0*aura*aura);
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(sun(ro,normalize(rd+dx),t)+sun(ro,normalize(rd-dx),t));
}
