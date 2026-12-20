struct Surface {
    depth: f32,
    color: vec3f,
}

fn splinter(ro: vec3f, rd: vec3f, center: vec3f, basis: mat3x3f, scale: f32,
            time: f32, h: Surface) -> Surface {
    let o=(ro-center)*basis/scale;
    let d=rd*basis;
    if fxRay(o,d)>0.159 {return h;}
    var near=0.0;
    var far=8.0/scale;
    var normal=vec3f(0,1,0);
    var id=0;
    // Intersect the fourteen cutting planes of a tapered heptagonal crystal.
    for(var j=0;j<14;j++){
        let f=fxPolar(f32(j)*fxTau/7.0);
        let n=vec3f(f.x,select(0.72,-0.51,j>=7),f.y);
        let slope=dot(n,d);
        let t=(0.078-dot(n,o))/select(slope,0.000001,abs(slope)<0.000001);
        if slope>0.0 {
            far=min(far,t);
        } else if t>near {
            near=t;
            normal=normalize(n);
            id=j;
        }
    }
    if near>=far || near*scale>=h.depth {return h;}
    let q=o+near*d;
    let n=normal;
    let ridge=fxFold(q.xz,7.0);
    let seam=0.481*ridge.x-abs(ridge.y);
    let edge=fxGlow(seam,0.0022)+0.49*fxGlow(q.y,0.0018);
    let reflected=reflect(d,n);
    let cloud=fbm3(q*33.0-vec3f(0,time*1.47,0));
    let pulse=0.5+0.5*cos(5.9*time-0.89*f32(id));
    let jewel=vec3f(0.27,0.045,0.56)*(0.31+0.58*reflected.y+cloud);
    let fire=vec3f(0.78,0.19,1.19)*(0.23+0.66*pulse);
    let mark=abs(q.y+0.009)+1.41*abs(ridge.y);
    let color=jewel+fire*edge+vec3f(1.1,0.53,0.31)*fxGlow(mark-0.023,0.0021);
    return Surface(near*scale,color);
}

fn coil(u: f32, id: f32, time: f32) -> vec3f {
    let angle=id*1.947+4.17*u+time*0.59+0.63;
    let width=0.266+0.061*sin(2.47*id);
    let radius=(1.0-u*u)*width;
    let ring=fxPolar(angle)*radius;
    return vec3f(ring.x,0.033+0.49*u+0.047*sin(7.72*u+id)*sin(3.14*u),ring.y);
}

fn siphon(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let cyan=vec3f(0.12,0.86,1.12);
    let violet=vec3f(0.512,0.098,1.14);
    let gold=vec3f(0.91,0.46,0.19);
    let center=vec3f(0,0.537+0.031*sin(2.19*time),0);
    var h=Surface(8.0,fxFloor(ro,rd,violet*0.14,0.318));
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0);
    if ground>0 {
        h.depth=ground;
        let q=(ro+rd*ground).xz;
        let r=length(q);
        let base=fxFold(fxRotate(time*0.27)*q,17.0);
        let ray=fxFold(fxRotate(time*-0.41)*q,8.0);
        let pool=fbm3(vec3f(fxRotate(time*1.24+14.1*r)*q*11.9,time*0.47));
        let ink=exp(-17.0*r*r)*pool*(0.46+0.27*cos(149.0*r+pool*4.3));
        let circle=fxGlow(r-0.343,0.0016)+fxGlow(r-0.331,0.0016);
        let rune=fxGlow(abs(base.x-0.305)+0.72*abs(base.y)-0.018,0.002);
        let arm=fxGlow(length(ray.xy-vec2f(0.187,0))-0.063,0.0019);
        h.color+=violet*(ink+circle*0.61)+cyan*(0.56*rune+0.41*arm);
    }
    for(var j=0;j<9;j++){
        let id=f32(j);
        let phase=time*1.56+id*fxTau/8.0;
        let r=select(0.177+0.023*sin(time*2.3+id),0.0,j==0);
        let up=normalize(vec3f(0.33*cos(phase+1.07),1,0.32*sin(phase)));
        let along=normalize(cross(up,vec3f(cos(phase),0,sin(phase))));
        let basis=mat3x3f(along,up,cross(along,up));
        let place=center+vec3f(cos(phase)*r,select(0.039*cos(phase*2.0)-0.043,0.0,j==0),sin(phase)*r);
        h=splinter(ro,rd,place,basis,select(0.39,1.12,j==0),time,h);
    }
    var color=h.color;
    // A narrow brass setting tilts with the stone.
    let normal=normalize(vec3f(0.42*cos(time),1,0.31*sin(time)));
    let ringT=fxPlane(ro-center,rd,normal,0.023);
    if ringT>0.0 && ringT<h.depth {
        let p=ro+rd*ringT-center;
        let radius=length(p-normal*0.023);
        let tooth=fxFold(fxRotate(-time)*p.xz,15.0);
        let glow=fxGlow(radius-0.136,0.0015)+fxGlow(radius-0.129,0.0011);
        let mark=fxGlow(abs(tooth.y)+0.62*abs(radius-0.133)-0.005,0.0014);
        color+=gold*(0.68*glow+mark);
    }
    // Translucent spirit tails curl through the field, converging at the jewel.
    for(var k=0;k<8;k++){
        let id=f32(k);
        let age=fract(0.368*time+id*0.125);
        let fade=smoothstep(0.0,0.16,age)*(1.0-smoothstep(0.94,1.0,age));
        let head=coil(age,id,time);
        let tint=mix(cyan,violet,0.5+0.41*cos(1.79*id));
        var prev=head;
        var fog=0.0;
        var wire=0.0;
        var nearest=8.0;
        for(var j=1;j<=32;j++){
            let u=f32(j)/32.0;
            let p=coil(max(0.0,age-0.41*u),id,time);
            let trail=fxTrail(ro,rd,prev,p);
            if trail.z<h.depth {
                let s=(f32(j)-1.0+trail.y)/32.0;
                let width=0.027*(1.0-s)+0.0013;
                fog=max(fog,fxGlow(trail.x,width)*(1.0-u));
                if trail.x<nearest {
                    nearest=trail.x;
                    wire=fxGlow(trail.x-width*0.71,0.0019)*(1.0-s);
                }
            }
            prev=p;
        }
        color+=tint*(0.49*fog+0.21*wire)*fade;
        let radius=0.042+0.008*cos(2.86*id);
        let ball=fxBall(ro-head,rd,radius);
        if ball.y>0 && ball.x<h.depth {
            let n=normalize(ro+ball.x*rd-head);
            let phi=atan2(head.z,head.x);
            let side=fxRotate(-phi)*n.xz;
            let eye=length(vec2f(abs(side.y)-0.364,n.y*0.76-0.142))-0.198;
            let tooth=abs(fract(side.y*4.4+0.5)-0.5)*0.23;
            let mouth=max(max(tooth-0.031,abs(side.y)-0.31),abs(n.y+0.49)-0.182);
            let mask=select(1.0,smoothstep(-0.047,0.071,min(eye,mouth)),side.x>0.0);
            let edge=pow(clamp(1.0+dot(n,rd),0,1),1.19);
            let face=tint*(0.56+0.51*edge)+vec3f(0.31,0.42,0.49)*(0.83+0.54*n.y);
            color=mix(color,face*mask,fade);
            if fade>0.5 {h.depth=ball.x;}
        }
    }
    for(var k=0;k<71;k++){
        let id=f32(k);
        let age=fract(time*0.43+0.33297*id);
        let point=coil(age,id,time);
        let delta=point-ro;
        if dot(delta,rd)<h.depth {
            color+=mix(cyan,gold,age)*fxStar(delta,rd,0.0019)*sin(age*3.14159);
        }
    }
    color+=violet*exp(-47.0*pow(fxRay(center-ro,rd),2.0))*0.27;
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(siphon(ro,normalize(rd+e),time)+siphon(ro,normalize(rd-e),time));
}
