// Intersect a cuboctahedron with all fourteen half-spaces. At a bounce
// the inward normal at the next exit is the next reflective facet.
struct Facets {
    entry: f32,
    exit: f32,
    normalIn: vec3f,
    normalOut: vec3f,
}

fn polytope(o: vec3f,d: vec3f, size: f32) -> Facets {
    var entry=-10.0;
    var exit=10.0;
    var first=vec3f(0);
    var last=vec3f(0);
    let axes=array<vec3f,7>(vec3f(1,0,0),vec3f(0,1,0),vec3f(0,0,1),
             vec3f(1,1,1),vec3f(-1,1,1),vec3f(1,-1,1),vec3f(1,1,-1));
    for(var i=0;i<7;i++){
        let n=axes[i];
        let proj=dot(n,d);
        let span=select(1.0,1.82,i>=3)*size;
        if abs(proj)<1e-7 {
            if abs(dot(n,o))>span {entry=11.0;}
            continue;
        }
        let a=(-span-dot(n,o))/proj;
        let b=(span-dot(n,o))/proj;
        if min(a,b)>entry {
            entry=min(a,b);
            first=-sign(proj)*normalize(n);
        }
        if max(a,b)<exit {
            exit=max(a,b);
            last=sign(proj)*normalize(n);
        }
    }
    return Facets(entry,exit,first,last);
}

fn gemEdge(p: vec3f, size: f32) -> f32 {
    let q=abs(p);
    let maxFace=max(q.x,max(q.y,q.z));
    let nextFace=min(max(q.x,q.y),min(max(q.z,q.y),max(q.x,q.z)));
    let diag=(1.82*size-dot(q,vec3f(1.0)))*0.57735;
    let nextDiag=diag+1.1547*min(min(q.x,q.y),q.z);
    return min(min(size-nextFace,nextDiag),max(diag,size-maxFace));
}

fn splitRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let heading=fxRotate(time*0.48-0.71);
    let roll=fxRotate(0.43*sin(0.91*time));
    let u=heading*ro.xz;
    let v=heading*rd.xz;
    let o=vec3f(roll*vec2f(u.x,ro.y-0.346-0.018*sin(1.53*time)),u.y);
    let d=vec3f(roll*vec2f(v.x,rd.y),v.y);
    let size=0.203;
    let body=polytope(o,d,size);
    let violet=vec3f(0.83,0.065,0.85);
    let aqua=vec3f(0.12,0.97,1.0);
    let yellow=vec3f(1.0,0.69,0.14);
    var c=fxFloor(ro,rd,vec3f(0.18,0.061,0.29),0.281);
    if body.exit>body.entry && body.exit>0.0 {
        let surface=o+body.entry*d;
        let n=body.normalIn;
        var dir=refract(d,n,0.82);
        var p=surface+dir*0.0001;
        var weight=0.56;
        let edge=gemEdge(surface,size);
        let metal=fxBrass(n,d,vec3f(0.42,0.51,0.89));
        c=metal*0.31+vec3f(0.016,0.023,0.091);
        for(var i=0;i<6;i++){
            let hit=polytope(p,dir,size);
            let q=p+dir*hit.exit;
            let fold=fxFold(fxRotate(time*0.71)*q.xy,7.0);
            let ray=fxRay(p,dir);
            let inner=abs(fold.x-0.122)+1.72*abs(fold.y)-0.062;
            let ink=0.48+0.44*cos(vec3f(0.0,2.09,4.19)+31.0*q.y+23.0*q.z+time);
            let base=mix(ink,yellow,0.5+0.5*cos(41.0*q.x-time*1.2));
            let trim=fxGlow(gemEdge(q,size),0.0025);
            c+=weight*(ink*trim+base*fxGlow(inner,0.0047));
            c+=weight*vec3f(0.9,0.74,0.91)*fxStar(-p,dir,0.008);
            c+=weight*ink*0.27*exp(-ray*15.0);
            weight*=0.64;
            dir=reflect(dir,hit.normalOut);
            p=q+dir*0.0001;
        }
        c=mix(c,vec3f(0.02,0.03,0.16),0.42*exp(-edge*79.0));
        c+=mix(aqua,violet,0.5+0.5*sin(18.0*surface.z+time))*fxGlow(edge,0.0026);
        c+=pow(max(0.0,1.0-abs(dot(n,d))),2.4)*vec3f(0.35,0.39,0.61);
    }
    for(var i=0;i<18;i++) {
        let f=f32(i);
        let a=fxTau*f/18.0;
        let angle=a+0.67*time;
        let u=fxPolar(angle)*0.356;
        let pos=vec3f(u.x,0.125*sin(3.0*angle-time*0.51),u.y);
        let t=dot(pos-o,d);
        if body.exit>body.entry && t>body.entry {continue;}
        let ink=0.57+0.42*cos(vec3f(0.0,2.09,4.19)+a);
        c+=ink*fxStar(pos-o,d,0.0035);
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(splitRay(ro, normalize(rd+offset), time) + splitRay(ro, normalize(rd-offset), time));
}
