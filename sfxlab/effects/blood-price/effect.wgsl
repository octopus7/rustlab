fn priceGem(p: vec3f, t: f32) -> vec2f {
    let fold = fxFold(p.xz,8.0);
    let r = fold.x;
    let lower = (r-0.747*p.y-0.136)*0.793;
    let crown = (r+0.79*p.y-0.179)*0.78;
    let gap = abs(p.x+0.175*p.y+0.024*sin(37.0*p.y)+0.12*p.z);
    let pulse = 0.5+0.5*sin(3.7*t);
    let gem = max(max(max(lower,crown),r-0.151),p.y-0.123);
    return vec2f(max(gem,0.003+0.011*pulse-gap),gap);
}

fn pricePlate(p: vec3f) -> vec2f {
    let radial = length(p.xz);
    let bowl = max(abs(p.y-0.029-0.604*radial*radial)-0.007,radial-0.287);
    let rim = length(vec2f(radial-0.287,p.y-0.079))-0.01;
    let foot = max(abs(radial-0.148)-0.009,abs(p.y-0.021)-0.021);
    let liquid = max(radial-0.237,abs(p.y-0.067)-0.006);
    var hit = vec2f(min(min(bowl,foot),rim),1.0);
    if liquid<hit.x {hit=vec2f(liquid,2.0);}
    return hit;
}

fn priceForm(p: vec3f,t: f32) -> vec3f {
    let g = priceGem(p-vec3f(0,0.482+0.022*sin(t*3.7),0),t);
    let dish = pricePlate(p);
    if g.x<dish.x {return vec3f(g.x,0,g.y);}
    return vec3f(dish,0);
}

fn priceRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let spin = fxRotate(t*0.82-1.23);
    let ro = vec3f(spin*ro0.xz,ro0.y).xzy;
    let rd = vec3f(spin*rd0.xz,rd0.y).xzy;
    let red = vec3f(1.19,0.041,0.109);
    var rgb = fxFloor(ro,rd,red*0.114,0.246);
    let span = boxRange(ro,rd,vec3f(-0.303,0,-0.303),vec3f(0.303,0.657,0.303));
    let phase = fract(t*1.28);
    var d = span.x;
    var opaque = 8.0;
    for(var i=0;i<100;i++){
        if d>span.y {break;}
        let p = ro+rd*d;
        let obj = priceForm(p,t);
        if obj.x<0.00049 {
            opaque = d;
            let e = vec2f(0.00052,0);
            let n = normalize(vec3f(priceForm(p+e.xyy,t).x,priceForm(p+e.yxy,t).x,priceForm(p+e.yyx,t).x)-obj.x);
            let gold = fxBrass(n,rd,vec3f(1.04,0.578,0.156));
            if obj.y==0.0 {
                let light = refract(rd,n,0.58);
                let optic = fxFold(p.xz+light.xz*0.161,9.0);
                let facet = 0.47+0.44*sin(3.0*optic.z+0.3*sin(3.7*t));
                let internal = fxGlow(optic.y,0.0043);
                rgb = fxBrass(n,rd,vec3f(0.472,0.012,0.087))+red*(0.218*facet+0.419*internal);
                rgb+=vec3f(1.57,0.471,0.397)*fxGlow(obj.z,0.0083)*(1.11+0.55*sin(3.7*t));
            } else if obj.y==1.0 {
                let seal = fxFold(p.xz,24.0);
                let engrave = abs(abs(seal.x-0.263)+abs(seal.y)*0.56-0.012);
                rgb=gold*(1.0-0.59*fxGlow(engrave,0.0022));
                rgb+=vec3f(0.69,0.21,0.038)*fxGlow(length(seal.xy-vec2f(0.263,0)),0.0034);
            } else {
                let r = length(p.xz);
                let wave = r-phase*0.26;
                let normal = normalize(n+vec3f(p.xz*fxGlow(wave,0.013),0.0).xzy*7.0);
                rgb=fxBrass(normal,rd,vec3f(0.448,0.006,0.052))*0.57+red*(0.079+0.47*fxGlow(wave,0.004)*(1.0-phase));
            }
            break;
        }
        d+=obj.x*0.59;
    }
    let height = 0.309+0.022*sin(t*3.7);
    let drop = vec3f(0,height-(height-0.081)*phase*phase,0);
    let bead = fxBall(ro-drop,rd,0.018+0.005*phase);
    if bead.x<bead.y && bead.x<opaque {
        let n = normalize(ro+rd*bead.x-drop);
        rgb=fxBrass(n,rd,vec3f(0.83,0.023,0.059))+red*0.31;
    }
    rgb+=red*fxGlow(fxRay(drop-ro,rd),0.022)*0.35;
    for(var j=0;j<12;j++){
        let a = f32(j)*2.4;
        let v = min(1.0,phase*1.98);
        let point = vec3f(fxPolar(a)*(0.033+v*0.113),0.083+(0.24+0.098*sin(a*4.0))*v*(1.0-v)).xzy;
        if dot(point-ro,rd)<opaque {
            rgb+=vec3f(1.84,0.087,0.171)*fxStar(point-ro,rd,0.0039)*sin(3.14159*v);
        }
    }
    for(var j=0;j<21;j++){
        let f = f32(j);
        let life = fract(f*0.618+0.61*t);
        let a = f*2.4-4.9*life;
        let pos = vec3f(fxPolar(a)*(0.1+0.149*sin(3.14159*life)),0.177+life*0.472).xzy;
        if dot(pos-ro,rd)<opaque {
            rgb+=vec3f(1.22,0.169,0.182)*fxStar(pos-ro,rd,0.00273)*sin(3.14159*life);
        }
    }
    let shine = vec3f(0.151,0.507+0.022*sin(t*3.7),0);
    if dot(shine-ro,rd)<opaque+0.013 {
        rgb+=vec3f(1.07,0.64,0.35)*fxStar(shine-ro,rd,0.0087);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (priceRay(ro, normalize(rd + diagonal), time)
                + priceRay(ro, normalize(rd - diagonal), time));
}
