// Three independent strips of silk. Each section is a pair of triangles,
// with a narrow metallic selvage and a feathered, translucent train.
fn waltz(f: f32, i: f32, t: f32) -> vec3f {
    let a=2.0943951*i+7.6*f+t*2.17+0.25*sin(13.0*f-t*2.8);
    let fanning=pow(abs(2.0*f-1.0),1.16);
    let r=0.064+0.219*fanning+0.024*cos(16.0*f+2.8*t+i);
    let drift=fxPolar(3.0*f+1.6*t)*0.061;
    let q=r*fxPolar(a)+drift;
    let y=0.028+0.601*f+0.039*sin(7.0*f-3.3*t+i);
    return vec3f(q.x,y,q.y);
}

fn hem(f: f32, i: f32, t: f32) -> vec3f {
    let a=2.0943951*i+7.6*f+t*2.17+0.25*sin(13.0*f-t*2.8);
    let twist=10.5*f-2.9*t+i+0.34*sin(23.1*f+2.5*t);
    let amount=(0.021+0.058*pow(1.0-f,2.0))*smoothstep(0.0,0.09,f)*(1.0-smoothstep(0.89,1.0,f));
    let b=fxPolar(a)*cos(twist);
    return amount*vec3f(b.x,sin(twist),b.y);
}

// Return depth and UV coordinate in the triangle. A miss is beyond the eye.
fn poly(o: vec3f, d: vec3f, a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    let ab=b-a;
    let ac=c-a;
    let h=cross(d,ac);
    let den=dot(ab,h);
    if abs(den)<1e-9 {return vec3f(10.0);}
    let s=o-a;
    let u=dot(s,h)/den;
    let v=dot(d,cross(s,ab))/den;
    if u<0.0 || v<0.0 || u+v>1.0 {return vec3f(10.0);}
    return vec3f(dot(ac,cross(s,ab))/den,u,v);
}

fn dance(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tones=array<vec3f,3>(vec3f(0.93,0.124,0.40),vec3f(0.18,0.52,1.0),vec3f(0.095,0.91,0.65));
    let gleam=vec3f(1.0,0.74,0.29);
    var col=fxFloor(ro,rd,vec3f(0.134,0.042,0.12),0.351);
    var radiance=vec3f(0.0);
    var gleams=vec3f(0.0);
    var closest=8.0;
    var face=vec3f(0);
    for(var j=0;j<3;j++){
        let m=f32(j);
        let tone=tones[j];
        var a=waltz(0.0,m,time);
        var e=hem(0.0,m,time);
        var rim=0.0;
        for(var k=1;k<=62;k++){
            let u=f32(k)/62.0;
            let b=waltz(u,m,time);
            let h=hem(u,m,time);
            if fxRay(a-ro,rd)<0.153 {
                let left=poly(ro,rd,a-e,a+e,b-h);
                let right=poly(ro,rd,b+h,b-h,a+e);
                let z=min(left.x,right.x);
                if z<8.0 {
                    let side=select(1.0-right.y,left.y,left.x<right.x);
                    let crosswise=select(1.0-right.z,left.z,left.x<right.x);
                    let s=(f32(k)-1.0+crosswise)/62.0;
                    let tangent=waltz(s+0.002,m,time)-waltz(s-0.002,m,time);
                    let n=normalize(cross(tangent,mix(e,h,crosswise)+vec3f(0.000001)));
                    let l=abs(dot(n,normalize(vec3f(-0.61,0.88,0.53))));
                    let braid=0.5+0.5*sin(side*18.85+sin(s*47.0+time*2.4)*2.0);
                    let gold=1.0-smoothstep(0.012,0.053,min(side,1.0-side));
                    let lace=pow(0.5+0.5*cos(62.832*s+side*37.69),4.0);
                    let edge=pow(1.0-abs(dot(n,rd)),2.0);
                    let folds=0.31+0.53*l+0.19*braid;
                    let silk=tone*folds+gleam*(gold*0.89+lace*0.083)+vec3f(0.55,0.71,0.89)*edge*0.32;
                    radiance+=silk*0.19;
                    if z<closest {face=silk;closest=z;}
                }
                let tint=fxTrail(ro,rd,a+e,b+h);
                let base=fxTrail(ro,rd,a-e,b-h);
                let seam=min(tint.x,base.x);
                rim=max(rim,fxGlow(seam,0.0028));
            }
            a=b;
            e=h;
        }
        gleams+=rim*(0.23*gleam+0.42*tone);
        for(var k=0;k<17;k++){
            let f=f32(k);
            let seed=hash21(vec2f(m,f));
            let age=fract(time*0.49+seed);
            let pos=waltz(f/17.0,m,time-age*0.53)+vec3f(0,-0.093,0)*age-ro;
            if dot(pos,rd)<closest {gleams+=mix(tone,gleam,seed)*fxStar(pos,rd,0.0018+seed*0.0024)*sin(3.14159*age);}
        }
    }
    if closest<8.0 {col=col*0.18+face*0.79;}
    let hit=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if hit>0.0 && hit<closest {
        let q=(ro+rd*hit).xz;
        for(var i=0;i<3;i++) {
            let j=f32(i);
            let a=atan2(q.y,q.x)-2.17*time-2.0943951*j;
            let h=fract(-a/fxTau);
            let r=0.267+0.044*sin(a*2.0+time*1.4+j);
            let f=exp(-6.0*h)*smoothstep(0.0,0.06,h);
            col+=tones[i]*f*(0.30*fxGlow(length(q)-r,0.0056)+0.25*fxGlow(length(q)-r,0.031));
        }
    }
    return col+radiance+gleams;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(dance(ro,normalize(rd+0.23*(du+dv)),time)
             + dance(ro,normalize(rd-0.23*(du+dv)),time));
}
