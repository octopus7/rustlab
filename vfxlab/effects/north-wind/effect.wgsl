const mist=vec3f(0.65,0.827,0.93);
const sky=vec3f(0.071,0.48,0.81);
const gold=vec3f(1.0,0.64,0.18);

fn merge(a:f32,b:f32,k:f32)->f32 {
    let h=max(0.0,k-abs(a-b))/k;
    return min(a,b)-h*h*k*0.25;
}

fn spirit(p:vec3f,t:f32)->vec2f {
    let puff=0.5+0.5*cos(t*4.31);
    let q=vec3f(abs(p.x),p.y,p.z);
    let f=fxFold(fxRotate(0.14*sin(2.81*t))*p.xy,11.0);
    let billow=length(vec3f(f.x-0.149,f.y,p.z+0.026))-0.075-0.014*sin(3.0*atan2(p.y,p.x)+t*2.74);
    let center=length(vec3f(p.x,p.y,p.z*1.14))-0.168;
    let cheek=length(q-vec3f(0.097,-0.047,0.103))-0.062-0.014*puff;
    let chin=length(p-vec3f(0,-0.111,0.062))-0.081;
    let nose=length(p-vec3f(0,0.007,0.163))-0.037;
    let lobes=merge(merge(center,billow,0.033),merge(cheek,chin,0.031),0.022);
    let noise=0.017*(noise3(p*31.0+vec3f(0,0,0.84*t))-0.5);
    var hit=vec2f(merge(lobes,nose,0.017)+noise,1);
    let eye=length((q-vec3f(0.064,0.039,0.135))*vec3f(1,0.69,1))-0.016;
    let brow=fxRod(q,vec3f(0.033,0.076,0.126),vec3f(0.104,0.102,0.078))-0.017;
    let lip=length(vec2f(length(vec2f(q.x,q.y+0.069))-0.027-0.009*puff,q.z-0.163))-0.013;
    let mouth=length(vec3f(q.x,q.y+0.069,q.z-0.147))-0.029;
    let pupil=length(q-vec3f(0.059,0.043,0.149))-0.007;
    if min(eye,mouth)<hit.x {hit=vec2f(min(eye,mouth),2);}
    if min(brow,lip)<hit.x {hit=vec2f(min(brow,lip),3);}
    if pupil<hit.x {hit=vec2f(pupil,4);}
    return hit;
}

fn breath(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(0.81+0.37*sin(1.73*t));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.347-0.029*sin(t*2.86),a.y+0.142);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.071,0.138,0.199),0.31);
    let span=boxRange(o,d,vec3f(-0.256,-0.257,-0.193),vec3f(0.256,0.256,0.224));
    var z=span.x;
    var depth=9.0;
    for(var i=0;i<92 && z<span.y;i++){
        let p=o+d*z;
        let hit=spirit(p,t);
        if hit.x<0.0004 {
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*spirit(p+e.xyy,t).x+e.yyx*spirit(p+e.yyx,t).x
                           +e.yxy*spirit(p+e.yxy,t).x+e.xxx*spirit(p+e.xxx,t).x);
            let shadow=0.36+0.41*n.y+0.25*n.z;
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.1);
            let cloud=fbm3(p*47.0+vec3f(0,0,1.56*t));
            col=mix(sky*0.62,mist,clamp(shadow+0.37*cloud,0.0,1.0))+sky*rim*0.51;
            if hit.y==2.0 {col=vec3f(0.034,0.041,0.112);}
            if hit.y==3.0 {col=fxBrass(n,d,gold)+gold*0.19;}
            if hit.y==4.0 {col=vec3f(1.0);}
            depth=z;
            break;
        }
        z+=hit.x*0.65;
    }
    let mouth=vec3f(0,-0.069,0.171);
    for(var j=0;j<3;j++) {
        let k=f32(j)-1.0;
        var prior=mouth;
        var strength=0.0;
        for(var m=1;m<=57;m++){
            let h=f32(m)/57.0;
            let angle=8.41*max(h-0.47,0.0)*1.53;
            let curl=(1.06-h)*0.171;
            let q=mouth+vec3f(h*k*0.146,(0.077*k+0.054*sin(7.41*h-t*3.63))*h,0.259*min(h/0.47,1.0))
                        +curl*vec3f(0,1.0-cos(angle),sin(angle));
            let s=fxTrail(o,d,prior,q);
            if s.z<depth {
                let power=0.68+0.31*cos(h*18.1-t*9.12+k);
                strength=max(strength,power*fxGlow(s.x,0.0057-0.003*h));
            }
            prior=q;
        }
        col+=mix(sky,mist,0.71)*strength;
    }
    for(var j=0;j<57;j++){
        let k=f32(j);
        let h=fract(t*1.37+hash21(vec2f(k,0.33)));
        let q=mouth+vec3f(fxPolar(k*2.4+0.47*t)*h*0.187,0.358*h);
        let s=fxTrail(o,d,q,mix(q,mouth,0.19));
        if s.z<depth {col+=mix(sky,gold,0.5+0.5*sin(k))*fxGlow(s.x,0.0021)*sin(h*3.14159)*(1.0-s.y);}
    }
    for(var i=0;i<19;i++) {
        let k=f32(i);
        let h=fract(t*0.63+hash21(vec2f(k,0.61)));
        let p=vec3f((0.22+0.067*h)*fxPolar(k*2.4+t*0.54),0.053*sin(k));
        if dot(p-o,d)<depth {col+=mist*fxStar(p-o,d,0.00212)*sin(h*3.14159);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(breath(ro,normalize(rd+r),time)+breath(ro,normalize(rd-r),time));
}
