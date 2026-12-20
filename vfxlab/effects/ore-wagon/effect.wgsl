fn track(x:f32,t:f32)->f32{
    return 0.116+0.041*sin(6.3*(x+t*0.49));
}
fn wagonFrame(p:vec3f,t:f32)->vec3f{
    let x=0.061*sin(t*1.56);
    let left=track(x-0.135,t);
    let right=track(x+0.135,t);
    let a=atan((right-left)/0.27);
    let q=p-vec3f(x,0.5*(left+right)+0.076,0);
    return vec3f(fxRotate(-a)*q.xy,q.z);
}
fn oreCart(p:vec3f,t:f32)->vec2f{
    let path=track(p.x,t);
    let rail=max(length(vec2f(p.y-path,abs(p.z)-0.119))-0.013,abs(p.x)-0.43);
    let step=round((p.x+t*0.49)/0.131);
    let x=0.131*step-0.49*t;
    let ties=fxBox(p-vec3f(x,track(x,t)-0.024,0),vec3f(0.023,0.011,0.173))-0.005;
    let frame=wagonFrame(p,t);
    let q=abs(frame);
    let r=length(vec2f(q.x-0.135,q.y));
    let tyre=max(r-0.061,abs(q.z-0.121)-0.022)-0.004;
    let axle=max(r-0.022,q.z-0.164);
    let rim=length(vec2f(r-0.042,q.z-0.144))-0.006;
    let lower=fxBox(frame-vec3f(0,0.057,0),vec3f(0.149,0.024,0.079))-0.009;
    let height=frame.y-0.141;
    let side=max(q.x-0.174-0.29*height,q.z-0.132-0.14*height);
    let bin=max(max(side,abs(height)-0.091),min(-side-0.017,height+0.068))-0.004;
    let strap=max(abs(height)-0.091,abs(q.x-0.099)-0.012);
    let edge=max(max(side-0.011,-side-0.016),min(abs(abs(height)-0.078)-0.009,strap));
    var hit=vec2f(rail,0);
    let timber=min(bin,max(ties,abs(p.x)-0.429));
    if timber<hit.x {hit=vec2f(timber,1);}
    let steel=min(min(tyre,lower),edge);
    if steel<hit.x {hit=vec2f(steel,2);}
    if min(axle,rim)<hit.x {hit=vec2f(min(axle,rim),3);}
    return hit;
}

fn finish(p:vec3f,n:vec3f,d:vec3f,id:f32,t:f32)->vec3f{
    let sun=normalize(vec3f(-0.51,0.76,0.44));
    let brass=vec3f(0.96,0.61,0.21);
    let steel=vec3f(0.26,0.31,0.42);
    let q=wagonFrame(p,t);
    var col=fxBrass(n,d,steel);
    if id==1.0 {
        let grain=fbm3((q+vec3f(0,0.009*sin(31.0*q.x),0))*vec3f(17,146,16));
        let plank=abs(fract((q.y-0.05)*22.0)-0.5);
        let gap=1.0-0.58*smoothstep(0.43,0.5,plank);
        let wood=mix(vec3f(0.24,0.067,0.027),vec3f(0.69,0.36,0.12),grain);
        col=wood*gap*(0.42+0.78*max(0.0,dot(n,sun)));
    }
    if id==2.0 {
        let rotor=fxFold(fxRotate(7.63*t)*(q.xy-vec2f(0.135*sign(q.x),0)),7.0);
        if q.y<0.067 && abs(q.z)>0.131 {
            col+=brass*fxGlow(rotor.y,0.0026);
        }
    }
    if id==3.0 {col=fxBrass(n,d,brass);}
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let turn=fxRotate(-0.31);
    let o=vec3f(turn*ro.xz,ro.y).xzy;
    let d=vec3f(turn*rd.xz,rd.y).xzy;
    let bounds=boxRange(o,d,vec3f(-0.44,0,-0.23),vec3f(0.44,0.612,0.23));
    let gold=vec3f(1.0,0.61,0.16);
    let aqua=vec3f(0.06,0.93,0.91);
    var col=fxFloor(ro,rd,gold*0.13,0.39);
    var depth=6.0;
    var z=bounds.x;
    for(var i=0;i<118 && z<bounds.y;i++){
        let p=o+z*d;
        let hit=oreCart(p,time);
        if hit.x<0.00031 {
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*oreCart(p+e.xyy,time).x+e.yyx*oreCart(p+e.yyx,time).x
                +e.yxy*oreCart(p+e.yxy,time).x+e.xxx*oreCart(p+e.xxx,time).x);
            col=finish(p,n,d,hit.y,time);
            depth=z;
            break;
        }
        z+=0.69*hit.x;
    }
    let local=wagonFrame(o,time);
    let ray=wagonFrame(o+d,time)-local;
    for(var i=0;i<51;i++){
        let k=f32(i);
        let seed=hash21(vec2f(17,k));
        let dir=fxPolar(2.41*k);
        let radius=0.159*sqrt(seed);
        let hop=max(0.0,cos(9.2*time+1.37*k));
        var pos=vec3f(dir.x*radius,0.308-0.092*seed+0.023*hop,0.63*dir.y*radius);
        var size=0.029+0.019*hash21(vec2f(k,32));
        if i>43 {
            let f=fract(0.82*time+seed);
            pos=vec3f(-0.045-f*0.39,0.287+f*(1.0-f)*0.76-0.22*f*f,(seed-0.5)*0.221);
            size*=sin(3.14159*f)*0.69;
        }
        let spin=fxRotate(k*12.77+hop*0.12);
        let u=local-pos;
        let a=vec3f(spin*u.xy,u.z);
        let b=vec3f(spin*ray.xy,ray.z);
        let shape=vec3f(0.83,1.0,0.76)*size;
        let hit=boxRange(a,b,-shape,shape);
        if hit.x<hit.y && hit.x<depth {
            depth=hit.x;
            let v=(a+depth*b)/shape;
            let glint=abs(v.x)*0.37+abs(v.z)*0.36+0.23*noise3(v*3.8);
            let seam=abs(v.y+v.x*0.39);
            let ore=select(gold,aqua,i%3!=0);
            col=ore*(0.31+glint*0.61+0.24*v.y)+ore*fxGlow(seam,0.097);
        }
    }
    for(var i=0;i<90;i++){
        let k=f32(i);
        let f=fract(1.41*time+hash21(vec2f(17,k)));
        let seed=hash21(vec2f(k,38));
        let x=0.061*sin(time*1.56)-0.087-f*0.32;
        let at=vec3f(x,track(x,time)+0.62*f*(1.0-f)*seed,sign(seed-0.5)*(0.136+0.07*f));
        let hit=fxTrail(o,d,at+vec3f(0.043,0.02*(f-0.5),0),at);
        if hit.z<depth {col+=gold*fxGlow(hit.x,0.0021)*(1.0-f)*hit.y;}
    }
    return col;
}
