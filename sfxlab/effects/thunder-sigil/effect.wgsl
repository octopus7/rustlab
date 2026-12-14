const amethyst=vec3f(0.44,0.087,0.92);
const spark=vec3f(0.96,0.83,1);
const gold=vec3f(1.0,0.39,0.082);

fn crest(q:vec2f,t:f32,aa:f32)->vec3f {
    let outer=fxFold(q,8.0);
    let r=length(q);
    if r>0.49 {return vec3f(0);}
    let node=length(outer.xy-vec2f(0.311,0));
    let edge=abs(outer.y)+abs(outer.x-0.32)*0.74;
    let petals=abs(abs(outer.y)+0.49*abs(outer.x-0.165)-0.052);
    let wave=fract(1.22*t-r*2.9);
    let impact=exp(-60.0*(wave-0.5)*(wave-0.5));
    let f=0.5+0.5*cos(outer.z*fxTau/8.0-t*4.71);
    let note=pow(f,13.0);
    let orbit=fxFold(fxRotate(t*0.38)*q,48.0);
    let marks=abs(orbit.y)+0.27*abs(orbit.x-0.369);
    let trim=min(min(abs(outer.x-0.327),abs(outer.x-0.317)),abs(marks-0.0061));
    let glyph=min(abs(edge-0.038),abs(node-0.017));
    var v=amethyst*(0.33+0.36*impact)*(fxGlow(trim,aa)+1.45*fxGlow(petals,aa));
    v+=gold*(0.42+1.28*note)*fxGlow(glyph,aa*1.36);
    v+=spark*(0.18+0.72*note)*fxGlow(node,0.014);
    v+=amethyst*impact*(0.44*exp(-r*2.65)+0.45*fxGlow(r-0.154,aa));
    v+=gold*0.73*(fxGlow(abs(outer.x-0.181)-0.006,aa)+fxGlow(r-0.075,aa));
    return v*(1.0-smoothstep(0.384,0.475,r));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(0.46+time*0.33);
    let x=rot*ro.xz;
    let y=rot*rd.xz;
    let o=vec3f(x.x,ro.y,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    let ground=fxPlane(o,d,vec3f(0,1,0),0.077);
    var col=fxFloor(ro,rd,vec3f(0.095,0.051,0.136),0.35);
    if ground>0 {
        let q=(o+d*ground).xz;
        let aa=0.00185+0.0021*exp(-abs(d.y)*8.0);
        col+=crest(q/0.884,time,aa*1.14);
    }
    let crown=vec3f(0,0.569+0.04*sin(4.71*time),0);
    let heart=vec3f(0,0.18,0);
    var beam=1.0;
    for(var j=0;j<8;j++){
        let k=f32(j);
        let a=k*fxTau/8.0;
        let dir=vec3f(cos(a),0,sin(a));
        let charge=0.5+0.5*cos(a-time*4.71);
        let jump=pow(charge,13.0);
        let source=dir*0.275+vec3f(0,0.077,0);
        col+=gold*(0.22+1.3*jump)*fxStar(source-o,d,0.0067);
        var last=source;
        var near=1.0;
        var core=1.0;
        let base=vec3f(0,time*8.66,k*3.73);
        for(var l=1;l<=31;l++){
            let h=f32(l)/31.0;
            let wobble=vec3f(noise3(base+vec3f(f32(l),0,0)),noise3(base+vec3f(f32(l),4,5)),
                             noise3(base+vec3f(f32(l),19,3)))-0.5;
            let wiggle=sin(h*3.14159);
            let p=mix(source,crown,h)+wiggle*(0.087*wobble+0.116*dir);
            let w=fxTrail(o,d,last,p);
            near=min(near,w.x);
            if l<9 {core=min(core,w.x+0.006*h);}
            last=p;
        }
        col+=amethyst*fxGlow(near,0.0087)*(0.061+0.85*jump);
        col+=spark*fxGlow(near,0.0029)*(0.071+0.98*jump);
        col+=gold*fxGlow(core,0.003)*(0.41+1.3*jump);
        if j<3 {
            last=heart;
            for(var m=1;m<=23;m++){
                let h=f32(m)/23.0;
                let twist=fxPolar(h*10.0+time*9.0+k*2.094);
                let p=mix(heart,crown,h)+vec3f(twist.x,0,twist.y)*sin(h*3.141592)*0.047;
                beam=min(beam,fxTrail(o,d,last,p).x);
                last=p;
            }
        }
    }
    let throb=0.5+0.5*sin(time*9.42);
    col+=gold*fxGlow(beam,0.0058)*(0.43+throb*0.31)+spark*0.64*fxGlow(beam,0.002);
    col+=amethyst*fxStar(crown-o,d,0.021)+spark*fxStar(crown-o,d,0.0125);
    col+=gold*fxStar(heart-o,d,0.019);
    for(var j=0;j<73;j++){
        let k=f32(j);
        let h=fract(1.56*time+hash21(vec2f(k,7.12)));
        let u=fxPolar(k*2.4-time*2.19)*(0.042+0.29*hash21(vec2f(0.44,k)));
        let p=vec3f(u.x,0.077+0.51*h,u.y);
        let q=p+vec3f(-u.y*0.088,0.011+0.052*hash21(vec2f(k,0.08)),u.x*0.088);
        let hit=fxTrail(o,d,p,q);
        col+=mix(amethyst,gold,hash21(vec2f(0.29,k)))*sin(h*3.14159)*fxGlow(hit.x,0.0019)*hit.y;
    }
    return col;
}
