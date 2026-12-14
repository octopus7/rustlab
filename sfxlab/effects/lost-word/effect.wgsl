fn stroke(p:vec2f,a:vec2f,b:vec2f)->f32{
    let ab=b-a;
    return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
fn lostGlyph(u:vec2f)->f32{
    let p=vec2f(abs(u.x),u.y);
    var d=stroke(p,vec2f(0,-0.243),vec2f(0,0.212))-0.014;
    d=min(d,stroke(p,vec2f(0,-0.130),vec2f(0.138,0.008))-0.017);
    d=min(d,stroke(p,vec2f(0.138,0.008),vec2f(0.138,0.135))-0.018);
    d=min(d,stroke(p,vec2f(0.089,0.086),vec2f(0.178,0.175))-0.010);
    d=min(d,stroke(p,vec2f(0,0.077),vec2f(0.077,0.0))-0.010);
    d=min(d,stroke(p,vec2f(0.075,0.186),vec2f(0,0.266))-0.012);
    d=min(d,stroke(p,vec2f(0.075,0.186),vec2f(0,0.094))-0.012);
    d=min(d,stroke(p,vec2f(0.061,-0.228),vec2f(0,-0.165))-0.012);
    d=min(d,abs(length(p-vec2f(0.138,-0.113))-0.034)-0.007);
    return min(d,length(p-vec2f(0.138,-0.113))-0.009);
}
fn wordRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let spin=fxRotate(-0.37*sin(t*0.87)-0.058*t);
    let rel=ro-fxCenter-vec3f(0,0.025*sin(2.3*t),0);
    let o=vec3f(spin*rel.xz,rel.y).xzy;
    let d=vec3f(spin*rd.xz,rd.y).xzy;
    let breakage=0.045+smoothstep(-0.5,0.86,cos(1.57*t));
    let cobalt=vec3f(0.14,0.37,1.0);
    let ember=vec3f(1.0,0.53,0.13);
    let jade=vec3f(0.11,1.0,0.75);
    var c=fxFloor(ro,rd,cobalt*0.22,0.31);
    var depth=4.0;
    for(var i=0;i<12;i++){
        let k=f32(i);
        let shift=(vec3f(sin(k*7.7+t),0.0,cos(k*4.7-t))*vec3f(0.105,0.0,0.152))*breakage;
        let r=fxRotate(0.69*breakage*sin(8.17*k+0.45*t));
        let p=vec3f(r*(o-shift).xz,o.y-(k-5.5)*0.050).xzy;
        let ray=vec3f(r*d.xz,d.y).xzy;
        let size=vec3f(0.213,0.0239,0.032);
        let range=boxRange(p,ray,-size,size);
        if range.x>=range.y{continue;}
        let tint=mix(vec3f(0.22,0.12,1),jade,0.52+0.45*sin(k*0.91-t));
        var s=range.x;
        var glow=0.0;
        for(var j=0;j<29;j++){
            let q=p+ray*s;
            let glyph=lostGlyph(q.xy+vec2f(0,(k-5.5)*0.05));
            let g=max(glyph,abs(q.z)-0.021);
            glow=max(glow,fxGlow(glyph,0.006)*(1.0-smoothstep(0.012,0.048,abs(q.y))));
            if g<0.00035 {
                if s<depth {
                    let seam=0.024-abs(q.y);
                    c=tint*(0.065+0.41*smoothstep(0.019,0.021,abs(q.z)));
                    c+=ember*fxGlow(min(seam,abs(glyph+0.002)),0.0016);
                    c+=jade*fxGlow(abs(q.z)-0.018,0.0026)*0.37;
                    c+=tint*0.24*noise3(q*135.0);
                    depth=s;
                }
                break;
            }
            s+=g;
            if s>range.y{break;}
        }
        if range.x<=depth{c+=tint*glow*0.095;}
    }
    for(var i=0;i<26;i++){
        let k=f32(i);
        let a=k*fxTau/26.0+t*0.59;
        let R=fxRotate(-a);
        let z=0.12*sin(3.0*a+t);
        let turn=fxRotate(0.5*sin(k*0.7+t)+0.12);
        let u=vec3f(R*o.xy,o.z);
        let w=vec3f(R*d.xy,d.z);
        let p=vec3f(turn*vec2f(u.x-0.349,u.z-z),u.y).xzy;
        let ray=vec3f(turn*w.xz,w.y).xzy;
        let s=fxPlane(p,ray,vec3f(0,0,1),0.0);
        if s>0.0 && s<depth{
            let q=(p+ray*s).xy;
            if max(abs(q.x),abs(q.y))<0.069 {
                var rune=stroke(q,vec2f(-0.018,0),vec2f(0.019,0));
                rune=min(rune,stroke(q,vec2f(-0.011,0),vec2f(0.002,0.015*sign(cos(k)))));
                if (i%3)!=0 {rune=min(rune,stroke(q,vec2f(0.017,0),vec2f(0.005,-0.017)));}
                if (i%2)==0 {rune=min(rune,abs(length(q-vec2f(0.018,0))-0.009));}
                c+=mix(jade,ember,0.47+0.45*cos(k*0.7))*fxGlow(rune,0.0021);
            }
        }
        let glint=vec3f(fxPolar(a)*0.35,z)-o;
        c+=cobalt*fxGlow(fxRay(glint,d),0.019)*0.15;
        if (i%5)==0{c+=ember*fxStar(vec3f(fxPolar(a)*0.418,-z)-o,d,0.0042);}
    }
    c+=cobalt*fxGlow(fxRay(o,d),0.163)*0.14;
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(wordRay(ro, normalize(rd+offset), time) + wordRay(ro, normalize(rd-offset), time));
}
