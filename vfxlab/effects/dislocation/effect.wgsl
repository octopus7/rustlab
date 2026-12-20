// Intersections are evaluated after a different rigid transform for
// each stone drum. Gold veins are evaluated in the original solid space.
fn carve(p:vec3f)->f32 {
    let a=fxFold(p.xz,6.0);
    let base=a.x-0.116;
    let peak=a.x-0.118+1.02*max(0.0,abs(p.y)-0.119);
    return max(base,peak*0.67);
}

fn carvedStone(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let pulse=0.5-0.5*cos(time*1.56);
    let distortion=smoothstep(0.08,0.81,pulse);
    let center=fxCenter+vec3f(0,0.045+0.021*sin(2.69*time),0);
    let sun=normalize(vec3f(-0.42,0.83,0.54));
    let gold=vec3f(1,0.58,0.163);
    let luminous=vec3f(0.28,0.83,1);
    let violet=vec3f(0.63,0.21,1.0);
    var c=fxFloor(ro,rd,violet*0.21,0.261);
    var depth=8.0;
    for(var j=-3;j<=3;j++){
        let f=f32(j);
        let turn=fxPolar(time*1.85+f*0.92)*0.139*distortion;
        let step=0.066;
        let origin=center+vec3f(turn.x,f*(step+0.026*distortion),turn.y);
        let p=ro-origin;
        let rotation=fxRotate(time*0.54+0.53*distortion*f);
        let a=rotation*p.xz;
        let b=rotation*rd.xz;
        let o=vec3f(a.x,p.y,a.y);
        let d=vec3f(b.x,rd.y,b.y);
        let box=boxRange(o,d,vec3f(-0.142,-0.032,-0.142),vec3f(0.142,0.032,0.142));
        var t=box.x;
        if t>=box.y || t>depth {continue;}
        for(var k=0;k<46 && t<=box.y && t<depth;k++){
            let local=o+d*t;
            let q=local+vec3f(0,f*step,0);
            let shape=carve(q);
            if shape<=0.00052 {
                let wedge=fxFold(q.xz,6);
                let theta=wedge.z*fxTau/6.0;
                let edge=fxPolar(theta);
                let slope=select(0.0,sign(q.y),abs(q.y)>0.120);
                let n=normalize(vec3f(edge.x,slope,edge.y));
                let grain=fbm3(q*34+vec3f(2.1,0,1.1));
                let light=0.34+0.64*saturate(dot(n,sun));
                let crystal=mix(vec3f(0.132,0.054,0.36),vec3f(0.495,0.261,0.79),grain);
                let side=0.032-abs(local.y);
                let vein=abs(grain-0.483);
                let border=abs(wedge.x*0.57735-abs(wedge.y));
                let inlay=min(border,min(abs(side-0.004),vein*0.035));
                c=crystal*light+0.32*fxBrass(n,d,crystal);
                c+=gold*fxGlow(inlay,0.0011)*0.55;
                let glyph=abs(abs(wedge.y)+abs(local.y)*0.94-0.019);
                c+=luminous*fxGlow(glyph,0.00148)*(0.65+0.54*pulse);
                if side<0.00012 && shape<0.0001 {
                    let r=length(local.xz);
                    let tone=fbm3(vec3f(q.xz*21.0+vec2f(f,0),time*0.64));
                    let heart=mix(luminous,violet,smoothstep(0.058,0.118,r));
                    c=heart*(0.41+tone)+gold*fxGlow(shape,0.002);
                    c+=luminous*(fxGlow(r-0.063,0.0016)+0.48*fxGlow(r-0.087,0.0013));
                }
                depth=t;
                break;
            }
            t+=shape*0.94;
        }
    }
    for(var j=-3;j<=3;j++){
        let f=f32(j);
        let turn=fxPolar(time*1.85+f*0.92)*0.139*distortion;
        let pos=center+vec3f(turn.x,f*(0.066+0.026*distortion),turn.y);
        if j<3 {
            let step=fxPolar(time*1.85+(f+1)*0.92)*0.139*distortion;
            let next=center+vec3f(step.x,(f+1)*(0.066+0.026*distortion),step.y);
            let line=fxTrail(ro,rd,pos,next);
            if line.z<depth {c+=luminous*fxGlow(line.x,0.015)*distortion;}
        }
        for(var s=0;s<9;s++){
            let id=f32(s);
            let a=id*2.39996+time*1.05+f;
            let h=sin(id*2.61+time*2.4+f)*0.018;
            let orbit=fxPolar(a)*(0.148+0.045*sin(id*27.2));
            let end=pos+vec3f(orbit.x,h,orbit.y);
            if dot(end-ro,rd)<depth {
                c+=mix(gold,luminous,0.5+0.5*sin(id+time))*fxStar(end-ro,rd,0.0034)*(0.32+distortion*0.42);
            }
        }
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(carvedStone(ro,normalize(rd+delta),time)+carvedStone(ro,normalize(rd-delta),time));
}
