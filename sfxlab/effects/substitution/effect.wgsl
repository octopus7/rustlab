fn subLog(p: vec3f) -> vec2f {
    let r = length(p.xz);
    let bark = max(r-0.103,abs(p.y)-0.238);
    let coil = round((p.y-0.013*atan2(p.z,p.x)/fxTau)/0.013);
    let y = p.y-0.013*atan2(p.z,p.x)/fxTau-0.013*coil;
    let rope = max(length(vec2f(r-0.107,y))-0.0074,abs(abs(p.y)-0.073)-0.031);
    let paper = fxBox(p-vec3f(0,0.026,0.116),vec3f(0.047,0.123,0.002));
    var d = vec2f(bark,0);
    if rope<d.x {d=vec2f(rope,1);}
    if paper<d.x {d=vec2f(paper,2);}
    return d;
}

fn subRay(ro0: vec3f, rd0: vec3f,t: f32) -> vec3f {
    let phase = fract(t*0.471+0.352);
    let spray = exp(-phase*phase*7.4)+smoothstep(0.928,1.0,phase);
    let angle = 0.28+0.19*sin(2.4*t)+fxTau*phase*phase;
    let spin = fxRotate(angle);
    let turn = fxRotate(0.69*sin(2.71*t-5.83));
    let o = ro0-vec3f(0,0.28+0.099*sin(3.14159*phase),0);
    let view = vec3f(turn*o.xz,o.y).xzy;
    let axis = vec3f(turn*rd0.xz,rd0.y).xzy;
    let ro = vec3f(spin*view.xy,view.z);
    let rd = vec3f(spin*axis.xy,axis.z);
    var rgb = fxFloor(ro0,rd0,vec3f(0.053,0.158,0.11)*(0.6+spray),0.29);
    let span = fxBall(ro,rd,0.275);
    var d = span.x;
    var block = 8.0;
    for(var i=0;i<65;i++){
        if d>span.y {break;}
        let p = ro+rd*d;
        let obj = subLog(p);
        if obj.x<0.00043 {
            let e = vec2f(0.00048,0);
            let n = normalize(vec3f(subLog(p+e.xyy).x,subLog(p+e.yxy).x,subLog(p+e.yyx).x)-obj.x);
            let key = 0.31+0.69*max(0.0,dot(n,normalize(vec3f(-0.34,0.87,0.57))));
            let grain = fbm3(p*vec3f(91.0,7.1,91.0));
            rgb=mix(vec3f(0.102,0.037,0.012),vec3f(0.481,0.186,0.067),grain)*key;
            if abs(p.y)>0.237 {
                rgb=vec3f(0.963,0.618,0.211)*key*(0.84+0.16*sin(479.0*length(p.xz)+6.0*grain));
            }
            if obj.y==1.0 {rgb=vec3f(0.782,0.421,0.128)*key*(0.87+0.13*sin(86.0*atan2(p.z,p.x)+394.0*p.y));}
            if obj.y==2.0 {
                let q = p.xy-vec2f(0,0.026);
                let frame = min(abs(abs(q.x)-0.039),abs(abs(q.y)-0.113));
                let mark = abs(abs(q.x)+0.51*abs(q.y)-0.029);
                let keyline = max(abs(q.x),abs(q.y)-0.092);
                let ink = min(mark,min(keyline,frame));
                rgb = vec3f(1.02,0.77,0.453)*key;
                if ink<0.0035 {rgb=vec3f(0.862,0.046,0.012);}
                rgb+=vec3f(0.87,0.131,0.023)*fxGlow(ink,0.004)*spray;
            }
            block=d;
            break;
        }
        d+=obj.x*0.81;
    }
    for(var j=0;j<29;j++){
        let f = f32(j);
        let age = fract(phase+hash21(vec2f(f,9.0)));
        let a = f*2.4+age*4.75;
        let pos = vec3f(fxPolar(a)*(0.176+0.17*age),0.253-0.54*age).xzy;
        let side = normalize(vec3f(-sin(a),0.64*sin(8.0*age+f),cos(a)));
        let n = normalize(cross(side,vec3f(0.42*cos(f+7.0*age),1,0.42*sin(f+6.9*age))));
        let up = cross(n,side);
        let b = fxPlane(o-pos,rd0,n,0.0);
        if b>0.0 && b<block {
            let q = o+rd0*b-pos;
            let x = dot(q,side);
            let y = dot(q,up);
            let k = sin(age*3.14159);
            if abs(y)<0.021*(k-x*x/0.0019) {
                rgb = mix(vec3f(0.16,0.64,0.133),vec3f(0.71,0.82,0.149),0.43+0.41*sin(f*2.7))*(0.76+0.57*abs(n.y)+0.25*sin(9.0*f))+vec3f(0.61,0.56,0.18)*exp(-abs(y)*977.0);
                block=b;
            }
        }
    }
    let fog = fxBall(o,rd0,0.43);
    var haze = 0.0;
    if fog.x<fog.y && spray>0.008 {
        for(var j=0;j<34;j++){
            let depth = fog.x+0.025*f32(j);
            if depth>min(fog.y,block) {break;}
            let p = o+rd0*depth;
            let cloud = fbm3(13.0*p+vec3f(0,-phase*4.7,phase*3.1));
            let r = length(p)-(0.114+0.39*phase*(1.0-smoothstep(0.828,0.991,phase)));
            let fade = 1.0-smoothstep(0.295,0.428,length(p));
            haze+=exp(-r*r*75.0)*smoothstep(0.386,0.76,cloud)*spray*0.315*fade;
        }
    }
    let flare = exp(-1021.0*pow(min(phase,1.0-phase),2.0));
    let flash = vec3f(0.69,1.16,0.911)*fxStar(-o,rd0,0.034)*flare;
    return flash+mix(rgb,vec3f(0.433,0.847,0.731),1.0-exp(-haze));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (subRay(ro, normalize(rd + diagonal), time)
                + subRay(ro, normalize(rd - diagonal), time));
}
