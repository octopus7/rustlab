fn lineInk(p:vec2f,a:vec2f,b:vec2f)->f32 {
    let ab=b-a;
    let along=clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0);
    return length(p-a-along*ab);
}

// A central stem, a variable pair of strokes and a seed point generate
// the angular inscriptions. Coordinates are local to a falling letter.
fn runeInk(p:vec2f,code:f32)->f32 {
    var ink=lineInk(p,vec2f(0,-0.79),vec2f(0,0.76));
    let signA=select(-1.0,1.0,code%2.0<1.0);
    let signB=select(-1.0,1.0,code%4.0<2.0);
    ink=min(ink,lineInk(p,vec2f(0,0.24),vec2f(0.53*signA,0.24+0.43*signB)));
    ink=min(ink,lineInk(p,vec2f(-0.56*signA,0.19),vec2f(0,-0.39*signB)));
    if code%8.0<4.0 {
        ink=min(ink,lineInk(p,vec2f(0,-0.72),vec2f(0.48*signA,-0.28)));
    } else {
        ink=min(ink,lineInk(p,vec2f(-0.47,-0.59),vec2f(0.33,-0.59)));
    }
    if code>=8.0 {ink=min(ink,length(p-vec2f(-0.47*signA,0.65))-0.04);}
    return ink;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let tile=(ro+rd*plane).xz;
    let violet=vec3f(0.59,0.19,1.0);
    let gold=vec3f(1.0,0.66,0.23);
    let pearl=vec3f(0.57,0.69,1);
    var c=fxFloor(ro,rd,vec3f(0.067,0.022,0.15),0.34);
    let radius=length(tile);
    if plane>0.0 {
        let rim=min(abs(radius-0.345),abs(radius-0.33));
        let arc=fxFold(fxRotate(time*0.39)*tile,24.0);
        let border=abs(length(arc.xy-vec2f(0.338,0))-0.018);
        c+=gold*fxGlow(rim,0.002)*0.48+violet*fxGlow(border,0.002)*0.57;
    }
    for(var k=0;k<20;k++){
        let num=f32(k);
        let seed=hash21(vec2f(num,6.12));
        let angle=2.399963*num+time*0.24;
        let spiral=fxPolar(angle);
        let r=0.113+0.143*fract(num*0.326+0.1);
        let base=spiral*r;
        let normal=normalize(vec3f(0.7*spiral.x+0.21*sin(time+num),0,0.45+spiral.y*0.39));
        let axis=vec3f(normal.z,0,-normal.x);
        let speed=0.32+0.21*seed;
        let cycle=seed+time*speed;
        let phase=fract(cycle);
        let tint=mix(violet,gold,smoothstep(0.31,0.77,seed));
        let origin=vec3f(base.x,0.731-1.231*phase,base.y);
        let hit=fxPlane(ro-origin,rd,normal,0.0);
        let p=ro+rd*hit-origin;
        let local=vec2f(dot(p,axis),p.y);
        let h=origin.y+p.y;
        if hit>0.0 && abs(local.x)<0.067 && h>0 && h<0.728 {
            let row=round(local.y/0.073);
            let code=floor(16.0*hash21(vec2f(num,row+17.0*floor(cycle))));
            let uv=vec2f(local.x,local.y-row*0.073)/0.038;
            let fade=smoothstep(0.0,0.033,h)*(1.0-smoothstep(0.49,0.699,h));
            let brightness=(1.0-smoothstep(0.0,6.2,row))*smoothstep(-0.4,0.0,row);
            let ink=runeInk(uv,code);
            let glyph=fxGlow(max(ink,0.0),0.061);
            let flare=exp(-abs(local.x)*89.0)*0.37;
            let spin=smoothstep(0.015,0.24,abs(dot(rd,normal)));
            c+=mix(tint,pearl,0.36*step(row,0.1))*brightness*fade*(glyph*1.14+flare)*spin;
        }
        let glint=fxStar(origin-ro,rd,0.0048);
        c+=tint*glint*1.6*smoothstep(0.0,0.048,origin.y)*(1.0-smoothstep(0.44,0.64,origin.y));
        // The ring stays behind when the next letter moves on.
        let impact=fract(cycle-0.731/1.231)/speed;
        let sink=fxPolar(angle-0.24*impact)*r;
        if plane>0 {
            let q=length(tile-sink);
            let delta=q-(0.018+0.13*impact);
            let mask=(1.0-smoothstep(0.29,0.34,radius));
            let waves=fxGlow(delta,0.0046)+0.36*fxGlow(delta+0.034,0.003);
            c+=tint*(waves*0.85+exp(-19.0*q))*exp(-3.65*impact)*mask;
        }
        if impact<0.6 {
            for(var j=0;j<7;j++){
                let q=f32(j);
                let end=sink+fxPolar(q*2.399+num)*impact*0.13;
                let y=impact*(0.42+0.25*cos(num+q)-1.14*impact);
                if y>0.0 { c+=tint*fxStar(ro-vec3f(end.x,y,end.y),rd,0.0027)*(1.0-impact); }
            }
        }
    }
    return c;
}
