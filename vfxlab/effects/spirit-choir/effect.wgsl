// Three masks breathe independently on top of the same advancing metre.
// Their eye and mouth openings are real cutouts through the porcelain.
fn mask(p: vec3f, vowel: f32) -> vec2f {
    let v=vec3f(abs(p.x),p.y,p.z);
    let radius=0.101+0.11*p.y;
    let shell=length(v*vec3f(1.08,0.82,1.34))-radius;
    let tilt=fxRotate(-0.244)*(v.xy-vec2f(0.043,0.017));
    let eye=abs(tilt.y+0.005-10.7*tilt.x*tilt.x)+0.49*abs(tilt.x)-0.015;
    let hole=length((v.xy+vec2f(0,0.05))*vec2f(1.1,1.88-vowel*1.19))-0.016;
    let cutout=max(abs(shell)-0.004,-min(eye,hole));
    let face=max(cutout,-p.z-0.013);
    let nose=length((v-vec3f(0,-0.01,0.074))*vec3f(1.56,0.61,1.04))-0.018;
    var s=vec2f(min(nose*0.61,face*0.62),1.0);
    let rim=length(vec2f(shell,p.z+0.012))-0.008;
    let crest=fxRod(v,vec3f(0.018,0.117,0.006),vec3f(0.063,0.184,0.0))-0.006;
    let curl=fxRod(v,vec3f(0.069,0.091,0.002),vec3f(0.106,0.145,0.006))-0.005;
    let bead=length(v-vec3f(0.063,0.184,0.0))-0.011;
    let rimUp=fxRod(v,vec3f(0.106,0.145,0.006),vec3f(0.053,0.128,0.003))-0.004;
    let cross=fxRod(v,vec3f(0.063,0.184,0),vec3f(0.0,0.141,0.002))-0.005;
    let crown=min(min(rim*0.71,bead),min(min(crest,curl),min(rimUp,cross)));
    if crown<s.x {s=vec2f(crown,2.0);}
    let stone=length((v-vec3f(0,0.088,0.064))*vec3f(1,0.67,1))-0.015;
    let jewel=min(stone,length(v-vec3f(0.106,0.145,0.006))-0.010);
    if jewel<s.x {s=vec2f(jewel*0.65,3);}
    return s;
}

fn choir(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let tones=array<vec3f,3>(vec3f(0.097,0.73,1.0),vec3f(1.0,0.59,0.14),vec3f(0.94,0.18,0.55));
    let gold=vec3f(0.98,0.61,0.19);
    var col=fxFloor(ro,rd,vec3f(0.125,0.071,0.15),0.373);
    var depth=9.0;
    var lights=array<vec4f,3>();
    for(var i=0;i<3;i++) {
        let k=f32(i)-1.0;
        let tone=tones[i];
        let angle=time*3.28+k*2.0944;
        let note=0.5+0.5*sin(angle);
        let vowel=pow(note,1.7);
        let anchor=vec3f(0.231*k,0.428-0.135*abs(k)+0.035*cos(angle*0.5),0.079-0.15*abs(k)+0.038*sin(angle*0.5));
        let scale=1.0+0.14*abs(k);
        let input=(ro-anchor)*scale;
        let spin=fxRotate(k*0.34+0.13*cos(angle*0.5));
        let tilt=fxRotate(0.038+0.22*vowel);
        let u=spin*input.xz;
        let v=spin*rd.xz;
        let o=vec3f(u.x,tilt*vec2f(input.y,u.y));
        let d=vec3f(v.x,tilt*vec2f(rd.y,v.y));
        let bound=boxRange(o,d,vec3f(-0.145,-0.15,-0.046),vec3f(0.145,0.216,0.12));
        var stepT=bound.x;
        for(var j=0; j<94 && stepT<min(depth*scale,bound.y);j++){
            let p=o+d*stepT;
            let hit=mask(p,vowel);
            if hit.x<0.00043 {
                depth=stepT/scale;
                let e=vec2f(0.00047,-0.00047);
                let n=normalize(e.xyy*mask(p+e.xyy,vowel).x+e.yyx*mask(p+e.yyx,vowel).x
                         +e.yxy*mask(p+e.yxy,vowel).x+e.xxx*mask(p+e.xxx,vowel).x);
                let light=0.39+0.52*max(0.0,dot(n,normalize(vec3f(-0.63,0.72,0.63))));
                let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.1);
                col=mix(vec3f(0.94,0.87,0.71),tone,0.17+0.56*smoothstep(0.039,0.096,p.y))*light;
                col+=tone*edge*0.56;
                let cheek=abs(abs(p.x)-0.044)-0.41*p.y;
                let gilt=abs(cheek-0.018);
                if p.y<0.0 && p.y> -0.046 {col+=gold*fxGlow(gilt,0.0017)*0.46;}
                if hit.y>1.5 {col=fxBrass(n,d,gold);}
                if hit.y>2.5 {col=fxBrass(n,d,tone)+tone*(0.36+vowel);}
                break;
            }
            stepT+=hit.x*0.88;
        }
        let plane=fxPlane(o,d,vec3f(0,0,1),0.154+0.18*note);
        if plane>0.0 && plane/scale<depth {
            let p=(o+plane*d).xy+vec2f(0,0.051);
            let arc=atan2(p.y,p.x);
            let ring=fxGlow(length(p)-0.123*note,0.0027);
            col+=tone*ring*sin(3.14159*note)*(0.26+0.21*sin(7.0*arc+4.7*time));
        }
        let fire=vec3f(0,0.014,0.017)-o;
        if dot(fire,d)/scale<depth {
            col+=tone*(0.65+vowel*0.53)*fxGlow(fxRay(fire,d),0.057);
        }
        let joint=vec3f(0,-0.054,0.091)-o;
        let glow=fxGlow(fxRay(joint,d),0.015)*vowel;
        lights[i]=vec4f(tone*glow,dot(joint,d)/scale);
        for(var j=0;j<3;j++){
            let f=f32(j);
            var last=anchor-vec3f(0,0.054,0);
            var haze=0.0;
            for(var r=1;r<=30;r++){
                let h=f32(r)/30.0;
                let radius=sin(3.141593*h)*0.058+0.018;
                let spiral=fxPolar(f*2.0944+7.07*h-time*3.28)*radius;
                let p=mix(anchor,vec3f(k*0.15,0.022,-0.14),h)+vec3f(spiral.x,0.0,spiral.y);
                let seg=fxTrail(ro,rd,last,p);
                if seg.z<depth {haze=max(haze,(1.0-h)*fxGlow(seg.x,0.0045));}
                last=p;
            }
            col+=tone*haze*(0.44+0.54*note);
        }
    }
    for(var i=0;i<3;i++) {
        if lights[i].w<depth {col+=lights[i].xyz;}
    }
    for(var i=0;i<35;i++){
        let k=f32(i);
        let h=fract(time*0.26+k*0.618034);
        let spin=fxPolar(k*2.47+3.14*h)*(0.16+0.19*hash21(vec2f(k,7.6)));
        let q=vec3f(spin.x,h*0.65,spin.y)-ro;
        if dot(q,rd)<depth {col+=tones[i%3]*fxStar(q,rd,0.0025)*sin(h*3.14159);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(choir(ro,normalize(rd+0.23*(du+dv)),time)
             + choir(ro,normalize(rd-0.23*(du+dv)),time));
}
