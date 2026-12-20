fn thoughtPath(a:f32,t:f32,phase:f32)->vec3f{
    let w=fxPolar(a)*0.11-fxPolar(-2.0*a)*0.221;
    let p=vec3f(w,0.129*sin(3.0*a+t*0.491));
    let tangent=normalize(vec3f(-0.11*sin(a)+0.442*sin(2.0*a),0.11*cos(a)+0.442*cos(2.0*a),0.387*cos(3.0*a+t*0.491)));
    let side=normalize(cross(tangent,vec3f(0,0,1)));
    let twist=a*11.0+phase+t*2.7;
    return p+(0.021+0.006*sin(a*5.0+t*2.13))*(side*cos(twist)+cross(tangent,side)*sin(twist));
}
fn tangleRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let spin=fxRotate(0.307*t);
    let tilt=fxRotate(0.419*sin(t*0.747));
    let rel=ro-fxCenter;
    let offset=vec3f(tilt*rel.xz,rel.y).xzy;
    let view=vec3f(tilt*rd.xz,rd.y).xzy;
    let o=vec3f(spin*offset.xy,offset.z);
    let d=vec3f(spin*view.xy,view.z);
    let gold=vec3f(1.0,0.688,0.149);
    let cobalt=vec3f(0.092,0.337,0.977);
    let rose=vec3f(1.0,0.116,0.411);
    var c=fxFloor(ro,rd,vec3f(0.191,0.071,0.227),0.387);
    var depth=4.0;
    var bloom=vec3f(0);
    for(var j=0;j<3;j++){
        let phase=f32(j)*fxTau/3.0;
        let color=select(select(cobalt,rose,j==1),gold,j==2);
        var a=thoughtPath(0.0,t,phase);
        var halo=0.0;
        for(var i=1;i<=213;i++){
            let alpha=f32(i)*fxTau/213.0;
            let b=thoughtPath(alpha,t,phase);
            let segment=fxTrail(o,d,a,b);
            let radius=0.0114;
            halo=max(halo,fxGlow(segment.x,0.014));
            if segment.x<radius{
                let tangent=normalize(b-a);
                let invSlope=inverseSqrt(max(0.044,1.0-dot(tangent,d)*dot(tangent,d)));
                let closest=segment.z-sqrt(max(0.0,radius*radius-segment.x*segment.x))*invSlope;
                let along=dot(o+d*closest-a,tangent);
                let s=select(segment.z-sqrt(max(0.0,radius*radius-segment.x*segment.x)),closest,along>=0.0&&along<=length(b-a));
                if s<depth{
                    depth=s;
                    let p=o+d*s;
                    let span=b-a;
                    let q=mix(a,b,clamp(dot(p-a,span)/dot(span,span),0.0,1.0));
                    let n=normalize(p-q);
                    let pulse=pow(max(0.0,cos(alpha-t*1.47-phase)),27.0);
                    c=fxBrass(n,d,color)*0.78+color*(0.28+0.67*pulse);
                }
            }
            a=b;
        }
        bloom+=color*halo*0.196;
        let head=thoughtPath(t*1.47+phase,t,phase);
        if dot(head-o,d)<depth+0.03{bloom+=(color+0.21)*fxStar(head-o,d,0.0091);}
    }
    for(var i=0;i<62;i++){
        let k=f32(i);
        let f=fract(t*0.236+k*0.691);
        let a=k*0.713+t*0.783;
        let p=thoughtPath(a,t,k)*1.11+vec3f(0,0.11*f,0)-o;
        if dot(p,d)<depth{bloom+=mix(gold,rose,hash21(vec2f(k,2)))*fxStar(p,d,0.0024)*sin(f*3.14159);}
    }
    return c+bloom;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(tangleRay(ro, normalize(rd+offset), time) + tangleRay(ro, normalize(rd-offset), time));
}
