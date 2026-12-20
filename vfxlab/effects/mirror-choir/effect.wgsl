fn mirrorHub(index:f32,t:f32)->vec3f{
    let a=index*fxTau*3.0/7.0+t*0.29;
    return vec3f(fxPolar(a)*0.324,0.107*sin(2.0*a+t*0.72)).xzy;
}
fn choirHue(k:f32)->vec3f{
    let rgb=0.5+0.5*cos(vec3f(0.0,4.19,2.09)+vec3f(k*fxTau/7.0));
    return 0.091+0.96*rgb*rgb;
}
fn choirRay(ro:vec3f,ray:vec3f,t:f32)->vec3f{
    let tilt=fxRotate(-0.41+0.16*sin(t*1.1));
    let offset=ro-fxCenter;
    let o=vec3f(offset.x,tilt*offset.yz);
    let rd=vec3f(ray.x,tilt*ray.yz);
    let silver=vec3f(0.701,0.742,0.977);
    let brass=vec3f(1.0,0.589,0.251);
    let pulse=t*2.2;
    var c=fxFloor(ro,ray,vec3f(0.11,0.114,0.218),0.39);
    var depth=4.0;
    for(var i=0;i<7;i++){
        let k=f32(i);
        let center=mirrorHub(k,t);
        let front=normalize(mirrorHub(k+1.0,t)+mirrorHub(k-1.0,t)-center*2.0);
        let tangent=normalize(cross(vec3f(0,1,0),front));
        let vertical=cross(front,tangent);
        let basis=transpose(mat3x3f(tangent,vertical,front));
        let p=basis*(o-center);
        let d=basis*rd;
        let tint=choirHue(k);
        let hot=exp(-abs(fract((pulse-k)/7.0+0.5)-0.5)*17.0);
        let bounds=boxRange(p,d,vec3f(-0.089,-0.164,-0.028),vec3f(0.089,0.164,0.028));
        if bounds.y<=bounds.x{continue;}
        let z=fxPlane(p,d,vec3f(0,0,1),0.0);
        if z>0.0&&z<depth{
            let q=p+d*z;
            let shape=abs(q.x)+0.49*abs(q.y);
            if shape<0.069 {
                let n=normalize(vec3f(2.6*q.xy,sign(-d.z)));
                let view=reflect(d,n);
                let facet=0.47+0.51*cos(view.y*6.0-view.x*2.0);
                let stripe=fxGlow(view.x+0.38*view.y-0.3,0.106);
                c=vec3f(0.094,0.141,0.265)+tint*(facet*0.47+0.26*hot);
                c+=silver*(0.72*stripe+0.28*abs(view.y)+0.43*fxGlow(shape-0.061,0.002));
                c+=brass*fxGlow(shape-0.046,0.0011)*0.63;
                c+=tint*0.49*fxGlow(shape,0.016);
                depth=z;
            }
        }
        let v=vec3f(0.069,0,0);
        let u=vec3f(0,0.141,0);
        var s=bounds.x;
        for(var j=0;j<48;j++){
            if s>min(depth,bounds.y){break;}
            let q=p+d*s;
            let x=abs(q);
            let span=v-u;
            let dn=x-u-span*clamp(dot(span,x-u)/dot(span,span),0.0,1.0);
            let a=length(dn)-0.008;
            let b=length(x-u)-0.016;
            let c2=length(x-v)-0.012;
            if min(a,min(b,c2))<0.00034 {
                let n=normalize(select(select(dn,x-u,b<a),x-v,c2<min(a,b)))*sign(q);
                let metal=select(silver,brass,min(c2,b)<a);
                c=fxBrass(n,d,metal)+tint*hot*0.68;
                depth=s;
                break;
            }
            s+=min(a,min(b,c2));
        }
    }
    for(var i=0;i<7;i++){
        let k=f32(i);
        let a=mirrorHub(k,t);
        let b=mirrorHub(k+1.0,t);
        let path=fxTrail(o,rd,a,b);
        let tint=choirHue(k);
        let heat=exp(-8.0*abs(fract((pulse-k-path.y)/7.0+0.5)-0.5));
        if path.z<=depth+0.002{
            c+=tint*(0.57+0.69*heat)*fxGlow(path.x,0.0025);
            c+=tint*0.21*heat*fxGlow(path.x,0.014);
        }
        let f=fract((pulse-k)/7.0)*7.0;
        if f<=1.0{
            let spark=mix(a,b,f)-o;
            if dot(spark,rd)<depth+0.003{
                c+=(tint+0.24)*fxStar(spark,rd,0.011);
            }
        }
        for(var j=0;j<6;j++){
            let index=f32(j)+6.0*k;
            let h=fract(index*0.621+t*0.26);
            let s=a+vec3f(fxPolar(index*13.0+t)*0.058,0.48*h-0.24).xzy-o;
            if dot(s,rd)<depth{c+=tint*fxStar(s,rd,0.0026)*sin(h*3.141593)*0.74;}
        }
        let q=a-o;
        c+=tint*0.74*fxGlow(fxRay(q,rd),0.011);
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(choirRay(ro, normalize(rd+offset), time) + choirRay(ro, normalize(rd-offset), time));
}
