fn frogBody(p: vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let belly=(length((p-vec3f(0,-0.043,-0.018))/vec3f(0.151,0.114,0.134))-1.0)*0.114;
    let snout=(length((p-vec3f(0,0.031,0.037))/vec3f(0.198,0.092,0.139))-1.0)*0.092;
    let thigh=length(q-vec3f(0.151,-0.079,-0.068))-0.077;
    let foot=(length((q-vec3f(0.175,-0.137,0.004))/vec3f(0.067,0.024,0.093))-1.0)*0.024;
    let arm=fxRod(q,vec3f(0.139,-0.021,0.052),vec3f(0.094,-0.127,0.127))-0.026;
    let palm=length(q-vec3f(0.092,-0.133,0.141))-0.028;
    let brow=length(q-vec3f(0.111,0.101,0.059))-0.069;
    let eye=length(q-vec3f(0.111,0.112,0.095))-0.052;
    let digits=fxRod(vec3f(abs(q.x-0.092),q.yz),vec3f(0.0,-0.132,0.151),vec3f(0.026,-0.15,0.179))-0.009;
    let skin=min(min(min(belly,snout),min(thigh,foot)),min(min(min(arm,palm),digits),brow));
    var result=vec2f(skin,0);
    if eye<result.x {result=vec2f(eye,1);}
    return result;
}

fn frogForm(p: vec3f, grow: f32, lift: f32) -> vec2f {
    let size=0.032+0.968*grow;
    let q=(p-vec3f(0,-0.161*(1.0-size)+lift,0))/size;
    let frog=frogBody(q);
    let crownY=0.114+0.187*(1.0-grow)+lift*1.231;
    let c=p-vec3f(0,crownY,-0.012);
    let f=fxFold(c.xz,7.0);
    let band=max(abs(f.x-0.071-c.y*0.21)-0.006,max(-c.y,c.y+abs(f.y)*1.63-0.086));
    let point=length(vec3f(f.xy-vec2f(0.09,0),c.y-0.086))-0.008;
    let gem=length(vec3f(f.xy-vec2f(0.078,0),c.y-0.021))-0.009;
    var hit=vec2f(frog.x*size,frog.y);
    if min(band,point)<hit.x {hit=vec2f(min(band,point),2);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return hit;
}

fn toadRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.76*sin(1.47*t-2.71));
    let phase=fract(0.461*t-0.357);
    let grow=smoothstep(0.088,0.329,phase)*(1.0-smoothstep(0.829,0.977,phase));
    let lift=0.17*sin(3.14159*clamp((phase-0.391)/0.411,0.0,1.0));
    let cloud=exp(-132.0*(phase-0.239)*(phase-0.239))+exp(-245.0*(phase-0.912)*(phase-0.912));
    let o=ro0-vec3f(0,0.192,0);
    let ro=vec3f(turn*o.xz,o.y).xzy;
    let rd=vec3f(turn*rd0.xz,rd0.y).xzy;
    let lime=vec3f(0.43,1.12,0.081);
    var rgb=fxFloor(ro0,rd0,lime*(0.081+0.24*cloud),0.249);
    let range=boxRange(ro,rd,vec3f(-0.274,-0.188,-0.206),vec3f(0.274,0.499,0.211));
    var block=8.0;
    var d=range.x;
    for(var i=0;i<95;i++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let m=frogForm(p,grow,lift);
        if m.x<0.00043 {
            let e=vec2f(0.00052,0);
            let n=normalize(vec3f(frogForm(p+e.xyy,grow,lift).x,frogForm(p+e.yxy,grow,lift).x,frogForm(p+e.yyx,grow,lift).x)-m.x);
            let key=0.34+0.66*max(0.0,dot(n,normalize(vec3f(-0.51,0.71,0.59))));
            let size=0.032+0.968*grow;
            let q=(p-vec3f(0,-0.161*(1.0-size)+lift,0))/size;
            let ivory=smoothstep(-0.014,0.018,-q.y)*smoothstep(0.054,0.115,q.z);
            let skin=mix(vec3f(0.187,0.641,0.073),vec3f(0.914,0.889,0.416),ivory);
            rgb=skin*key*(0.83+0.26*noise3(q*165.0));
            if q.z>0.126 && abs(q.y-0.023-0.98*q.x*q.x)<0.0033 {rgb*=0.21;}
            if m.y==1.0 {
                rgb=vec3f(1.01,0.789,0.124)*key;
                if length(n.xy*vec2f(1.2,1.71))<0.79 && n.z>0.0 {rgb=vec3f(0.011,0.013,0.018);}
                rgb+=vec3f(1.01)*fxGlow(length(n-vec3f(-0.21,0.25,0.938)),0.101);
            }
            if m.y==2.0 {rgb=fxBrass(n,rd,vec3f(1.61,0.77,0.097));}
            if m.y==3.0 {rgb=fxBrass(n,rd,vec3f(1.28,0.063,0.167));}
            block=d;
            break;
        }
        d+=m.x*0.689;
    }
    let fog=fxBall(ro,rd,0.371);
    if fog.x<fog.y && cloud>0.002 {
        var haze=0.0;
        for(var k=0;k<33;k++){
            let depth=fog.x+0.023*f32(k);
            if depth>min(block,fog.y) {break;}
            let p=ro+rd*depth;
            let grain=fbm3(p*13.0+vec3f(0,-t*2.71,0));
            let fade=(1.0-smoothstep(0.196,0.367,length(p)))*smoothstep(-0.238,-0.144,p.y);
            haze+=fade*smoothstep(0.366,0.681,grain);
        }
        rgb=mix(rgb,lime*0.72,1.0-exp(-0.19*cloud*haze));
    }
    let charm=vec3f(0,-0.102,0);
    let shine=fxRay(charm-ro,rd);
    rgb+=lime*(fxGlow(shine,0.038)+fxStar(charm-ro,rd,0.012))*(1.0-grow);
    for(var i=0;i<33;i++){
        let f=f32(i);
        let age=fract(0.742*t+hash21(vec2f(f,11.3)));
        let u=fxPolar(f*2.4+age*2.7);
        let pos=vec3f(u*(0.169+0.158*age),-0.119+age*0.463).xzy;
        if dot(pos-ro,rd)<block {
            let hue=mix(lime,vec3f(1.29,0.72,0.079),0.59+0.39*sin(f));
            rgb+=hue*fxStar(pos-ro,rd,0.0028)*sin(3.14159*age)*(0.37+cloud+0.43*(1.0-grow));
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (toadRay(ro, normalize(rd + diagonal), time)
                + toadRay(ro, normalize(rd - diagonal), time));
}
