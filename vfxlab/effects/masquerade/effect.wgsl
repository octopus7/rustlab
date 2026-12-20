// Compute the shell relief, outside contours and actual eye cutouts in
// separate spaces. The two halves meet in a tapered prow over the nose.
fn maskDepth(q: vec2f) -> f32 {
    let x=abs(q.x);
    let beak=exp(-x*28.0)*(0.063-0.44*q.y);
    return 0.075+beak-1.53*x*x;
}

fn cut(p: vec3f) -> vec3f {
    let q=vec2f(abs(p.x),p.y);
    let z=abs(p.z-maskDepth(q));
    let u=fxRotate(-0.26)*(q-vec2f(0.118,0.001));
    let ellipse=length(u*vec2f(0.53,1.0))-0.119;
    let corner=max(0.24-q.x,abs(q.y-1.31*(q.x-0.206))-0.153+0.44*q.x);
    let top=abs(q.x)*0.43+0.63*q.y-0.086;
    let nose=max(top,0.59*q.x-q.y-0.16);
    let wings=min(ellipse,min(corner,nose));
    let edge=max(wings,q.x-0.326);
    let eye=length(u*vec2f(0.56,1.0))-0.041+0.21*abs(u.x);
    let shape=max(edge,-eye);
    let body=max(shape,z-0.011);
    let trim=length(vec2f(shape+0.006,z-0.010))-0.006;
    return vec3f(min(body,trim)*0.32,trim,eye);
}

fn masquerade(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let yaw=fxRotate(0.51*sin(time*1.34));
    let roll=fxRotate(0.10*cos(time*1.7));
    let u=yaw*ro.xz;
    let v=yaw*rd.xz;
    let o=vec3f(roll*vec2f(u.x,ro.y-0.323-0.023*sin(time*2.0)),u.y);
    let d=vec3f(roll*vec2f(v.x,rd.y),v.y);
    var color=fxFloor(ro,rd,vec3f(0.21,0.064,0.18),0.34);
    var depth=6.0;
    let span=boxRange(o,d,vec3f(-0.351,-0.191,-0.155),vec3f(0.351,0.272,0.245));
    let gold=vec3f(1.0,0.67,0.24);
    let ruby=vec3f(0.88,0.047,0.12);
    let teal=vec3f(0.022,0.58,0.61);
    var t=span.x;
    for(var i=0;i<122 && t<span.y;i++) {
        let p=o+d*t;
        let h=cut(p);
        if h.x<0.00022 {
            depth=t;
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*cut(p+e.xyy).x+e.yyx*cut(p+e.yyx).x+
                            e.yxy*cut(p+e.yxy).x+e.xxx*cut(p+e.xxx).x);
            let q=vec2f(abs(p.x),p.y);
            let tint=select(teal,ruby,p.x>0.0);
            let tile=fxRotate(0.77)*vec2f(q.x,q.y*0.71);
            let check=fract(tile*21.0);
            let border=min(min(check.x,1.0-check.x),min(check.y,1.0-check.y));
            let phase=fract((floor(21.0*tile.x)+floor(21.0*tile.y))*0.5);
            let enamel=mix(tint*0.45,vec3f(0.92,0.71,0.46),phase);
            let brass=fxBrass(n,d,gold);
            color=fxBrass(n,d,enamel)+enamel*0.31+0.27*brass*fxGlow(border,0.037);
            let curl=abs(h.z-0.034-0.007*cos(154.0*q.x));
            let center=abs(q.x*0.91+abs(p.y-0.064)*0.49-0.027);
            color+=gold*0.91*fxGlow(curl,0.0018);
            color+=gold*0.86*fxGlow(center,0.0023);
            if h.y<0.0011 {color=brass+gold*0.21;}
            break;
        }
        t+=h.x;
    }

    // Crowning fan of peacock feathers on the left temple.
    for(var j=0;j<6;j++){
        let f=f32(j);
        let base=vec3f(-0.219,0.081,-0.044);
        let dir=fxPolar(1.24+0.334*f+0.106*sin(time*2.3+f));
        let len=0.184+0.114*sin(0.73+f*0.63);
        let along=normalize(vec3f(dir,0.33*sin(time*1.3+f)));
        let side=normalize(vec3f(dir.y,-dir.x,0));
        let normal=normalize(cross(side,along));
        let dist=fxPlane(o-base,d,normal,0.0);
        if dist<0.0 || dist>depth {continue;}
        let p=o+d*dist-base;
        let k=dot(p,along)/len;
        if k<=0.0 || k>=1.0 {continue;}
        let x=dot(p,side)+0.016*sin(k*3.14159);
        let width=sin(k*3.14159)*0.040;
        if abs(x)>width {continue;}
        depth=dist;
        let throat=cos(k*161.0-abs(x)*459.0);
        let pigment=mix(teal,vec3f(0.126,0.16,0.52),k);
        let seed=length(vec2f(x,(k-0.72)*0.139));
        color=pigment*(0.76+0.22*throat)+gold*fxGlow(x,0.0011);
        color=mix(color,vec3f(0.078,0.018,0.19),1.0-smoothstep(0.012,0.015,seed));
        color+=gold*fxGlow(seed-0.018,0.0014);
    }
    // Trace the two triangles of each silk segment. Shared end points
    // preserve smooth highlights across adjacent folds.
    for(var j=0;j<4;j++) {
        let side=select(-1.0,1.0,j%2==0);
        let bias=select(-0.33,0.49,j<2);
        var prevA=vec3f(0.0);
        var prevB=vec3f(0.0);
        for(var k=0;k<=26;k++){
            let f=f32(k)/26.0;
            let angle=bias+9.0*f-3.4*time;
            let width=select(0.023,0.017,j>=2)*(1.0-f*0.72);
            let p=vec3f(side*(0.275+0.126*f*sin(angle+bias)),-0.007-0.285*f,-0.067+0.17*f*cos(angle));
            let tangent=vec3f(side*0.126*(sin(angle+bias)+9.0*f*cos(angle+bias)),-0.285,
                0.17*(cos(angle)-9.0*f*sin(angle)));
            let twist=normalize(cross(tangent,vec3f(0.28*sin(angle),0.0,1.0)));
            let a=p-width*twist;
            let b=p+width*twist;
            if k>0 {
                for(var halfId=0;halfId<2;halfId++){
                    let c=select(prevB,a,halfId==1);
                    let e=prevA-c;
                    let g=b-c;
                    let n=cross(e,g);
                    let den=dot(n,d);
                    if abs(den)<0.00000001 {continue;}
                    let dist=dot(n,c-o)/den;
                    if dist<0.0 || dist>depth {continue;}
                    let h=o+dist*d-c;
                    let uv=vec2f(dot(cross(h,g),n),dot(cross(e,h),n))/dot(n,n);
                    if min(uv.x,uv.y)<0.0 || uv.x+uv.y>1.0 {continue;}
                    let u=select(uv.x,1.0-uv.y,halfId==1);
                    let v=select(uv.y,1.0-uv.x,halfId==1);
                    let sheen=0.44+0.59*abs(sin(angle-(1.0-v)*9.0/26.0));
                    let ink=select(select(teal,ruby,side>0),gold,j>=2);
                    color=ink*sheen+gold*0.48*fxGlow(min(u,1.0-u),0.044);
                    depth=dist;
                }
            }
            prevA=a;
            prevB=b;
        }
    }
    for(var j=0;j<46;j++) {
        let f=f32(j);
        let age=fract(f*0.618034+time*0.39);
        let q=fxPolar(f*2.32+0.82*age)*0.344;
        let delta=vec3f(q.x,-0.31+0.55*age,q.y)-o;
        if dot(delta,d)<depth {
            let w=0.0015+0.0021*hash21(vec2f(f,7.4));
            color+=gold*sin(age*3.14159)*fxStar(delta,d,w);
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(masquerade(ro, normalize(rd+offset), time) + masquerade(ro, normalize(rd-offset), time));
}
