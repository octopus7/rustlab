fn bindWave(t: f32, k: f32, side: f32) -> vec2f {
    let phase = 18.0*k-4.8*t+side;
    return vec2f(side*(0.169+0.51*k+0.018*sin(phase)),0.028-0.55*k+0.047*sin(phase+0.86));
}

fn blindShape(p: vec3f, t: f32, lifted: f32) -> vec3f {
    let x = abs(p.x);
    let f = vec3f(p.x*(1.0-0.98*p.y),p.y,p.z);
    let head = vec3f(0.173,0.249,0.139);
    let base = (length(f/head)-1.0)*0.13;
    let eye = (length((vec3f(x,p.y,p.z)-vec3f(0.071,0.035,0.121))/vec3f(0.053,0.025,0.056))-1.0)*0.025;
    let nose = (length((p-vec3f(0,-0.015,0.126))/vec3f(0.025,0.062,0.031))-1.0)*0.025;
    let lips = length(vec3f(p.x*0.18,p.y+0.103-2.35*x*x,p.z-0.128))-0.007;
    var info = vec3f(max(min(base,nose),-min(eye,lips)),0,eye);
    let w = vec2f((length(p.xz/vec2f(0.187,0.161))-1.0)*0.16,p.y-0.034-lifted-p.x*0.081);
    let bind = max(abs(w.x)-0.005,abs(w.y)-0.056);
    if bind<info.x {info = vec3f(bind,1.0,w.y);}
    let k = clamp(-p.z-0.038,0.0,0.267);
    let side = select(-1.0,1.0,p.x>=0.0);
    let axis = bindWave(t,k,side)+vec2f(0,lifted);
    let ribbon = fxRotate(-side*(0.42+0.48*sin(k*16.0-t*3.3)))*(p.xy-axis);
    let edge = 0.224+abs(ribbon.y)*0.51;
    let tail = max(max(abs(ribbon.x)-0.004,abs(ribbon.y)-0.053),max(p.z+0.038,-p.z-0.038-edge));
    if tail<info.x {info = vec3f(tail*0.61,1.0,ribbon.y);}
    return info;
}

fn blindRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let lifted = 0.111*smoothstep(0.38,0.99,cos(t*2.1));
    let r = fxRotate(0.6*sin(t*1.17-1.72));
    let o = ro0-vec3f(0,0.328+0.018*sin(2.33*t),0.025);
    let ro = vec3f(r*o.xz,o.y).xzy;
    let rd = vec3f(r*rd0.xz,rd0.y).xzy;
    var rgb = fxFloor(ro0,rd0,vec3f(0.134,0.024,0.035),0.225);
    let seg = boxRange(ro,rd,vec3f(-0.38,-0.293,-0.345),vec3f(0.38,0.286,0.194));
    var d = seg.x;
    for(var j=0;j<99;j++){
        if d>seg.y {break;}
        let p = ro+rd*d;
        let hit = blindShape(p,t,lifted);
        if hit.x<0.00048 {
            let e = vec2f(0.00054,0);
            let n = normalize(vec3f(blindShape(p+e.xyy,t,lifted).x,blindShape(p+e.yxy,t,lifted).x,blindShape(p+e.yyx,t,lifted).x)-hit.x);
            let key = max(0.0,dot(n,normalize(vec3f(-0.7,0.9,0.7))));
            let facing = clamp(-dot(n,rd),0.0,1.0);
            let gild = fxBrass(n,rd,vec3f(1.37,0.72,0.18));
            if hit.y<0.5 {
                let glaze = vec3f(0.69,0.57,0.51)*(0.174+0.79*key)+vec3f(0.265,0.283,0.33)*pow(1.0-facing,2.6);
                rgb = glaze+0.115*gild+vec3f(0.072,0.031,0.028);
                if hit.z<0.00075 {rgb = vec3f(0.019,0.019,0.035)+vec3f(0.39,1.17,1.63)*fxGlow(abs(p.x)-0.07,0.006);}
                let tear = abs(abs(p.x)-0.077-0.23*(p.y+0.048));
                if p.z>0.024 && p.y<0.005 && p.y> -0.102 && tear<0.0035 {rgb = gild;}
                if p.z>0.025 && p.y>0.133 && abs(0.57*abs(p.x)+0.25*abs(p.y-0.174)-0.012)<0.0022 {rgb = gild;}
            } else {
                let hem = abs(abs(hit.z)-0.042);
                let pattern = 0.11*sin(hit.z*284.0+2.2*sin(18.0*p.x+15.0*p.z-4.6*t));
                rgb = vec3f(0.93,0.018,0.057)*(0.33+key*0.67+pattern)+vec3f(0.25,0.041,0.011)*(1.0-facing);
                if p.z>0.12 {
                    let crest = abs(abs(p.x)*0.58+abs(hit.z)-0.026);
                    let shine = sin(4.8*t-18.0*p.x)*0.5+0.5;
                    rgb += vec3f(1.19,0.46,0.07)*(fxGlow(crest,0.0021)+fxGlow(length(vec2f(p.x*0.65,hit.z)),0.006))*(1.7+shine);
                }
                if hem<0.0029 || abs(hem-0.007)<0.0012 {rgb = gild+vec3f(0.56,0.17,0.032);}
            }
            break;
        }
        d+=hit.x*0.83;
    }
    for(var i=0;i<28;i++){
        let f = f32(i);
        let s = select(-1.0,1.0,i%2==0);
        let age = fract(t*0.66+f*0.618);
        let k = 0.018+age*0.246;
        let pos = vec3f(bindWave(t,k,s)+vec2f(age*0.038*s,0.072*cos(f*4.8)+lifted),-k+0.064*cos(f*4.1));
        let delta = pos-ro;
        if dot(delta,rd)<d || d>seg.y {
            rgb += vec3f(1.4,0.51,0.11)*fxStar(delta,rd,0.0019)*sin(3.14*age);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (blindRay(ro, normalize(rd + diagonal), time)
                + blindRay(ro, normalize(rd - diagonal), time));
}
