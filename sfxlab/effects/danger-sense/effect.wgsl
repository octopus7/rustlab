fn alertGem(p: vec3f) -> vec2f {
    let cut = fxFold(p.xz,7.0);
    let shaft = max(cut.x-0.054-0.121*(p.y-0.104),abs(p.y-0.108)-0.147);
    let bevel = max(cut.x+0.79*p.y-0.256,cut.x-0.71*p.y-0.056);
    let point = max(shaft,bevel);
    let bead = length(p-vec3f(0,-0.127,0))-0.054;
    return vec2f(min(point,bead),select(0.0,1.0,bead<point));
}

fn alertRay(ro: vec3f, rd: vec3f,t: f32) -> vec3f {
    let phase = fract(1.71*t+0.719);
    let jump = sin(3.14159*phase)*exp(-2.57*phase);
    let flash = exp(-6.8*phase);
    let center = vec3f(0,0.304+0.106*jump,0);
    let r = fxRotate(0.84*t);
    let o = ro-center;
    let local = vec3f(r*o.xz,o.y).xzy;
    let dir = vec3f(r*rd.xz,rd.y).xzy;
    let red = vec3f(1.17,0.089,0.026);
    let gold = vec3f(1.39,0.664,0.069);
    var rgb = fxFloor(ro,rd,red*(0.097+0.17*flash),0.27);
    let plane = fxPlane(ro,rd,vec3f(0,1,0),0.003);
    if plane>0.0 {
        let p = ro+rd*plane;
        let u = fxFold(r*p.xz,3.0);
        let edge = u.x-0.159;
        let line = abs(edge)-0.014;
        let dashed = step(0.41,fract(21.0*u.y));
        rgb+=red*(fxGlow(line,0.0026)+0.51*dashed*fxGlow(edge,0.0061));
        rgb+=gold*fxGlow(u.x-0.108-phase*0.068,0.0021)*(1.0-phase);
    }
    let span = fxBall(local,dir,0.273);
    var d = span.x;
    var block = 8.0;
    for(var k=0;k<65;k++){
        if d>span.y {break;}
        let p = local+dir*d;
        let m = alertGem(p);
        if m.x<0.00042 {
            block=d;
            let e = vec2f(0.00048,0);
            let n = normalize(vec3f(alertGem(p+e.xyy).x,alertGem(p+e.yxy).x,alertGem(p+e.yyx).x)-m.x);
            let rim = pow(1.0-clamp(-dot(n,dir),0.0,1.0),2.1);
            let readout = fxGlow(p.y-phase*0.34+0.041,0.017);
            rgb=fxBrass(n,dir,red)*0.69+red*(0.19+rim*0.44+flash*0.47);
            rgb+=gold*(readout*0.95+fxGlow(p.y-0.227,0.0033));
            break;
        }
        d+=m.x*0.84;
    }
    for(var i=0;i<3;i++){
        let a = f32(i)*fxTau/3.0+t*0.83+0.76;
        let x = vec3f(fxPolar(a),0).xzy;
        let tangent = vec3f(-sin(a),0,cos(a));
        let pos = x*0.253+vec3f(0,0.138+0.079*jump,0);
        for(var j=0;j<2;j++){
            let apex = pos+vec3f(0,0.071+0.051*f32(j),0);
            let base = apex-vec3f(0,0.092,0)-x*0.014;
            let left = fxTrail(ro,rd,base-0.074*tangent,apex);
            let right = fxTrail(ro,rd,base+0.074*tangent,apex);
            let hit = select(left,right,right.x<left.x);
            if hit.z<block {
                let scale = select(0.0068,0.0045,j==1);
                rgb+=gold*fxGlow(hit.x,scale)*(0.32+0.61*hit.y)*(0.93+flash);
            }
        }
    }
    for(var i=0;i<25;i++){
        let f = f32(i);
        let age = fract(1.71*t+hash21(vec2f(f,17)));
        let a = fxPolar(f*2.399+0.34*t);
        let tip = vec3f(a*(0.119+0.171*age),0.242+age*0.379).xzy;
        let trail = fxTrail(ro,rd,tip-vec3f(a*0.023,0.053).xzy,tip);
        if trail.z<block {rgb+=red*fxGlow(trail.x,0.0023)*sin(3.14*age)*trail.y;}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (alertRay(ro, normalize(rd + diagonal), time)
                + alertRay(ro, normalize(rd - diagonal), time));
}
