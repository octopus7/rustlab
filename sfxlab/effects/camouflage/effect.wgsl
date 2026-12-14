fn woodTone(p: vec3f) -> vec3f {
    let q = vec3f(p.x*6.0,p.y*61.0,p.z*55.0);
    let bark = fbm3(q);
    let fleck = 0.5+0.5*sin(2.1*q.y+21.0*bark);
    return mix(vec3f(0.148,0.063,0.021),vec3f(0.674,0.391,0.137),0.64*bark+0.36*fleck);
}

fn mimic(p: vec3f, t: f32) -> vec2f {
    let breath = 0.004*sin(t*4.6);
    let body = (length((p-vec3f(0.018,0.043,0))/vec3f(0.176,0.116+breath,0.084))-1.0)*0.084;
    let h = p-vec3f(0.191,0.072+breath,0);
    let head = (length(h/vec3f(0.108,0.092,0.093))-1.0)*0.091;
    let casque = max(max(abs(h.z)*1.5+h.y-0.129,-0.66*h.x+h.y-0.148),abs(h.x+0.021)*0.91+h.y-0.134);
    let crest = max(max(casque,-h.y+0.034),max(abs(h.x+0.024)-0.081,abs(h.z)-0.044));
    let eye = length(vec3f(h.x-0.045,h.y-0.026,abs(h.z)-0.073))-0.043;
    let jaw = (length((h-vec3f(0.049,-0.034,0))/vec3f(0.081,0.039,0.069))-1.0)*0.039;
    var hit = vec2f(min(min(body,head),min(jaw,crest)),0);
    if eye<hit.x {hit=vec2f(eye,1);}
    let q = vec3f(abs(p.x-0.018),p.y,abs(p.z));
    let elbow = vec3f(0.138,-0.023,0.079);
    let arm = fxRod(q,vec3f(0.081,0.048,0.039),elbow)-0.027;
    let wrist = fxRod(q,elbow,vec3f(0.084,-0.084,0.031))-0.021;
    let toe = length(q-vec3f(0.085,-0.088,0.019))-0.029;
    let foot = min(arm,min(wrist,toe));
    if foot<hit.x {hit=vec2f(foot,0);}
    let stem = fxRod(p,vec3f(-0.14,-0.113,0),vec3f(0.338,-0.113,0))-0.034;
    if stem<hit.x {hit=vec2f(stem,2);}
    let tail = p-vec3f(-0.212,-0.067,0);
    let angle = atan2(tail.y,tail.x);
    let wave = 0.49*sin(t*2.92);
    for(var k=0;k<3;k++) {
        let guess = angle+f32(k)*fxTau;
        let a = clamp(guess,0.86,10.0+wave);
        let rad = 0.143-0.0129*a;
        let pos = vec3f(rad*fxPolar(a),0.013*sin(a+t));
        let strand = length(tail-pos)-(0.037-0.0029*a);
        if strand<hit.x {hit=vec2f(strand,0);}
    }
    return hit;
}

fn mimicRay(ro0: vec3f, rd0: vec3f,t: f32) -> vec3f {
    let turn = fxRotate(0.48*sin(1.3*t-2.13));
    let o = ro0-vec3f(0,0.334,0);
    let ro = vec3f(turn*o.xz,o.y).xzy;
    let rd = vec3f(turn*rd0.xz,rd0.y).xzy;
    var rgb = fxFloor(ro0,rd0,vec3f(0.057,0.121,0.031),0.23);
    let span = boxRange(ro,rd,vec3f(-0.38,-0.212,-0.16),vec3f(0.38,0.239,0.16));
    var d = span.x;
    for(var i=0;i<94;i++) {
        if d>span.y {break;}
        let p = ro+rd*d;
        let obj = mimic(p,t);
        if obj.x<0.00041 {
            let e = vec2f(0.00051,0);
            let n = normalize(vec3f(mimic(p+e.xyy,t).x,mimic(p+e.yxy,t).x,mimic(p+e.yyx,t).x)-obj.x);
            let light = 0.31+0.69*max(0.0,dot(n,normalize(vec3f(-0.36,0.77,0.58))));
            let bark = woodTone(p)*light;
            let wave = p.x-0.38*cos(1.84*t-2.13);
            let bands = smoothstep(-0.46,0.61,cos(p.x*77.0+2.24*sin(p.y*14.0)));
            let skin = mix(vec3f(0.06,0.45,0.23),vec3f(0.39,0.97,0.13),bands);
            rgb = mix(skin*(0.86+0.24*noise3(p*270.0))*light,bark,smoothstep(-0.061,0.066,wave));
            rgb+=vec3f(0.22,1.02,0.67)*fxGlow(wave,0.0085);
            let smile = p.y-0.037-0.004*sin(t*4.6)+0.095*(p.x-0.249);
            if obj.y==0.0 && p.x>0.201 && abs(smile)<0.0027 {rgb*=0.21;}
            if obj.y==2.0 {rgb=bark;}
            if obj.y==1.0 {
                let sight = normalize(vec3f(0.48+0.42*sin(t*3.4),0.19*cos(2.11*t),sign(p.z)));
                let r = dot(n,sight);
                rgb = mix(vec3f(1.14,0.57,0.075)*light,vec3f(0.017,0.011,0.029),smoothstep(0.824,0.85,r));
                rgb+=vec3f(1.06)*fxGlow(length(n-sight-vec3f(-0.11,0.23,0)),0.11);
            }
            break;
        }
        d+=obj.x*0.69;
    }
    for(var j=0;j<24;j++){
        let f = f32(j);
        let life = fract(hash21(vec2f(f,5.0))+0.83*t);
        let ring = fxPolar(f*2.4+life*3.9);
        let x = 0.38*cos((t-0.47*life)*1.84-2.13);
        let pos = vec3f(x,ring*(0.124+life*0.04))+vec3f(0,life*0.074,0);
        let fade = 1.0-smoothstep(0.288,0.38,abs(x));
        if dot(pos-ro,rd)<d || d>span.y {
            rgb+=vec3f(0.23,1.33,0.49)*fxStar(pos-ro,rd,0.0024)*sin(3.14*life)*fade;
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (mimicRay(ro, normalize(rd + diagonal), time)
                + mimicRay(ro, normalize(rd - diagonal), time));
}
