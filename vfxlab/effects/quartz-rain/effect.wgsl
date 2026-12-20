fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let lilac=vec3f(0.68,0.37,1.0);
    let sky=vec3f(0.17,0.71,1.0);
    let white=vec3f(0.89,0.93,1.0);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.033);
    var depth=6.0;
    var col=studio(rd);
    if g>0.0 {
        depth=g;
        let p=ro+rd*g;
        let rough=fbm3(p*vec3f(41,13,78));
        let stone=mix(vec3f(0.064,0.049,0.12),vec3f(0.29,0.27,0.41),rough);
        col=mix(stone,col,smoothstep(0.23,0.487,length(p.xz)));
    }
    var light=vec3f(0);
    for(var i=0;i<43;i++){
        let k=f32(i);
        let seed=hash21(vec2f(17,k));
        let f=fract(time*(0.46+0.19*seed)+hash21(vec2f(k,19)));
        let dir=fxPolar(k*2.39996);
        let xz=dir*(0.057+0.234*sqrt(seed));
        let base=vec3f(xz.x,0.033,xz.y);
        let dye=mix(lilac,sky,hash21(vec2f(4,k)));
        let life=clamp(f/0.68,0.0,1.0);
        let h=0.548*(1.0-life*life);
        let at=base+vec3f(-0.17,1.0,0.068)*h;
        let r=(0.008+0.021*seed)*smoothstep(0.0,0.093,f)*(1.0-smoothstep(0.679,0.741,f));
        if r>0.0006 {
            let delta=ro-at;
            let tilt=fxRotate(-0.167);
            let a=vec3f(tilt*delta.xy,delta.z);
            let b=vec3f(tilt*rd.xy,rd.z);
            let bound=fxBall(a,b,r*2.6);
            var z=bound.x;
            for(var j=0;j<47 && z<min(bound.y,depth);j++){
                let p=a+b*z;
                let facet=fxFold(fxRotate(2.4*time+k)*p.xz,5.0);
                let dist=facet.x+0.44*abs(p.y)-r;
                if dist<0.00028 {
                    depth=z;
                    let dirN=fxPolar(facet.z*fxTau/5.0-2.4*time-k);
                    let n=normalize(vec3f(dirN.x,0.44*sign(p.y),dirN.y));
                    let cut=fxGlow(p.y,0.0017);
                    col=fxBrass(n,b,dye)+dye*0.39+white*cut*0.69;
                    break;
                }
                z+=dist*0.78;
            }
            let ray=fxTrail(ro,rd,at,at+vec3f(-0.17,1.0,0.068)*0.089);
            if ray.z<depth+0.056 {
                light+=dye*fxGlow(ray.x,0.0041)*(1.0-ray.y)*life;
            }
        }
        if f>0.68 {
            let age=(f-0.68)/0.32;
            let flash=1.0-age;
            if g>0.0 && g<=depth {
                let dist=length((ro+rd*g).xz-xz);
                light+=dye*fxGlow(dist-0.118*sqrt(age),0.0028)*flash;
            }
            if dot(base-ro,rd)<depth+0.023 {
                light+=white*fxStar(base-ro,rd,0.0086)*flash*flash;
            }
            for(var j=0;j<6;j++){
                let arc=fxPolar(k+f32(j)*fxTau/6.0)*age*0.119;
                let tip=base+vec3f(arc.x,0.49*age*(1.0-age),arc.y);
                if dot(tip-ro,rd)<depth {
                    light+=mix(white,dye,age)*fxGlow(fxRay(tip-ro,rd),0.0028)*flash;
                }
            }
        }
    }
    return col+light;
}
