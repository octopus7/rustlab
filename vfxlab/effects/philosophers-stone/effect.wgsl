struct Facets {
    entry: f32,
    exit: f32,
    face: vec3f
}

fn clipPlane(hit: Facets,p: vec3f,d: vec3f,n: vec3f,w: f32) -> Facets {
    var result=hit;
    let h=w-dot(n,p);
    let den=dot(n,d);
    if abs(den)<1e-7 {
        if h<0.0 {result.exit=-1.0;}
    } else {
        let depth=h/den;
        if den>0.0 {result.exit=min(depth,hit.exit);}
        else if depth>hit.entry {result.entry=depth; result.face=normalize(n);}
    }
    return result;
}

fn brilliant(o: vec3f,d: vec3f) -> Facets {
    var h=Facets(0.0,5.0,vec3f(0.0));
    for(var i=0;i<7;i++){
        let a=f32(i)*fxTau/7.0;
        let q=fxPolar(a);
        let s=fxPolar(a+fxTau/14.0);
        h=clipPlane(h,o,d,vec3f(q.x,0.19,q.y),0.121);
        h=clipPlane(h,o,d,vec3f(s.x,0.78,s.y),0.154);
        h=clipPlane(h,o,d,vec3f(q.x,-0.701,q.y),0.144);
    }
    h=clipPlane(h,o,d,vec3f(0,1,0),0.168);
    return h;
}

fn arcPattern(p: vec2f,i: i32) -> f32 {
    let y=select(p.y,-p.y,i>=2);
    let triangle=abs(max(-y-0.55,0.866*abs(p.x)+0.5*y-0.55));
    let bar=max(abs(y-0.04),abs(p.x)-0.89);
    return select(triangle,min(triangle,bar),i%2==1);
}

fn philosopher(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let center=vec3f(0,0.345+0.023*cos(t*2.47),0);
    let pivot=ro-center;
    let mat=fxRotate(0.69*t);
    let u=mat*pivot.xz;
    let v=mat*rd.xz;
    let o=vec3f(u.x,pivot.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let hit=brilliant(o,d);
    let fire=vec3f(1.0,0.084,0.023);
    let gold=vec3f(1.0,0.57,0.105);
    var c=fxFloor(ro,rd,fire*0.23,0.33);
    var depth=7.0;
    if hit.entry<hit.exit {
        depth=hit.entry;
        let n=hit.face;
        let p=o+d*hit.entry;
        let len=hit.exit-hit.entry;
        let reflectRay=reflect(d,n);
        let r=refract(d,n,0.658);
        let key=fxBrass(n,d,vec3f(0.72,0.036,0.091));
        let facet=max(0.0,dot(n,normalize(vec3f(-0.72,0.67,0.35))));
        c=vec3f(0.031,0.004,0.036)+0.41*key+vec3f(0.37,0.008,0.113)*facet;
        c+=vec3f(0.94,0.27,0.21)*pow(abs(reflectRay.x),17.0);
        var heart=0.0;
        for(var i=0;i<31;i++){
            let q=p+r*len*(f32(i)+0.5)/31.0;
            let flow=fxRotate(q.y*12.0-t*1.89)*q.xz;
            let sample=fbm3(vec3f(flow*23.0,q.y*21.0-t*2.26));
            heart+=exp(-40.0*abs(sample-0.57))*exp(-79.0*dot(q,q));
        }
        c+=vec3f(1.0,0.117,0.032)*(0.13+0.73*facet)*heart*0.169;
        c+=gold*0.38*fxGlow(len-0.003,0.009);
        c+=fire*(0.16+0.083*cos(t*3.51))*(1.0-exp(-len*12.0));
        c+=vec3f(0.85,0.42,0.33)*pow(max(0.0,dot(reflectRay,normalize(vec3f(-0.81,0.68,0.43)))),8.0);
    }
    if rd.y<0.0 && depth>5.0 {
        let ground=ro.xz-rd.xz*ro.y/rd.y;
        let r=length(ground);
        let petal=fxFold(fxRotate(-0.18*t)*ground,8.0);
        let lattice=abs(abs(petal.x-0.176)*0.43+abs(petal.y)-0.052);
        let line=min(lattice,min(abs(r-0.317),abs(r-0.302)));
        c+=gold*fxGlow(line,0.0019)*(0.33+0.13*cos(7.0*petal.z+2.6*t));
        c+=fire*0.39*exp(-r*r*68.0);
    }
    // Four seals are unique silhouettes, with the supporting rings crossing
    // behind and ahead of the jewel according to each ray's true depth.
    let axes=array<vec3f,2>(normalize(vec3f(0.62,0.71,0.39)),normalize(vec3f(-0.66,0.57,-0.48)));
    for(var j=0;j<2;j++) {
        let n=axes[j];
        let x=normalize(cross(n,vec3f(0,0,1)));
        let z=cross(n,x);
        let plane=fxPlane(pivot,rd,n,0.0);
        if plane>0.0 && plane<depth {
            let p=pivot+rd*plane;
            let q=vec2f(dot(p,x),dot(p,z));
            let dist=abs(length(q)-0.251-0.037*f32(j));
            let angle=atan2(q.y,q.x);
            let ticks=abs(sin(39.0*angle+timeTurn(t,j)));
            c+=gold*(0.78*fxGlow(dist,0.0022/max(0.41,abs(dot(rd,n))))+0.28*fxGlow(dist-0.008,0.0016)*exp(-ticks*5.0));
        }
        for(var k=0;k<2;k++){
            let turn=select(t*0.97,1.43-t*0.69,j==1)+f32(k)*3.141592;
            let q=fxPolar(turn)*(0.251+0.037*f32(j));
            let delta=q.x*x+q.y*z-pivot;
            let axis=normalize(vec3f(-rd.z,0.0,rd.x));
            let pos=vec2f(dot(delta,axis),dot(delta,cross(rd,axis)))/0.036;
            let radius=length(pos);
            if radius>4.0 || dot(delta,rd)>depth {continue;}
            let rune=arcPattern(pos,j*2+k);
            let line=min(abs(radius-1.51),rune);
            let tint=select(gold,vec3f(0.91,0.33,0.145),j==1);
            c=mix(c,vec3f(0.091,0.026,0.035),0.88*(1.0-smoothstep(1.44,1.55,radius)));
            c+=tint*fxGlow(line,0.061);
        }
    }
    for(var k=0;k<41;k++){
        let f=f32(k);
        let age=fract(f*0.619+0.43*t);
        let pos=fxPolar(f*2.29+age*2.7+hash21(vec2f(5.28,f))*2.41)*(0.116+0.073*sin(age*3.14159));
        let delta=vec3f(pos.x,age*0.511-0.243,pos.y)-pivot;
        if dot(delta,rd)<depth {
            c+=gold*fxStar(delta,rd,0.0021)*sin(3.14159*age)*0.92;
        }
    }
    return c+fire*0.11*fxGlow(fxRay(pivot,rd),0.14);
}

fn timeTurn(t: f32, i: i32) -> f32 {
    return select(t*4.31,-t*5.13,i==1);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=(dpdx(rd)+dpdy(rd))*0.224;
    return 0.5*(philosopher(ro,normalize(rd+shift),time)+philosopher(ro,normalize(rd-shift),time));
}
