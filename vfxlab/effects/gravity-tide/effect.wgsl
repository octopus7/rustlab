fn sheetHeight(p:vec2f,a:vec2f,b:vec2f,time:f32)->f32 {
    let x=length(a-p);
    let z=length(b-p);
    let tide=sin(length(p)*34-time*3.12)*0.012;
    return 0.351+tide-0.254*exp(-x*x*75)-0.148*exp(-z*z*128);
}
fn fabric(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let turn=fxRotate(0.29+0.31*sin(0.76*time));
    let o2=turn*ro.xz;
    let d2=turn*rd.xz;
    let o=vec3f(o2.x,ro.y,o2.y);
    let d=vec3f(d2.x,rd.y,d2.y);
    let u=fxPolar(time*1.07+0.6);
    let v=fxPolar(time*1.07+3.74+0.48*sin(time));
    let a=u*vec2f(0.164,0.178);
    let b=v*vec2f(0.199,0.191);
    let blue=vec3f(0.044,0.56,1.0);
    let mint=vec3f(0.14,0.91,0.86);
    let gold=vec3f(1.0,0.57,0.153);
    var c=fxFloor(ro,rd,vec3f(0.042,0.095,0.206),0.34);
    var depth=8.0;
    for(var i=0;i<2;i++){
        let p=select(a,b,i==1);
        let radius=select(0.066,0.045,i==1);
        let center=vec3f(p.x,sheetHeight(p,a,b,time)+1.24*radius,p.y);
        let span=fxBall(o-center,d,radius);
        let tint=select(gold,mint,i==1);
        if span.x<span.y && span.x<depth {
            depth=span.x;
            let n=normalize(o+d*depth-center);
            let cut=fxRotate(2.52*time)*n.xy;
            let band=smoothstep(0.86,0.95,abs(cos(cut.x*11.0)));
            c=fxBrass(n,d,tint)+tint*(0.05+band*0.38);
        }
        let r=fxRay(o-center,d);
        c+=tint*fxGlow(r-radius,0.0027)*0.66;
    }
    let bounds=boxRange(o,d,vec3f(-0.304,0.021,-0.304),vec3f(0.304,0.39,0.304));
    let finish=min(depth,bounds.y);
    if bounds.x>finish {return c;}
    let step=(finish-bounds.x)/96.0;
    var prev=1.0;
    for(var i=0;i<=96;i++){
        let t=bounds.x+f32(i)*step;
        let p=o+t*d;
        let h=p.y-sheetHeight(p.xz,a,b,time);
        if i>0 && h*prev<=0.0 {
            let factor=abs(h)/(abs(h)+abs(prev)+0.000001);
            let point=o+(t-step*factor)*d;
            let q=point.xz;
            let cell=abs((fract(q/0.030+0.5)-0.5)*0.030);
            let edge=0.301-max(abs(q.x),abs(q.y));
            let grid=fxGlow(min(cell.x,cell.y),0.0012)+0.63*fxGlow(length(cell),0.0021);
            let hue=mix(blue,mint,smoothstep(0.15,0.38,point.y));
            let wave=sin(time*3.6-length(q-a)*31.0);
            c+=hue*(0.061+grid*(0.31+0.09*wave))+gold*fxGlow(edge,0.0023)*0.69;
            c+=gold*exp(-65.0*dot(q-a,q-a))*(0.17+0.3*grid);
        }
        prev=h;
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let du=0.226*(dpdx(rd)-dpdy(rd));
    return 0.5*(fabric(ro,normalize(rd+du),time)+fabric(ro,normalize(rd-du),time));
}
