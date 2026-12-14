// Every triangular piece keeps its own rigid transform throughout the note.
// At zero displacement the two triangles of a panel share exact vertices.
fn crystal(i: f32, j: f32) -> vec3f {
    let radius=array<f32,5>(0.021,0.113,0.163,0.167,0.141);
    let height=array<f32,5>(0.211,0.240,0.315,0.424,0.501);
    let a=fxTau*i/13.0+0.11*j;
    let q=fxPolar(a)*radius[i32(j)];
    return vec3f(q.x,height[i32(j)],q.y);
}

fn turnGlass(p: vec3f, seed: f32, h: f32) -> vec3f {
    let u=fxRotate((9.0*seed-4.5)*h)*p.xy;
    let v=fxRotate((5.4*seed-3.2)*h)*vec2f(u.x,p.z);
    return vec3f(v.x,u.y,v.y);
}

fn stem(p: vec3f) -> f32 {
    let r=length(p.xz);
    let foot=max(0.64*(abs(p.y-0.031)+0.19*r-0.024),r-0.122);
    let rod=max(r-0.013-0.014*exp(-abs(p.y-0.069)*86.0),abs(p.y-0.12)-0.091);
    let join=length(vec2f(r,p.y-0.181))-0.032;
    let lip=length(vec2f(r-0.115,p.y-0.031))-0.009;
    let cup=length(vec2f(r-0.023,p.y-0.206))-0.009;
    return min(min(foot,rod),min(join,min(lip,cup)));
}

fn tone(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let phase=fract(time*0.25);
    let release=smoothstep(0.36,0.64,phase)*(1.0-smoothstep(0.69,0.97,phase));
    let gold=vec3f(1.0,0.64,0.22);
    let frost=vec3f(0.32,0.74,1.0);
    var accumulated=fxFloor(ro,rd,vec3f(0.051,0.11,0.21),0.33);
    var opaque=12.0;
    let range=boxRange(ro,rd,vec3f(-0.14,0,-0.14),vec3f(0.14,0.222,0.14));
    var t=range.x;
    for(var j=0;j<57 && t<range.y;j++){
        let p=ro+t*rd;
        let dist=stem(p);
        if dist<0.00037 {
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*stem(p+e.xyy)+e.yyx*stem(p+e.yyx)+e.yxy*stem(p+e.yxy)+e.xxx*stem(p+e.xxx));
            accumulated=fxBrass(n,rd,gold)*0.91;
            if abs(p.y-0.181)<0.021 {accumulated=fxBrass(n,rd,frost)+0.21*frost;}
            opaque=t;
            break;
        }
        t+=dist;
    }
    var nearest=opaque;
    var reflection=vec3f(0);
    var transmission=vec3f(0);
    for(var i=0;i<104;i++){
        let j=f32(i/26);
        let k=f32(i%26/2);
        let halfB=i%2==1;
        let v0=crystal(k,j);
        let v1=crystal(k+1.0,j+1.0);
        let v2=select(crystal(k+1.0,j),crystal(k,j+1.0),halfB);
        let mid=(v0+v1+v2)/3.0;
        let seed=hash21(vec2f(f32(i),19.8));
        let s=hash21(vec2f(k,j+select(0.0,0.73,halfB)));
        let delay=(3.0-j)*0.046+0.026*seed;
        let onset=smoothstep(0.294+delay,0.578+delay,phase)*(1.0-smoothstep(0.714-delay,0.98-delay,phase));
        let outward=normalize(vec3f(mid.x,0.035+s*0.13,mid.z));
        let disp=outward*onset*(0.104+0.116*seed);
        let trans=fxRotate(time*0.27)*vec2f(mid.x+disp.x,mid.z+disp.z);
        let c=vec3f(trans.x,mid.y+disp.y,trans.y);
        if fxRay(c-ro,rd)>0.129 {continue;}
        if seed>0.78 {
            let flake=c+onset*vec3f(0.023*sin(s*47.0),0.041*s,0.027*cos(s*41.0));
            let twinkle=0.54+0.46*sin(time*14.0+7.0*s);
            accumulated+=mix(gold,frost,seed)*fxStar(flake-ro,rd,0.004)*onset*twinkle;
        }
        let a0=turnGlass(v0-mid,seed,onset);
        let e0=turnGlass(v1-v0,seed,onset);
        let f0=turnGlass(v2-v0,seed,onset);
        let spin=fxRotate(time*0.27);
        let a1=spin*a0.xz;
        let e1=spin*e0.xz;
        let f1=spin*f0.xz;
        let a=c+vec3f(a1.x,a0.y,a1.y);
        let e=vec3f(e1.x,e0.y,e1.y);
        let f=vec3f(f1.x,f0.y,f1.y);
        let normal=cross(e,f);
        let vol=dot(rd,normal);
        if abs(vol)<0.0000001 {continue;}
        let h=dot(a-ro,normal)/vol;
        if h>opaque || h<0.0 {continue;}
        let q=cross(rd,ro-a);
        let u=dot(q,f)/vol;
        let v=-dot(q,e)/vol;
        if min(min(u,v),1.0-u-v)<0.0 {continue;}
        let n=normalize(normal);
        let fresnel=pow(1.0-abs(dot(n,rd)),2.2);
        let facet=mix(vec3f(0.07,0.35,0.73),frost,seed);
        let rim=min(min(u,v),1.0-u-v);
        let glint=0.61*exp(-abs(reflect(rd,n).x-0.57)*6.7);
        let line=(1.0-smoothstep(0.0,0.041,rim))*(0.16+0.49*release);
        var color=facet*(0.13+0.54*fresnel+glint)+frost*line;
        if j>=3.0 && halfB && u+v>0.87 {color=gold*(0.57+0.42*fresnel+glint);}
        if h<nearest {nearest=h; reflection=color;}
        transmission+=0.31*color;
    }
    let origin=vec3f(0,0.322+0.051*release,0);
    let flash=0.43+0.57*release;
    accumulated+=frost*flash*(fxGlow(fxRay(origin-ro,rd),0.037)+fxStar(origin-ro,rd,0.012));
    for(var j=0;j<3;j++){
        let z=fract((time*1.64+f32(j))/3.0);
        let y=0.236+0.176*z;
        let d=fxPlane(ro,rd,vec3f(0,1,0),y);
        if d>0.0 && d<opaque {
            let q=(ro+d*rd).xz;
            let r=0.053+0.346*z;
            accumulated+=frost*flash*fxGlow(length(q)-r,0.003)*(1.0-z);
        }
    }
    return accumulated+reflection+transmission;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(tone(ro,normalize(rd+0.23*(du+dv)),time)
             + tone(ro,normalize(rd-0.23*(du+dv)),time));
}
