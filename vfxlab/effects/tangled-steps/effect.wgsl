fn stepOrigin(s: f32, t: f32) -> vec3f {
    let stride = sin(t*4.3)*s;
    let lift = max(0.0,stride);
    return vec3f(s*(0.122+0.025*abs(stride)),0.174+0.132*lift*lift,0.057*stride-0.042);
}

fn shoeDistance(p: vec3f, t: f32) -> vec2f {
    let side = select(-1.0,1.0,p.x>0.0);
    let a = p-stepOrigin(side,t);
    let b = vec3f(fxRotate(side*0.54)*a.xz,a.y).xzy;
    let q = vec3f(b.x,fxRotate(0.21*sin(4.3*t)*side)*b.yz);
    let z = clamp(q.z,0.0,0.276);
    let k = z/0.276;
    let sole = -0.069+0.135*k*k*k*k;
    let toe = length(vec3f(q.x,q.y-sole-0.023*(1.0-k),q.z-z))-0.082*(1.0-k*k)-0.004;
    let upper = length(q.xz)-0.078-0.042*max(q.y,0.0);
    let cavity = max(upper+0.009,0.101-q.y);
    let foot = max(max(min(toe,max(upper,max(-q.y-0.068,q.y-0.229))),sole-q.y),-cavity);
    var m = vec2f(foot,select(0.0,3.0,foot+cavity<0.0004));
    let rim = max(abs(upper)-0.009,abs(q.y-0.208)-0.030);
    if rim<m.x {m=vec2f(rim,1.0);}
    let heel = max(length(q.xz)-0.064,abs(q.y+0.08)-0.021);
    let base = min(max(toe-0.003,abs(q.y-sole+0.003)-0.012),heel);
    if base<m.x {m = vec2f(base,2.0);}
    let strap = max(upper-0.006,abs(q.y-0.046)-0.019);
    let buckle = fxBox(q-vec3f(0,0.046,0.084),vec3f(0.024,0.022,0.007));
    let tip = length(q-vec3f(0,0.066,0.277))-0.021;
    if min(buckle,tip)<m.x {m=vec2f(min(buckle,tip),1.0);}
    if strap<m.x {m=vec2f(strap,2.0);}
    return m;
}

fn ankleCord(k: f32, j: f32, time: f32) -> vec3f {
    let side = select(-1.0,1.0,cos(k)>0.0);
    let h = stepOrigin(side,time);
    let turn = sin(k*2.0+time*2.3+j)*0.019;
    let x = abs(cos(k));
    return vec3f((abs(h.x)+0.105)*cos(k),mix(0.278,h.y+0.109,x)+turn+0.034*j,0.117*sin(k)+h.z*x-0.02);
}

fn tangleRay(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    var rgb = fxFloor(ro,rd,vec3f(0.18,0.073,0.016),0.26);
    let range = boxRange(ro,rd,vec3f(-0.354,0.0,-0.224),vec3f(0.354,0.585,0.345));
    var depth = range.x;
    var covered = 8.0;
    for(var i=0;i<67;i++){
        if depth>range.y {break;}
        let p = ro+rd*depth;
        let sample = shoeDistance(p,t);
        if sample.x<0.00054 {
            covered = depth;
            let e = vec2f(0.00051,0);
            let n = normalize(vec3f(shoeDistance(p+e.xyy,t).x,shoeDistance(p+e.yxy,t).x,shoeDistance(p+e.yyx,t).x)-sample.x);
            let key = 0.47+0.53*max(0.0,dot(n,normalize(vec3f(-0.7,0.9,0.5))));
            let color = select(vec3f(0.041,0.361,0.37),vec3f(0.461,0.071,0.28),p.x>0.0);
            rgb = color*(0.78+0.33*noise3(p*180.0))*key+0.13*fxBrass(n,rd,color);
            if sample.y==1.0 {rgb=fxBrass(n,rd,vec3f(1.25,0.641,0.163))+vec3f(0.15,0.058,0.012)*key;}
            if sample.y==3.0 {rgb=vec3f(0.011,0.006,0.015);}
            if sample.y==2.0 {rgb=vec3f(0.13,0.059,0.024)*key;}
            break;
        }
        depth+=0.58*sample.x;
    }
    for(var i=0;i<3;i++){
        let j = f32(i);
        var prev = ankleCord(0.0,j,t);
        var radiance = 0.0;
        for(var k=1;k<=40;k++){
            let angle = f32(k)*fxTau/40.0;
            let cur = ankleCord(angle,j,t);
            let dist = fxTrail(ro,rd,prev,cur);
            if dist.z<covered {
                let flash = 1.0+0.38*cos(angle*3.0-7.0*t+j);
                radiance = max(radiance,fxGlow(dist.x,0.0032)*flash);
            }
            prev=cur;
        }
        rgb+=vec3f(1.41,0.61,0.078)*radiance;
    }
    let knot = ankleCord(1.5707963,1.0,t)+vec3f(0,0,0.036);
    for(var j=0;j<2;j++){
        let s = select(1.0,-1.0,j==0);
        var prev = knot;
        var light = 0.0;
        for(var k=1;k<=22;k++){
            let u = f32(k)/22.0;
            let a = u*fxTau;
            let cur = knot+vec3f(0.052*s*(1.0-cos(a)),0.045*sin(a)+0.103*u*(1.0-u),0.019*sin(a+4.3*t));
            let part = fxTrail(ro,rd,prev,cur);
            if part.z<covered {light = max(light,fxGlow(part.x,0.0026));}
            prev = cur;
        }
        rgb+=vec3f(1.4,0.73,0.19)*light;
    }
    if dot(knot-ro,rd)<covered {
        rgb+=vec3f(1.28,0.65,0.18)*fxStar(knot-ro,rd,0.008);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (tangleRay(ro, normalize(rd + diagonal), time)
                + tangleRay(ro, normalize(rd - diagonal), time));
}
