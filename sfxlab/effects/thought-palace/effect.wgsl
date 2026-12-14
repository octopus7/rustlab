fn palaceRay(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let o=(ro-fxCenter-vec3f(0,0.014,0))*1.09;
    let opal=vec3f(0.34,0.83,1.0);
    let gold=vec3f(1.0,0.55,0.20);
    let rose=vec3f(1.0,0.27,0.51);
    var c=fxFloor(ro,rd,vec3f(0.26,0.079,0.32),0.38);
    var depth=3.0;
    for(var i=0;i<48;i++){
        let strand=f32(i/24);
        let k=fract((f32(i%24)-t*2.7)/24.0);
        let a=k*fxTau*0.853+t*0.32+strand*3.141593;
        let h=sin(k*3.141593);
        let open=smoothstep(0.0,0.13,h);
        let rot=fxRotate(-a);
        let r=0.276+0.042*sin(t*1.7+k*fxTau);
        let p=vec3f(rot*o.xz-vec2f(r,0),o.y+0.35-0.63*k+0.025*sin(a));
        let d=vec3f(rot*rd.xz,rd.y);
        let radius=vec3f(0.078,0.033,0.016)*open;
        let b=boxRange(p,d,-radius,radius);
        let tint=mix(opal,rose,strand);
        if b.x<b.y && b.x<depth {
            depth=b.x;
            let q=p+d*b.x;
            let edge=min(radius.x-abs(q.x),radius.y-abs(q.y));
            let pattern=abs(abs(q.x)+abs(q.y)*1.4-0.037);
            let front=q.z>=radius.z-0.00005;
            let mat=mix(vec3f(0.14,0.069,0.28),tint,select(0.12,0.50,front));
            c=mat*(0.48+0.36*open)+gold*0.06;
            if front {c+=gold*fxGlow(min(abs(edge-0.005),pattern),0.0013)*0.6;}
            else {c+=gold*fxGlow(abs(q.z-0.008),0.0015);}
            c+=tint*fxGlow(q.z-radius.z,0.0019)*max(0.09,sin(15.0*k-3.0*t)*0.58);
        }
        if (i%4)==0 {
            let rel=p-vec3f(radius.x*0.78,0.0,radius.z+open*0.053);
            let rod=vec3f(0.008,0.008,0.053)*open;
            let col=boxRange(rel,d,-rod,rod);
            if col.x<col.y && col.x<depth {
                depth=col.x;
                let q=rel+d*depth;
                c=gold*(0.51+0.42*sin(q.x*223.0))+tint*fxGlow(abs(q.z)-rod.z*0.85,0.0028);
            }
            let bead=vec3f(fxPolar(a)*(r+radius.x*0.78),o.y-p.z+open*0.130).xzy;
            if dot(bead-o,rd)<depth {
                 c+=tint*fxStar(bead-o,rd,0.0039*open+0.00005)*open;
            }
        }
    }
    let center=vec3f(0.0,0.033*sin(2.0*t),0.0);
    let spin=fxRotate(1.4*t);
    let p=vec3f(spin*o.xz,o.y-center.y);
    let d=vec3f(spin*rd.xz,rd.y);
    var near=0.0;
    var far=3.0;
    var face=vec3f(0);
    for(var j=0;j<12;j++){
        let n=vec3f(fxPolar(f32(j)*fxTau/6.0),select(0.49,-0.49,j>5));
        let hit=fxPlane(p,d,n,0.084);
        if dot(n,d)<0.0 {
            if hit>near {near=hit;face=normalize(n);}
        }else{far=min(far,hit);}
    }
    if near<far && near<depth {
        depth=near;
        let q=p+d*near;
        c=fxBrass(face,d,vec3f(0.44,0.15,0.99))+opal*0.38*fxGlow(q.z,0.007);
        c+=gold*fxGlow(abs(q.z)-0.026,0.0018)*0.7;
        c+=rose*fxGlow(0.169-abs(q.z),0.014);
        c+=vec3f(0.091,0.11,0.26)*(1.0+sin(q.z*91.0+q.x*17.0+t*3.0));
    }
    c+=vec3f(0.35,0.13,0.82)*fxGlow(fxRay(center-o,rd),0.099)*0.38;
    for(var i=0;i<56;i++){
        let j=f32(i);
        let f=fract(j*0.7584+t*0.17);
        let v=vec3f(fxPolar(j*3.0+t*0.82)*(0.20+0.244*hash21(vec2f(j,7))),0.78*(f-0.5)).xzy-o;
        if dot(v,rd)<depth {c+=gold*fxGlow(fxRay(v,rd),0.0035)*sin(3.141593*f);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(palaceRay(ro, normalize(rd+offset), time) + palaceRay(ro, normalize(rd-offset), time));
}
