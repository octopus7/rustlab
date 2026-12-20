fn glider(a:f32,k:f32)->vec3f{
    let r=0.277+0.052*sin(a*3.0+k);
    return vec3f(fxPolar(a)*r,0.194*sin(2.0*a+0.81*k)+0.063*cos(k*3.74)).xzy;
}
fn paperWing(o:vec3f,d:vec3f,a:vec3f,b:vec3f,v:vec3f)->vec3f{
    let edge=b-a;
    let side=v-a;
    let normal=cross(edge,side);
    let det=dot(d,normal);
    if abs(det)<1e-8{return vec3f(-1);}
    let q=o-a;
    let hit= -dot(q,normal)/det;
    let s=q+d*hit;
    return vec3f(hit,dot(normal,cross(s,side))/dot(normal,normal),dot(normal,cross(edge,s))/dot(normal,normal));
}
fn flightRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let o=(ro-fxCenter)*1.066;
    let gold=vec3f(1.0,0.627,0.216);
    let sky=vec3f(0.137,0.719,1.0);
    let pearl=vec3f(1.0,0.893,0.698);
    var c=fxFloor(ro,rd,sky*0.146,0.399);
    var depth=4.0;
    for(var i=0;i<7;i++){
        let k=f32(i);
        let a=t*1.44+0.364+k*fxTau/7.0;
        let center=glider(a,k);
        let forward=normalize(glider(a+0.006,k)-glider(a-0.006,k));
        let right=normalize(cross(vec3f(0,1,0),forward));
        let up=cross(forward,right);
        let bank=fxRotate(0.45*sin(2.0*a+k));
        let basis=transpose(mat3x3f(right,up,forward));
        let local=basis*(o-center);
        let ray=basis*rd;
        let p=vec3f(bank*local.xy,local.z);
        let d=vec3f(bank*ray.xy,ray.z);
        let tint=select(gold,sky,(i%2)==0);
        for(var j=0;j<4;j++){
            let signX=select(-1.0,1.0,j>=2);
            let nose=vec3f(0,0,0.116);
            let base=vec3f(signX*0.015,0,-0.078);
            let fin=select(vec3f(0,-0.042,-0.076),vec3f(signX*0.098,0.023,-0.093),(j%2)==0);
            let hit=paperWing(p,d,nose,base,fin);
            if hit.x<0.0||hit.x>depth||min(hit.y,hit.z)<0.0||hit.y+hit.z>1.0{continue;}
            let n=normalize(cross(base-nose,fin-nose));
            let shade=0.36+0.49*abs(dot(n,normalize(vec3f(0.53,1.0,-0.38))));
            let edge=min(min(hit.y,hit.z),1.0-hit.y-hit.z);
            c=mix(pearl,tint,smoothstep(0.312,0.341,hit.z))*shade;
            if (j%2)==0 {c+=tint*fxGlow(edge-0.051,0.016)*0.69;}
            else {c=mix(c,tint,0.64)*0.63;}
            depth=hit.x;
        }
    }
    for(var i=0;i<7;i++){
        let k=f32(i);
        let a=t*1.44+0.364+k*fxTau/7.0;
        let tint=select(gold,sky,(i%2)==0);
        var q=glider(a-0.154,k);
        var trail=0.0;
        for(var j=1;j<=32;j++){
            let f=f32(j)/32.0;
            let v=glider(a-0.154-0.889*f,k);
            let seg=fxTrail(o,rd,q,v);
            if seg.z<depth{
                trail=max(trail,fxGlow(seg.x,0.0038)*(1.0-f));
                if (j%7)==0{c+=tint*fxStar(q-o,rd,0.0036)*(1.0-f);}
            }
            q=v;
        }
        c+=tint*trail*0.87;
    }
    for(var i=0;i<48;i++){
        let k=f32(i);
        let f=fract(0.353*t+k*0.721);
        let q=vec3f(fxPolar(t*0.809+3.17*k)*0.344,0.558*(f-0.5)).xzy-o;
        if dot(q,rd)<depth{c+=mix(gold,sky,hash21(vec2f(37,k)))*fxGlow(fxRay(q,rd),0.00263)*sin(f*3.14159);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(flightRay(ro, normalize(rd+offset), time) + flightRay(ro, normalize(rd-offset), time));
}
