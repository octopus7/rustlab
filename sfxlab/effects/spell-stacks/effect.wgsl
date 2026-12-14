fn runePlate(p: vec3f,t: f32,f: f32) -> vec3f {
    let cycle = fract(t*0.336+0.061);
    let turn = 0.231*t+f*0.23+0.34*sin(fxTau*cycle-f*0.98);
    let age = cycle-0.144*f;
    let charge = smoothstep(0.011,0.142,age)*(1.0-smoothstep(0.91,1.0,cycle));
    let burst = sin(3.14159*clamp((cycle-0.762)/0.232,0.0,1.0));
    let height = 0.097+0.106*f+0.024*charge+(f-2.0)*0.027*burst;
    let radius = 0.171-0.012*abs(f-2.0)+0.037*burst;
    let q = fxFold(fxRotate(turn)*p.xz,6.0);
    let y = p.y-height;
    let ring = max(abs(q.x-radius)-0.021,abs(y)-0.028);
    let bevel = abs(q.x-radius)+abs(y)-0.042;
    let u = abs(q.y)-0.042;
    let sigil = abs(abs(u)+abs(y)*1.14-0.017);
    let bridge = abs(y)*0.86+max(0.0,abs(q.y)-0.042);
    let rune = abs(abs(q.y)*0.67+abs(y)-0.018);
    var glyph = min(sigil,bridge);
    if f==0.0 {glyph=min(rune,max(abs(y),abs(u)-0.009));}
    if f==2.0 {glyph=min(rune,min(sigil,max(abs(y),abs(u+0.013)-0.012)));}
    if f==3.0 {glyph=min(sigil,max(abs(abs(y)-0.009),abs(q.y)-0.035));}
    if f==4.0 {glyph=min(min(sigil,rune),min(bridge,abs(abs(q.y)-abs(y)*0.81)+max(0.0,abs(y)-0.017)));}
    return vec3f(max(ring,bevel),charge,glyph);
}

fn stackSdf(p: vec3f,t: f32) -> vec3f {
    var hit = vec3f(8,0,0);
    for(var k=0;k<5;k++) {
        let test = runePlate(p,t,f32(k));
        if test.x<hit.x {hit=test;}
    }
    return hit;
}

fn stackRay(ro: vec3f, rd: vec3f,t: f32) -> vec3f {
    let cycle = fract(t*0.336+0.061);
    let burst = sin(3.14159*clamp((cycle-0.762)/0.232,0.0,1.0));
    let violet=vec3f(0.59,0.161,1.36);
    let icy=vec3f(0.27,0.73,1.42);
    var rgb=fxFloor(ro,rd,violet*(0.16+0.22*burst),0.231);
    let range=boxRange(ro,rd,vec3f(-0.276,0,-0.276),vec3f(0.276,0.663,0.276));
    var d=range.x;
    var block=8.0;
    var glow=0.0;
    for(var i=0;i<71;i++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let hit=stackSdf(p,t);
        if hit.x<0.00052 {
            block=d;
            let e=vec2f(0.00052,0);
            let n=normalize(vec3f(stackSdf(p+e.xyy,t).x,stackSdf(p+e.yxy,t).x,stackSdf(p+e.yyx,t).x)-hit.x);
            let steel=fxBrass(n,rd,vec3f(0.258,0.227,0.347));
            let on=hit.y;
            rgb=steel+violet*(0.109+0.28*burst)*on;
            rgb+=mix(violet,icy,0.312+0.41*on)*fxGlow(hit.z,0.0026)*(0.051+1.23*on);
            if abs(n.y)>0.64 && abs(n.y)<0.89 {rgb=fxBrass(n,rd,vec3f(1.26,0.643,0.132));}
            break;
        }
        let step=min(0.019,hit.x*0.7);
        glow+=step*hit.y*exp(-41.0*hit.x);
        d+=step;
    }
    rgb+=violet*glow*1.68;
    let beam=fxTrail(ro,rd,vec3f(0,0.043,0),vec3f(0,0.591+0.082*burst,0));
    if beam.z<block {
        rgb+=icy*fxGlow(beam.x,0.0056+0.019*burst)*(0.29+1.72*burst);
    }
    let tip = vec3f(0,0.58+0.059*burst,0);
    if dot(tip-ro,rd)<block {
        rgb+=vec3f(0.89,0.75,1.23)*fxStar(tip-ro,rd,0.0079)*(0.58+burst);
    }
    for(var j=0;j<24;j++){
        let f=f32(j);
        let age=fract(t*0.66+hash21(vec2f(f,0.4)));
        let a=2.4*f+age*7.92;
        let pos=vec3f(fxPolar(a)*(0.221+0.116*burst),0.028+0.581*age).xzy;
        if dot(pos-ro,rd)<block {rgb+=icy*fxStar(pos-ro,rd,0.00307)*sin(age*3.14)*(0.54+burst);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (stackRay(ro, normalize(rd + diagonal), time)
                + stackRay(ro, normalize(rd - diagonal), time));
}
