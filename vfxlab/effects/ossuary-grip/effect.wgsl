// Intersect a rounded bone directly. Compare the finite cylinder and
// both spherical ends to retain stable silhouettes even looking down a limb.
struct Surface {
    t: f32,
    n: vec3f,
    mat: f32,
}

fn orb(o: vec3f, d: vec3f, a: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let range=fxBall(o-a,d,r);
    if range.x<0 || range.x>=hit.t || range.y<0 { return hit; }
    return Surface(range.x,(o+d*range.x-a)/r,mat);
}

fn capsule(o: vec3f, d: vec3f, a: vec3f, b: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let span=fxTrail(o,d,a,b);
    if span.x>r { return hit; }
    let v=normalize(b-a);
    let delta=o-a;
    let p=delta-dot(delta,v)*v;
    let q=d-dot(d,v)*v;
    let A=dot(q,q);
    let B=dot(q,p);
    let C=dot(p,p)-r*r;
    let det=B*B-A*C;
    if det>=0.0 && A>1e-7 {
        let t=(-B-sqrt(det))/A;
        let h=dot(delta+t*d,v);
        if h>0.0 && h<length(b-a) && t>0.0 && t<hit.t {
            return Surface(t,normalize(p+t*q),mat);
        }
    }
    return orb(o,d,a,r,mat,orb(o,d,b,r,mat,hit));
}

// Each phalanx has paired condyles. Keep the joints separate so the hand
// can close around the soul without changing the length of a finger.
fn bone(o: vec3f, d: vec3f, a: vec3f, b: vec3f, r: f32, hit: Surface) -> Surface {
    if fxTrail(o,d,a,b).x>1.7*r { return hit; }
    let side=normalize(cross(b-a,vec3f(0,0.49,1)))*r*0.5;
    var h=capsule(o,d,a,b,r,1,hit);
    h=orb(o,d,a,r*1.27,1,h);
    h=orb(o,d,b+side,r*1.11,1,h);
    h=orb(o,d,b-side,r*1.11,1,h);
    return h;
}

fn finger(axis: vec3f, arc: f32, size: f32) -> vec3f {
    return (cos(arc)*axis+sin(arc)*vec3f(0,0,1))*size;
}

fn grasp(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let twist=fxRotate(0.53*sin(time*1.13)-0.17);
    let xz=twist*ro.xz;
    let dir=twist*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let close=0.5+0.5*cos(2.04*time+0.8);
    let lift=0.045+0.065*close;
    let w=vec3f(0,0.118+lift,-0.072);
    let soul=w+vec3f(0,0.235+0.061*close,0.156);
    let violet=vec3f(0.51,0.098,1.07);
    let rose=vec3f(1.16,0.22,0.52);
    let gold=vec3f(1.02,0.59,0.24);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0);
    var h=Surface(select(10.0,floorT,floorT>0.0),vec3f(0,1,0),0.0);
    // Paired forearm bones and a cluster of small carpal bones.
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==1);
        h=bone(o,d,vec3f(0.031*s,-0.08,-0.112),w+vec3f(0.031*s,-0.027,0),0.022,h);
        for(var k=0;k<3;k++){
            let point=w+vec3f((f32(k)-1.0)*0.048+0.003*s,s*0.013,0.007*sin(f32(k)*2.7));
            h=orb(o,d,point,0.026,1,h);
        }
    }
    for(var j=0;j<4;j++){
        let k=f32(j)-1.5;
        let reach=1.0-0.064*k*k+0.034*k;
        let root=w+vec3f(k*0.037,0.014,0.005);
        let base=w+vec3f(k*0.073,0.157*reach,0.021*k*k);
        let axis=normalize(vec3f((0.32-0.17*close)*k,1,0));
        let curl=normalize(vec3f((0.18-0.61*close)*k,1,0));
        let flex=0.49*close+0.068*k*k;
        let p=base+finger(axis,flex-0.18,0.123*reach);
        let q=p+finger(curl,flex*1.8+0.34,0.091*reach);
        let r=q+finger(curl,flex*2.7+0.69,0.071*reach);
        h=bone(o,d,root,base,0.0175,h);
        h=bone(o,d,base,p,0.0168,h);
        h=bone(o,d,p,q,0.0138,h);
        h=bone(o,d,q,r,0.012,h);
        if j==1 {
            h=capsule(o,d,mix(base,p,0.45),mix(base,p,0.58),0.021,2,h);
        }
    }
    let a=w+vec3f(0.051,0.012,0.014);
    let b=a+vec3f(0.105,0.076,0.064+0.027*close);
    let c=b+vec3f(0.057-0.068*close,0.068,0.057);
    let e=c+vec3f(-0.015-0.042*close,0.052,0.036);
    h=bone(o,d,a,b,0.021,h);
    h=bone(o,d,b,c,0.018,h);
    h=bone(o,d,c,e,0.014,h);
    // The broken wrist chain rises with the hand.
    for(var j=0;j<14;j++){
        let phi=f32(j)*fxTau/14.0;
        let q=fxPolar(phi);
        let v=fxPolar(phi+fxTau/14.0);
        let offset=w-vec3f(0,0.067,0.024);
        let s=offset+vec3f(q.x*0.081,0.016*q.y,q.y*0.069);
        let end=offset+vec3f(v.x*0.081,0.016*v.y,v.y*0.069);
        h=capsule(o,d,s,end,0.011,2,h);
        if j%2==1 {
            h=orb(o,d,s,0.015,2,h);
            h=orb(o,d,s+vec3f(q.x,-0.28,q.y)*0.011,0.009,4,h);
        }
    }
    // A rotating double pyramid traps the soul. Each cap has six facets.
    for(var k=0;k<12;k++){
        let face=fxPolar(f32(k)*fxTau/6.0+1.3*time);
        let normal=normalize(vec3f(face.x,select(0.62,-0.62,k>=6),face.y));
        let t=fxPlane(o-soul,d,normal,0.049);
        if t>0.0 && t<h.t {
            let p=o+d*t-soul;
            let side=fxFold(fxRotate(-1.3*time)*p.xz,6.0);
            if (side.x+0.62*abs(p.y))*0.84991<0.04904 {
                h=Surface(t,normal,3.0);
            }
        }
    }
    let p=o+d*h.t;
    var col=studio(rd);
    if h.mat==0.0 && floorT>0.0 {
        let r=length(p.xz);
        let fold=fxFold(fxRotate(time*0.39)*p.xz,12.0);
        let a0=abs(fold.x-0.294)+1.54*abs(fold.y);
        let b0=abs(fold.x-0.31)+abs(fold.y);
        let seal=fxGlow(r-0.26,0.002)+fxGlow(r-0.349,0.0018)+fxGlow(a0-0.047,0.0019);
        col+=violet*(0.23*exp(-9.4*r*r)+0.63*seal);
        col+=rose*fxGlow(b0-0.014,0.0021);
        let pool=(p.xz+vec2f(0,0.093))*vec2f(0.87,1.0);
        let radius=length(pool);
        let a1=atan2(pool.y,pool.x)-2.4*time;
        let wave=fbm3(vec3f(fxPolar(a1)*5.5,radius*37.0));
        let brim=radius+0.044*(wave-0.5);
        col*=smoothstep(0.019,0.129,brim);
        col+=rose*(0.67*fxGlow(brim-0.104,0.0048)+0.18*fxGlow(brim-0.13,0.002));
        col+=violet*fxGlow(radius-0.10,0.032)*(0.5+0.26*cos(163.0*brim+6.9*time));
    } else if h.mat>0.0 {
        let n=h.n;
        let rim=pow(clamp(1.0+dot(n,d),0,1),2.7);
        let key=max(dot(n,normalize(vec3f(-0.51,0.84,0.52))),0.0);
        let light=max(0.0,dot(n,normalize(soul-p)))*exp(-13.0*length(soul-p));
        let stain=fbm3(p*58.0)+0.26*noise3(p*129.0);
        col=vec3f(0.85,0.737,0.51)*(0.23+0.65*key)*(0.51+0.62*stain);
        col+=violet*(rim*0.62+light*2.9)+rose*exp(-24.0*max(0.0,p.y));
        if h.mat==2.0 {col=fxBrass(n,d,gold);}
        if h.mat==4.0 {col=vec3f(1.1,0.24,0.46)+rose*(rim+key);}
        if h.mat==3.0 {
            let part=p-soul;
            let glow=fbm3(part*31.0+vec3f(0,-1.9*time,0));
            let facet=fxFold(fxRotate(-1.3*time)*part.xz,6.0);
            let line=fxGlow(facet.x*0.577-abs(facet.y),0.0017)+fxGlow(part.y,0.0013);
            col=mix(rose,violet,0.41+0.45*n.x)*(0.54+0.66*glow+0.66*n.y);
            col+=vec3f(1.05,0.6,0.98)*line+rim*rose;
        }
    }
    let delta=soul-o;
    if h.mat==3.0 || dot(delta,d)<h.t+0.08 {
        col+=rose*fxStar(delta,d,0.009)*(0.79+0.43*close);
        col+=violet*0.51*exp(-81.0*pow(fxRay(delta,d),2.0));
    }
    for(var j=0;j<73;j++){
        let id=f32(j);
        let age=fract(time*0.39+0.618*id);
        let phase=id*2.137+5.4*age;
        let ring=fxPolar(phase)*(1.0-age*age)*(0.24+0.094*hash21(vec2f(0.13,id)));
        let point=soul*age+vec3f(ring.x,0.026,ring.y);
        if dot(point-o,d)<h.t {
            col+=mix(violet,rose,age)*fxGlow(fxRay(point-o,d),0.0023)*sin(age*3.14159);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(grasp(ro,normalize(rd+e),time)+grasp(ro,normalize(rd-e),time));
}
