// Cap, lobes and sprout share one reveal curve. Rigid cap displacement
// leaves a soft trail of pollen between the cotyledons.
fn period(t:f32) -> f32 {
    let s=0.5-0.5*cos(t*1.54);
    return smoothstep(0.015,0.975,s);
}

fn acorn(p: vec3f, t:f32, growth:f32) -> vec2f {
    let h=clamp((p.y-0.076)/0.267,0.0,1.0);
    let shift=0.034*growth*h;
    let shell=vec3f(abs(p.x)-shift,p.y,p.z);
    let r=length(shell.xz);
    let u=vec2f(r,(shell.y-0.238)*0.91);
    let body=max(max(length(u)-0.146-0.03*(h-0.57),p.y-0.303),-shell.x);
    let stem=length(vec2f(r,(p.y-0.097)*0.83))-0.020;
    var hit=vec2f(min(body,stem),1);
    let capP=fxRotate(0.42*growth)*vec2f(p.x-0.059*growth,p.y-0.300-0.285*growth);
    let cap=vec3f(capP,p.z);
    let capR=length(cap.xz);
    let bowl=length(vec2f(capR,cap.y*1.63))-0.176;
    let rim=length(vec2f(capR-0.165,cap.y+0.002))-0.014;
    let cage=min(max(max(0.52*bowl, -cap.y),-bowl*0.42-0.012),rim);
    let handle=fxRod(cap,vec3f(0,0.083,0),vec3f(-0.024,0.163,0.029))-0.016;
    if min(cage,handle)<hit.x {hit=vec2f(min(cage,handle),2);}
    let xz=fxFold(fxRotate(t*0.47)*p.xz,3.0);
    let leaf=fxRotate(-0.42)*vec2f(xz.x,p.y-0.271-0.091*growth);
    let l=leaf.x/max(0.002,0.177*growth);
    let width=0.058*growth*sin(3.14*clamp(l,0.0,1.0));
    let leafZ=0.031*sin(3.0*l)*growth+0.36*abs(xz.y)+leaf.x*0.09*sin(4.1*t+xz.z*4.4);
    let edge=max(abs(xz.y)-width,abs(leaf.y-leafZ)-0.0045*growth);
    let cut=max(edge,max(-leaf.x,leaf.x-0.177*growth));
    let shoot=fxRod(p,vec3f(0,0.088,0),vec3f(0,0.265+0.102*growth,0))-0.012;
    if min(cut,shoot)<hit.x && growth>0.05 {hit=vec2f(min(cut,shoot),3);}
    let orb=length(p-vec3f(0,0.302+0.146*growth,0))-0.042*growth;
    if orb<hit.x && growth>0.08 {hit=vec2f(orb,4);}
    return hit;
}

fn seedRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let g=period(t);
    let spin=fxRotate(sin(0.8*t)*0.17);
    let q=spin*ro.xz;
    let v=spin*rd.xz;
    let o=vec3f(q.x,ro.y-0.016*sin(2.3*t),q.y);
    let d=vec3f(v.x,rd.y,v.y);
    let shell=boxRange(o,d,vec3f(-0.25,0,-0.27),vec3f(0.34,0.81,0.27));
    var z=shell.x;
    var stop=6.0;
    let gold=vec3f(1.0,0.61,0.16);
    let magic=vec3f(0.54,1.0,0.15);
    var color=fxFloor(ro,rd,magic*0.126,0.31);
    for(var i=0;i<124 && z<shell.y;i++) {
        let p=o+d*z;
        let m=acorn(p,t,g);
        if m.x<0.00041 {
            stop=z;
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*acorn(p+e.xyy,t,g).x+e.yyx*acorn(p+e.yyx,t,g).x
                  +e.yxy*acorn(p+e.yxy,t,g).x+e.xxx*acorn(p+e.xxx,t,g).x);
            let key=normalize(vec3f(-0.65,0.74,0.51));
            let light=0.3+0.72*max(0.0,dot(n,key));
            let sheen=pow(max(0.0,dot(reflect(d,n),key)),25.0);
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.2);
            let grain=noise3(p*vec3f(136,19,136));
            color=mix(vec3f(0.36,0.082,0.022),vec3f(0.79,0.33,0.086),grain)*light+gold*(sheen*0.33+rim*0.44);
            if m.y==1.0 && (p.y>0.302 || abs(p.x)<0.036*g) {
                color=mix(vec3f(0.94,0.73,0.39),magic*0.86,grain)*light;
            }
            if m.y==1.0 && p.y>0.282 && p.y<0.296 {
                color=fxBrass(n,d,gold);
            }
            if m.y==2.0 {
                let cap=fxRotate(0.42*g)*vec2f(p.x-0.059*g,p.y-0.30-0.285*g);
                let pattern=fxFold(vec2f(cap.x,p.z),23.0);
                let weave=abs(fract(cap.y*36.0+0.5)-0.5)+abs(pattern.y)*22.0;
                let mail=0.52+0.33*cos(weave*fxTau);
                color=fxBrass(n,d,gold)*(0.54+0.45*mail);
                if cap.y<0.009 {color=fxBrass(n,d,gold);}
            }
            if m.y==3.0 {
                let leaf=fxFold(fxRotate(t*0.47)*p.xz,3.0);
                color=magic*(0.23+0.41*light+0.27*rim)+gold*fxGlow(leaf.y,0.001)*0.55;
            }
            if m.y==4.0 {color=magic*1.43+vec3f(0.88)*rim;}
            color+=magic*g*exp(-abs(p.x)*47.0)*smoothstep(0.082,0.23,p.y)*0.43;
            break;
        }
        z+=0.65*m.x;
    }
    let core=vec3f(0,0.302+0.146*g,0)-o;
    color+=magic*g*fxGlow(fxRay(core,d),0.056)*smoothstep(-0.11,0.07,stop-dot(core,d));
    for(var j=0;j<9;j++){
        let f=f32(j);
        let a=f*2.40;
        var prev=vec3f(0,0.089,0);
        for(var k=1;k<=14;k++) {
            let u=f32(k)/14.0;
            let dir=fxPolar(a+0.12*sin(u*9.0+a));
            let r=(0.165+0.11*hash21(vec2f(f,7.92)))*u;
            let point=vec3f(dir.x*r,0.007+0.078*exp(-u*8.0),dir.y*r);
            let mark=fxTrail(o,d,prev,point);
            prev=point;
            if mark.z<stop {
                let age=fract(t*0.71+0.6*f);
                color+=magic*fxGlow(mark.x,0.0029)*(1.0-u)*(0.18+0.6*g+exp(-pow(abs(age-u)*13.0,2.0)));
            }
        }
    }
    for(var j=0;j<59;j++){
        let f=f32(j);
        let h=fract(f*0.61+0.59*t);
        let xz=fxPolar(f*2.4+5.64*h)*(0.10+0.19*hash21(vec2f(f,4.1)));
        let delta=vec3f(xz.x,0.04+0.61*h,xz.y)-o;
        if dot(delta,d)<stop {
            color+=gold*fxStar(delta,d,0.0024)*sin(3.14159*h)*(0.24+0.62*g);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let j=(dpdx(rd)-dpdy(rd))*0.23;
    return 0.5*(seedRay(ro,normalize(rd+j),t)+seedRay(ro,normalize(rd-j),t));
}
