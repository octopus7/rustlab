fn fortBlock(p: vec3f,t: f32,q:vec3f) -> vec3f {
    let phase=0.5+0.5*sin(t*2.61+q.z*0.628319);
    let h=0.219+0.264*smoothstep(0.137,0.917,phase);
    let body=fxBox(vec3f(q.xy,p.y)-vec3f(0.236,0,h*0.5),vec3f(0.029,0.071,h*0.5));
    let rim=fxBox(vec3f(q.xy,p.y)-vec3f(0.236,0,h),vec3f(0.036,0.074,0.016));
    let tooth=fxBox(vec3f(q.x,abs(q.y),p.y)-vec3f(0.236,0.039,h+0.035),vec3f(0.033,0.023,0.032));
    let sigil=abs(abs(q.y)+0.49*abs(p.y-h+0.088)-0.027);
    return vec3f(min(body,min(rim,tooth)),select(0.0,1.0,min(rim,tooth)<body),sigil);
}
fn fortShape(p:vec3f,t:f32) -> vec3f {
    let q=fxFold(p.xz,10.0);
    let side=select(-1.0,1.0,q.y>0.0);
    let adj=vec3f(fxRotate(-side*fxTau/10.0)*q.xy,q.z+side);
    let a=fortBlock(p,t,q);
    let b=fortBlock(p,t,adj);
    return select(a,b,b.x<a.x);
}
fn fortRay(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let aqua=vec3f(0.079,0.829,0.862);
    let gold=vec3f(1.341,0.671,0.124);
    var rgb=fxFloor(ro,rd,aqua*0.157,0.33);
    let span=boxRange(ro,rd,vec3f(-0.304,0,-0.304),vec3f(0.304,0.58,0.304));
    var d=span.x;
    var block=8.0;
    for(var i=0;i<87;i++){
        if d>span.y {break;}
        let p=ro+rd*d;
        let h=fortShape(p,t);
        if h.x<0.00043 {
            let e=vec2f(0.00056,0);
            let n=normalize(vec3f(fortShape(p+e.xyy,t).x,fortShape(p+e.yxy,t).x,fortShape(p+e.yyx,t).x)-h.x);
            let stone=0.66+0.41*noise3(p*76.0);
            let wave=abs(fract(p.y*1.91-0.71*t)-0.5);
            rgb=fxBrass(n,rd,aqua)*0.46*stone+aqua*(0.149+0.57*fxGlow(wave,0.009)+0.082*fxGlow(fract(p.y*13.1)-0.5,0.026));
            rgb+=gold*fxGlow(h.z,0.00231);
            if h.y==1.0 {rgb=fxBrass(n,rd,gold)+gold*0.114;}
            block=d;
            break;
        }
        d+=h.x*0.634;
    }
    for(var i=0;i<45;i++){
        let f=f32(i);
        let age=fract(t*0.741+hash21(vec2f(f,43.0)));
        let pos=vec3f(fxPolar(f*2.4)*0.303,0.069+age*0.569).xzy;
        let beam=fxTrail(ro,rd,pos-vec3f(0,0.069,0),pos);
        if beam.z<block {
            rgb+=aqua*fxGlow(beam.x,0.00171)*beam.y*sin(age*3.14159);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (fortRay(ro, normalize(rd + diagonal), time)
                + fortRay(ro, normalize(rd - diagonal), time));
}
