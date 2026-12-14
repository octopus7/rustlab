fn sealTension(t: f32) -> f32 {
    return 0.5+0.5*cos(3.8*t);
}

fn closedTome(p: vec3f, t: f32) -> vec2f {
    let tension = sealTension(t);
    let gap = 0.057+0.018*tension+0.014*p.x*tension;
    let pages = fxBox(p,vec3f(0.169,0.218,gap))-0.003;
    let cover = fxBox(vec3f(p.xy,abs(p.z)-gap-0.011),vec3f(0.181,0.23,0.009))-0.003;
    let spine = max(length(vec2f(p.x+0.171,p.z*0.76))-0.061,abs(p.y)-0.234);
    var res = vec2f(pages,0);
    if min(cover,spine)<res.x {res=vec2f(min(cover,spine),1);}
    let shoulders = max(abs(p.x)-0.186,abs(p.y)-0.234);
    let corner = max(max(shoulders,0.354-abs(p.x)-abs(p.y)),abs(p.z)-gap-0.024)-0.003;
    let stud = length(abs(p)-vec3f(0.169,0.214,gap+0.027))-0.007;
    let ring = max(max(abs(abs(p.y)-0.169)-0.013,spine-0.009),p.x+0.168);
    let trim = min(stud,min(corner,ring));
    if trim<res.x {res=vec2f(trim,2);}
    let bandWidth = abs(abs(p.x)-0.58*abs(p.y));
    let band = max(bandWidth-0.026,fxBox(p,vec3f(0.187,0.236,gap+0.029)));
    if band<res.x {res=vec2f(band,3);}
    let stamp = p-vec3f(0,0,gap+0.041+0.035*tension);
    let a = atan2(stamp.y,stamp.x);
    let radial = length(stamp.xy);
    let wax = max(radial-0.082-0.004*cos(11.0*a)-0.003*sin(7.0*a),abs(stamp.z)-0.012)-0.004;
    let ridge = length(vec2f(radial-0.06,stamp.z-0.014))-0.007;
    if min(wax,ridge)<res.x {res=vec2f(min(wax,ridge),4);}
    return res;
}

fn sealRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let r = fxRotate(0.71*sin(1.11*t-2.55));
    let tilt = fxRotate(0.153+0.14*sin(2.11*t));
    let o = ro0-vec3f(0,0.329+0.019*sin(3.2*t),0);
    let local = vec3f(r*o.xz,o.y).xzy;
    let gaze = vec3f(r*rd0.xz,rd0.y).xzy;
    let ro = vec3f(tilt*local.xy,local.z);
    let rd = vec3f(tilt*gaze.xy,gaze.z);
    var rgb = fxFloor(ro0,rd0,vec3f(0.16,0.043,0.023),0.276);
    let span = boxRange(ro,rd,vec3f(-0.255,-0.249,-0.113),vec3f(0.209,0.249,0.194));
    var d = span.x;
    var block = 8.0;
    let wax = vec3f(1.16,0.041,0.013);
    let tension = sealTension(t);
    for(var i=0;i<86;i++){
        if d>span.y {break;}
        let p = ro+rd*d;
        let obj = closedTome(p,t);
        if obj.x<0.00046 {
            block=d;
            let e = vec2f(0.00052,0);
            let n = normalize(vec3f(closedTome(p+e.xyy,t).x,closedTome(p+e.yxy,t).x,closedTome(p+e.yyx,t).x)-obj.x);
            let light = 0.37+0.63*max(0.0,dot(n,normalize(vec3f(-0.41,0.77,0.67))));
            let gold = fxBrass(n,rd,vec3f(1.27,0.67,0.137));
            let margin = min(abs(abs(p.x)-0.161),abs(abs(p.y)-0.208));
            rgb=vec3f(0.73,0.566,0.401)*light*(0.69+0.31*sin(p.z*1550.0));
            if obj.y==1.0 {
                rgb=vec3f(0.133,0.062,0.161)*light*(0.69+0.61*noise3(p*182.0));
                if margin<0.002 && abs(p.x)<0.163 && abs(p.y)<0.21 {rgb=gold+vec3f(0.23,0.083,0.015);}
                let loopArc = abs(length(p.xy)-0.126);
                let sigil = fxFold(p.xy,16.0);
                let shield = abs(abs(sigil.x-0.127)+abs(sigil.y)*1.26-0.013);
                rgb+=vec3f(0.72,0.36,0.105)*(0.36+0.49*tension)*(fxGlow(loopArc,0.00146)+fxGlow(shield,0.0018));
            } else if obj.y==2.0 {
                rgb=gold+vec3f(0.16,0.054,0.019);
            } else if obj.y==3.0 {
                let edge = abs(abs(abs(p.x)-0.58*abs(p.y))-0.019);
                rgb=wax*light*0.49+vec3f(1.16,0.461,0.073)*fxGlow(edge,0.0014);
            } else if obj.y==4.0 {
                rgb=wax*light*0.66+0.32*fxBrass(n,rd,wax);
                let a = abs(abs(p.x)*1.58+abs(p.y)-0.044)*0.58;
                let glyph = min(a,max(abs(p.x),abs(p.y)-0.028));
                rgb+=vec3f(1.45,0.69,0.19)*fxGlow(glyph,0.0024)*(1.96-tension);
            }
            break;
        }
        d+=obj.x*0.69;
    }
    for(var k=0;k<27;k++){
        let f = f32(k);
        let q = fract(hash21(vec2f(f,76.0))+0.72*t);
        let angle = f*2.4+2.13*q;
        let r0 = mix(0.343,0.059,q);
        let point = vec3f(fxPolar(angle)*r0,0.12+0.061*sin(angle*4.0));
        if dot(point-ro,rd)<block {
            rgb+=vec3f(1.38,0.421,0.063)*fxStar(point-ro,rd,0.0029)*sin(q*3.14)*(1.4-tension);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (sealRay(ro, normalize(rd + diagonal), time)
                + sealRay(ro, normalize(rd - diagonal), time));
}
