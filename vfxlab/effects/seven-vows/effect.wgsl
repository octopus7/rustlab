const gold=vec3f(0.97,0.66,0.21);

fn seat(i:f32,t:f32)->vec3f {
    let a=i*fxTau/7.0;
    let v=fxPolar(a+0.36*t);
    return vec3f(0.265*v,0.095*sin(a*2.0-2.1*t));
}
fn jewel(i:f32)->vec3f {
    return vec3f(0.51)+0.46*cos(vec3f(0,2.0944,4.1888)+vec3f(i*fxTau/7.0));
}
fn vows(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let r=fxRotate(0.56*sin(t*1.48));
    let a=r*ro.xz;
    let b=r*rd.xz;
    let o=vec3f(a.x,ro.y-0.313,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let phase=t*2.7;
    var col=fxFloor(ro,rd,gold*0.11,0.294);
    var depth=7.0;
    for(var j=0;j<7;j++){
        let f=f32(j);
        let p=seat(f,t);
        let hot=pow(0.5+0.5*cos(f*fxTau/7.0-phase),11.0);
        let size=0.053+0.013*hot;
        let bound=fxBall(o-p,d,0.099);
        var k=bound.x;
        for(var m=0;m<31 && k<min(depth,bound.y);m++){
            let q=o+d*k-p;
            let g=fxFold(fxRotate(t*1.09+f)*q.xy,6.0);
            let dist=(g.x+0.91*abs(q.z)-size)*0.69;
            if dist<0.00038 {
                depth=k;
                let shade=0.51+0.31*cos(1.0472*g.z-1.09*t-f)+0.12*sign(q.z);
                let rim=fxGlow(abs(g.y)-g.x*0.57735,0.0019);
                col=jewel(f)*(shade+0.21*hot)+gold*(0.42*rim+fxGlow(q.z,0.0024));
                break;
            }
            k+=dist;
        }
    }
    for(var j=0;j<7;j++){
        let f=f32(j);
        let p=seat(f,t);
        let q=seat(f+3.0,t);
        let hot=pow(0.5+0.5*cos(f*fxTau/7.0-phase),11.0);
        let edge=fxTrail(o,d,p,q);
        if edge.z<depth {
            col+=mix(jewel(f),jewel(f+3.0),edge.y)*fxGlow(edge.x,0.0029)*(0.63+hot);
            col+=gold*fxGlow(edge.x,0.0012)*0.36;
        }
        let line=fxTrail(o,d,p,seat(f+1.0,t));
        if line.z<depth {col+=gold*fxGlow(line.x,0.0021)*0.59;}
        if dot(p-o,d)<depth+0.083 {
            col+=jewel(f)*fxGlow(fxRay(p-o,d),0.032)*hot*0.41;
            col+=gold*fxStar(p-o,d,0.0051)*hot;
        }
        for(var m=0;m<9;m++){
            let h=f32(m);
            let u=fract(t*0.71+h*0.618);
            let v=fxPolar(h*2.4+u*1.9);
            let spark=p+vec3f(v*0.108*u,0.163*u*sin(h));
            if dot(spark-o,d)<depth {col+=jewel(f)*fxGlow(fxRay(spark-o,d),0.0027)*sin(u*3.14159)*(0.29+hot);}
        }
    }
    let plane=fxPlane(o,d,vec3f(0,0,1),0.0);
    if plane>0.0 && plane<depth {
        let q=(o+d*plane).xy;
        let f=fxFold(fxRotate(-0.36*t)*q,7.0);
        let crest=abs(abs(f.x-0.032)*0.45+abs(f.y)-0.009);
        let band=abs(abs(length(q)-0.182)-0.008);
        col+=gold*(fxGlow(crest,0.0017)*0.58+fxGlow(band,0.0016)*0.33);
    }
    col+=gold*fxStar(-o,d,0.008+0.003*cos(t*3.8));
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(vows(ro,normalize(rd+v),time)+vows(ro,normalize(rd-v),time));
}
