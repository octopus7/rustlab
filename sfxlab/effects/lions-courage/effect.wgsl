fn lionHead(p: vec3f, roar: f32) -> vec2f {
    let x = abs(p.x);
    let q = vec3f(x,p.y,p.z);
    let fan = fxFold(p.xy,15.0);
    let r = fan.x;
    let phase = cos(fan.z*2.0);
    let mane = max(abs(p.z+0.033)-0.064+abs(fan.y)*0.53+max(0.0,r-0.169)*0.36,abs(fan.y)*0.96+r*0.41-0.112-0.011*roar-0.008*phase);
    let base = max(length(p.xy)-0.187,abs(p.z+0.039)-0.061);
    var m = vec2f(min(mane,base),0.0);
    let face = (length((p-vec3f(0,0.041,0.025))/vec3f(0.142,0.123,0.107))-1.0)*0.107;
    let cheeks = length(q-vec3f(0.047,-0.028,0.125))-0.057;
    let ears = length(q-vec3f(0.123,0.131,0.033))-0.047;
    let snout = min(face,min(cheeks,ears));
    if snout<m.x {m=vec2f(snout,1);}
    let nose = max(max(abs(p.z-0.174)-0.015,abs(p.y+0.004)-0.021),0.82*x-0.57*p.y-0.024);
    let socket = length(q-vec3f(0.067,0.065,0.118))-0.023;
    let brow = fxRod(q,vec3f(0.025,0.081,0.122),vec3f(0.11,0.104,0.092))-0.012;
    if nose<m.x {m=vec2f(nose,2);}
    if socket<m.x {m=vec2f(socket,3);}
    if brow<m.x {m=vec2f(brow,0);}
    let jaw = (length((p-vec3f(0,-0.092-roar*0.056,0.112))/vec3f(0.077,0.037,0.048))-1.0)*0.037;
    let mouth = (length((p-vec3f(0,-0.074-roar*0.028,0.096))/vec3f(0.071,0.054+0.034*roar,0.042))-1.0)*0.042;
    if jaw<m.x {m=vec2f(jaw,1.0);}
    if mouth<m.x {m=vec2f(mouth,2.0);}
    let fang = max(max(length(vec2f(x-0.057,p.z-0.146))-0.25*(p.y+0.119),-0.119-p.y),p.y+0.054);
    if fang<m.x {m=vec2f(fang,4.0);}
    return m;
}

fn valorRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let cycle = fract(0.677*t-0.126);
    let roar = exp(-39.0*(cycle-0.27)*(cycle-0.27));
    let turn = fxRotate(0.57*sin(1.27*t-2.78));
    let o = ro0-vec3f(0,0.338+0.017*roar,0);
    let ro = vec3f(turn*o.xz,o.y).xzy;
    let rd = vec3f(turn*rd0.xz,rd0.y).xzy;
    let gold = vec3f(1.22,0.643,0.106);
    var rgb = fxFloor(ro0,rd0,gold*(0.087+0.151*roar),0.29);
    let span = fxBall(ro,rd,0.352);
    var d = span.x;
    var block = 8.0;
    for(var i=0;i<87;i++){
        if d>span.y {break;}
        let p = ro+rd*d;
        let obj = lionHead(p,roar);
        if obj.x<0.00047 {
            let e = vec2f(0.00058,0);
            let n = normalize(vec3f(lionHead(p+e.xyy,roar).x,lionHead(p+e.yxy,roar).x,lionHead(p+e.yyx,roar).x)-obj.x);
            let light = 0.44+0.56*max(0.0,dot(n,normalize(vec3f(-0.43,0.71,0.63))));
            let gild = fxBrass(n,rd,gold);
            rgb = gild*0.64+vec3f(0.527,0.117,0.033)*light;
            if obj.y==0.0 && p.z < -0.091 {
                let spoke = fxFold(p.xy,15.0);
                let jewel = abs(abs(spoke.x-0.115)+1.61*abs(spoke.y)-0.026);
                let arc = abs(length(p.xy)-0.156);
                rgb+=gold*fxGlow(min(jewel,arc),0.0019);
            }
            if obj.y==1.0 {
                rgb=gold*light+gild*0.22;
                if p.z>0.16 && abs(p.x)>0.035 {
                    let spot = min(length(vec2f(abs(p.x)-0.055,p.y+0.041)),length(vec2f(abs(p.x)-0.072,p.y+0.029)));
                    rgb*=0.43+0.57*smoothstep(0.002,0.005,spot);
                }
            }
            if obj.y==2.0 {rgb=vec3f(0.119,0.042,0.027)*light;}
            if obj.y==3.0 {
                let pupil = length(vec2f((abs(p.x)-0.067)*1.6,p.y-0.065));
                rgb=vec3f(1.31,0.68,0.088)*(0.69+roar*1.28)*smoothstep(0.007,0.012,pupil);
            }
            if obj.y==4.0 {rgb=vec3f(1.17,0.89,0.646)*light;}
            block=d;
            break;
        }
        d+=obj.x*0.72;
    }
    for(var j=0;j<30;j++){
        let f = f32(j);
        let a = f*fxTau/30.0;
        let x = fxPolar(a);
        let h = 0.289+0.066*roar+0.023*cos(a*15.0);
        let line = fxTrail(ro,rd,vec3f(x*0.187,-0.07),vec3f(x*h,-0.142));
        if line.z<block {rgb+=gold*fxGlow(line.x,0.0039)*(1.0-line.y)*(0.6+1.6*roar);}
    }
    let age = clamp((cycle-0.13)*1.94,0.0,1.0);
    let ring = fxPlane(ro,rd,vec3f(0,0,1),0.157+age*0.212);
    if ring>0.0 && ring<block {
        let q = ro+rd*ring;
        let shock = length(q.xy+vec2f(0,0.092))-(0.029+age*0.213);
        rgb+=gold*fxGlow(shock,0.003)*sin(age*3.14159)*0.69;
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (valorRay(ro, normalize(rd + diagonal), time)
                + valorRay(ro, normalize(rd - diagonal), time));
}
