fn spoon(p:vec3f,b:f32)->vec2f{
    let curve=p.x-b*pow(max(p.y,0.0),2.0);
    let bowl=vec3f(curve,p.y-0.191,p.z);
    let shell=length(bowl*vec3f(1.31,0.82,2.3))-0.081;
    let scoop=max(abs(shell)-0.0035,bowl.z);
    let stem=max(abs(p.y+0.067)-0.192,length(vec2f(curve,p.z*1.34))-0.012);
    let handle=length(vec3f(p.x,(p.y+0.236)*0.43,p.z*1.7))-0.033;
    let d=min(min(stem,handle),scoop);
    return vec2f(d,select(0.0,1.0,abs(p.y+0.186)<0.007||abs(p.y-0.08)<0.006));
}
fn bendRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let silver=vec3f(0.671,0.743,0.972);
    let gold=vec3f(1.0,0.52,0.131);
    let plum=vec3f(0.676,0.094,1.0);
    let o=(ro-fxCenter)*1.056;
    var c=fxFloor(ro,rd,plum*0.181,0.36);
    var depth=4.0;
    let pulse=sin(2.1*t);
    for(var j=0;j<3;j++){
        let k=f32(j-1);
        let center=vec3f(0.216*k,0.042*sin(2.8*t+k),-0.073*abs(k));
        let twist=fxRotate(0.461*k+0.483*cos(t+k));
        let tilt=fxRotate(k*0.161+0.089*cos(t*2.0+k));
        let rel=vec3f(tilt*(o-center).xy,o.z-center.z);
        let vel=vec3f(tilt*rd.xy,rd.z);
        let p=vec3f(twist*rel.xz,rel.y).xzy;
        let d=vec3f(twist*vel.xz,vel.y).xzy;
        let b=1.331*sin(2.1*t-0.51*k);
        let range=boxRange(p,d,vec3f(-0.223,-0.327,-0.069),vec3f(0.223,0.321,0.069));
        var s=range.x;
        for(var i=0;i<106;i++){
            if s>min(range.y,depth){break;}
            let q=p+d*s;
            let h=spoon(q,b);
            if h.x<0.00032{
                let e=vec2f(0.00023,0);
                let n=normalize(vec3f(spoon(q+e.xyy,b).x,spoon(q+e.yxy,b).x,spoon(q+e.yyx,b).x)-h.x);
                c=fxBrass(n,d,mix(silver,gold,h.y));
                c+=plum*fxGlow(q.y-0.121*pulse,0.014);
                if q.y< -0.203{c+=gold*fxGlow(abs(q.x)+abs(q.y+0.252)*0.58-0.021,0.0019);}
                depth=s;
                break;
            }
            s+=h.x*0.345;
        }
        for(var i=0;i<27;i++){
            let f=fract(f32(i)*0.689+t*0.516);
            let u=f*fxTau*2.3+t*3.3;
            let v=vec3f(fxPolar(u)*0.078,0.49*f-0.234).xzy;
            let q=v+vec3f(b*pow(max(v.y,0.0),2.0),0,0)-p;
            if dot(q,d)<depth{c+=plum*fxStar(q,d,0.0032)*sin(f*3.14159);}
        }
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(bendRay(ro, normalize(rd+offset), time) + bendRay(ro, normalize(rd-offset), time));
}
