const gold=vec3f(1,0.62,0.16);
const jade=vec3f(0.059,0.73,0.71);
const red=vec3f(0.863,0.099,0.153);
const ink=vec3f(0.061,0.044,0.114);

fn bend(h:f32,t:f32)->vec2f {
    return vec2f(0.371,0)+h*vec2f(0.087*sin(h*8.31-t*5.43)+0.084,0.113*sin(h*6.21-t*4.13));
}

fn streamer(p:vec3f,t:f32)->vec2f {
    let h=clamp((0.207-p.x)/0.525,0.0,1.0);
    let q=p.yz-bend(h,t);
    let r=0.084+0.032*sin(h*4.13)-0.035*h+0.038*smoothstep(0.77,1.0,h);
    let opening=length(vec2f(p.x-0.207,length(q)-0.084))-0.0062;
    let end=-0.311+0.063*(1.0-smoothstep(0.012,0.058,abs(q.x)));
    let body=max(abs(length(q)-r)-0.0019,max(p.x-0.208,end-p.x));
    let fin=max(abs(q.y)-0.003,abs(q.x-r*0.84)+0.32*abs(p.x+0.076)-0.061);
    let shaft=max(length(p.xz-vec2f(0.31,0))-0.007,abs(p.y-0.245)-0.186);
    let base=max(length(p.xz-vec2f(0.31,0))-0.068+p.y*0.46,abs(p.y-0.069)-0.024);
    let knob=length(p-vec3f(0.31,0.431,0))-0.019;
    let cord=fxRod(vec3f(p.x,p.y,abs(p.z)),vec3f(0.21,0.373,0.083),vec3f(0.31,0.396,0))-0.0027;
    var hit=vec2f(min(min(shaft,base),min(knob,min(cord,opening))),1);
    if body<hit.x {hit=vec2f(body,2);}
    if fin<hit.x {hit=vec2f(fin,3);}
    return hit;
}

fn dye(p:vec3f,t:f32)->vec3f {
    let h=clamp((0.207-p.x)/0.525,0.0,1.0);
    let q=p.yz-bend(h,t);
    let angle=atan2(abs(q.y),q.x);
    let eye=length(vec2f(h-0.136,(angle-1.42)*0.193));
    if h<0.259 {
        let crease=abs(0.225-h-0.043*cos(angle*2.0));
        var tone=mix(red,gold,1.0-smoothstep(0.005,0.014,crease));
        if eye<0.086 {tone=gold;}
        if eye<0.071 {tone=vec3f(1,0.92,0.74);}
        if eye<0.049 {tone=ink;}
        let gleam=length(vec2f(h-0.114,(angle-1.294)*0.193));
        if gleam<0.016 {tone=vec3f(1.0);}
        return tone;
    }
    let scale=angle*3.3;
    let k=round(scale);
    let width=abs(scale-k);
    let arch=sqrt(max(0.0,0.431-width*width));
    let row=fract(9.81*h+arch*0.63+k*0.5);
    let edge=1.0-smoothstep(0.017,0.081,min(row,1.0-row));
    let pattern=mix(ink,jade,0.36+0.48*row);
    if h>0.832 {
        let seam=0.5+0.5*cos(angle*15.0);
        return mix(red,gold,smoothstep(0.73,0.92,seam));
    }
    return mix(pattern,gold,edge);
}

fn festival(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(0.55*sin(t*1.51)+0.37);
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.324,-0.007,-0.223),vec3f(0.372,0.671,0.223));
    var col=fxFloor(ro,rd,vec3f(0.067,0.134,0.114),0.37);
    var z=span.x;
    var depth=9.0;
    for(var i=0;i<119 && z<span.y;i++){
        let p=o+d*z;
        let hit=streamer(p,t);
        if hit.x<0.00041 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*streamer(p+e.xyy,t).x+e.yyx*streamer(p+e.yyx,t).x
                           +e.yxy*streamer(p+e.yxy,t).x+e.xxx*streamer(p+e.xxx,t).x);
            col=fxBrass(n,d,gold)+gold*0.15;
            if hit.y>1.0 {
                let color=select(dye(p,t),red,hit.y==3.0);
                let sheen=0.76+0.31*n.y+0.13*n.z;
                col=color*sheen*(0.88+0.21*noise3(p*159.0))+fxBrass(n,d,color)*0.26;
            }
            depth=z;
            break;
        }
        z+=hit.x*0.527;
    }
    for(var j=0;j<63;j++) {
        let k=f32(j);
        let h=fract(t*0.87+hash21(vec2f(0.18,k)));
        let r=0.127+0.083*hash21(vec2f(k,0.63));
        let p=vec3f(0.301-0.65*h,bend(h,t)+r*fxPolar(k*2.41));
        let wire=fxTrail(o,d,p,p+vec3f(0.092,0.007*cos(k),0.008*sin(k)));
        if depth>8.0 {
            let hue=mix(jade,gold,hash21(vec2f(0.781,k)));
            col+=hue*(1.0-wire.y)*fxGlow(wire.x,0.00186)*sin(h*3.14159);
        }
    }
    for(var j=0;j<3;j++){
        let k=f32(j);
        var prior=vec3f(0.31,0.276,0);
        var line=0.0;
        for(var m=1;m<=33;m++){
            let h=f32(m)/33.0;
            let q=vec3f(0.31-0.629*h,0.276+h*(0.046*sin(h*9.6-5.19*t+k*0.91)-0.073-0.053*k),0.054*sin(h*6.1-t)*h);
            let wire=fxTrail(o,d,prior,q);
            if wire.z<depth {line=max(line,fxGlow(wire.x,0.0028)*(1.0-h*h));}
            prior=q;
        }
        col+=mix(jade,gold,k*0.5)*line;
    }
    let tip=vec3f(0.31,0.431,0);
    if dot(tip-o,d)<depth+0.022 {col+=gold*fxStar(tip-o,d,0.0082);}
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(festival(ro,normalize(rd+r),time)+festival(ro,normalize(rd-r),time));
}
