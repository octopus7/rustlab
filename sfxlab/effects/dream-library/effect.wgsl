fn leafRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let o=(ro-fxCenter-vec3f(0,0.012,0))*1.072;
    let gold=vec3f(1.0,0.616,0.214);
    let ivory=vec3f(0.947,0.713,0.439);
    let plum=vec3f(0.412,0.064,0.182);
    let aqua=vec3f(0.052,0.382,0.391);
    var c=fxFloor(ro,rd,vec3f(0.194,0.064,0.209),0.339);
    var depth=4.0;
    for(var i=0;i<7;i++){
        let k=f32(i);
        let f=sin(0.607*k+1.89*t);
        let a=t*0.74+0.79*k+0.48*f;
        let rot=fxRotate(a);
        let center=vec3f(0.064*cos(1.19*k+t),0.103*(k-3.0)+0.027*f,0.05*sin(1.19*k+t));
        let p=vec3f(rot*(o-center).xz,o.y-center.y).xzy;
        let d=vec3f(rot*rd.xz,rd.y).xzy;
        let size=vec3f(0.158+0.021*sin(k*4.11),0.036,0.113);
        let cover=mix(plum,aqua,f32(i%2));
        let bounds=boxRange(p,d,-size,size);
        if bounds.x>=min(bounds.y,depth){continue;}
        var s=bounds.x;
        for(var j=0;j<25;j++){
            if s>min(bounds.y,depth){break;}
            let q=p+d*s;
            let jacket=fxBox(vec3f(q.x,abs(q.y)-0.031,q.z),size-vec3f(0.001,0.032,0.001))-0.001;
            let pages=fxBox(q-vec3f(-0.006,0,0),size-vec3f(0.011,0.008,0.008));
            let spine=max(abs(q.z)-0.112,length(vec2f(q.x+size.x-0.019,q.y))-0.029);
            let hit=min(min(pages,jacket),spine);
            if hit<0.00033{
                depth=s;
                let cut=min(size.x-abs(q.x),size.z-abs(q.z));
                let border=min(abs(cut-0.009),abs(cut-0.016));
                let seal=abs(length(q.xz*vec2f(0.71,1))-0.064);
                let corner=abs(abs(q.z)-0.077);
                let diamond=abs(abs(q.x)*0.77+abs(q.z)-0.043);
                c=cover*(0.63+0.176*noise3(227.0*q));
                if pages<=min(jacket,spine){
                    c=ivory*(0.86+0.131*sin(q.y*1031.0));
                    c*=0.81+0.16*smoothstep(-0.031,0.031,q.y);
                }else if spine<jacket{
                    c+=gold*fxGlow(min(corner,abs(abs(q.z)-0.041)),0.0033);
                    c*=0.61+0.51*smoothstep(-0.028,0.027,q.y);
                }else{
                    c+=gold*fxGlow(min(border,min(seal,diamond)),0.00137);
                    c+=gold*fxGlow(cut-0.001,0.0013)*0.39;
                }
                break;
            }
            s+=hit*0.96;
        }
    }
    for(var i=0;i<23;i++){
        let k=f32(i);
        let f=fract(0.62*k+t*0.193);
        let a=t*1.56+k*1.871;
        let tilt=fxRotate(1.31*sin(k+1.87*t));
        let center=vec3f(fxPolar(a)*(0.322+0.029*sin(a*3.0)),0.76*(f-0.5)).xzy;
        let p=vec3f(fxRotate(-a)*(o-center).xz,o.y-center.y).xzy;
        let w=vec3f(fxRotate(-a)*rd.xz,rd.y).xzy;
        let q=vec3f(tilt*p.xy,p.z);
        let d=vec3f(tilt*w.xy,w.z);
        let s=fxPlane(q,d,vec3f(1,0,0),0.0);
        if s<0.0||s>=depth{continue;}
        let uv=(q+d*s).zy;
        let scale=smoothstep(0.0,0.12,f)*(1.0-smoothstep(0.87,1.0,f));
        if abs(uv.x)>0.029*scale||abs(uv.y)>0.041*scale{continue;}
        depth=s;
        let line=hash21(vec2f(floor(uv.y*108.7),k));
        let ink=smoothstep(0.59,0.78,sin(uv.y*683.0))*smoothstep(0.0,0.005,0.021-line*0.012-uv.x)*(1.0-smoothstep(0.016,0.02,abs(uv.x)));
        c=mix(ivory,plum,ink*0.74)*(0.64+0.28*abs(d.x));
    }
    for(var i=0;i<49;i++){
        let k=f32(i);
        let f=fract(k*0.713+t*0.229);
        let q=vec3f(fxPolar(k*1.271+t)*0.273,f*0.778-0.39).xzy-o;
        if dot(q,rd)<depth{c+=gold*fxStar(q,rd,0.0044)*sin(f*3.14159);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(leafRay(ro, normalize(rd+offset), time) + leafRay(ro, normalize(rd-offset), time));
}
