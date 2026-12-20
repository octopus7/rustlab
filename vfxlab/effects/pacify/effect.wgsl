fn calmForm(p: vec3f, peace: f32) -> vec2f {
    let grow = 1.0-peace;
    let body = length(p)-0.137-0.027*grow;
    let f = fxFold(p.xy,11.0);
    let tip = 0.108+0.176*grow;
    let thorn = max(length(vec2f(f.y,p.z))-0.454*(tip-f.x),0.129-f.x);
    let s = fxFold(p.xz,7.0);
    let horn = max(length(vec2f(s.y,p.y-0.061))-0.47*(tip*0.83-s.x),0.104-s.x);
    let spikes = min(thorn,select(horn,1.0,s.z>=1.0 && s.z<=3.0));
    return vec2f(min(body,spikes),select(0.0,1.0,spikes<body));
}

fn calmRay(ro0: vec3f, rd0: vec3f,t: f32) -> vec3f {
    let peace = smoothstep(-0.77,0.64,-cos(1.99*t));
    let flutter = sin(7.1*t);
    let turn = fxRotate(0.48*sin(1.23*t-2.09));
    let o = ro0-vec3f(0,0.287+0.057*peace+0.019*flutter,0);
    let ro = vec3f(turn*o.xz,o.y).xzy;
    let rd = vec3f(turn*rd0.xz,rd0.y).xzy;
    let warm = vec3f(0.982,0.068,0.067);
    let cool = vec3f(0.338,0.75,0.964);
    let hue = mix(warm,cool,peace);
    var rgb = fxFloor(ro0,rd0,hue*0.145,0.266);
    var block = 8.0;
    let span = fxBall(ro,rd,0.291);
    var d = span.x;
    for(var k=0;k<78;k++){
        if d>span.y {break;}
        let p = ro+rd*d;
        let m = calmForm(p,peace);
        if m.x<0.00049 {
            block=d;
            let e = vec2f(0.00057,0);
            let n = normalize(vec3f(calmForm(p+e.xyy,peace).x,calmForm(p+e.yxy,peace).x,calmForm(p+e.yyx,peace).x)-m.x);
            let key = 0.32+0.63*max(0.0,dot(n,normalize(vec3f(-0.44,0.77,0.67))));
            rgb = hue*key+0.16*fxBrass(n,rd,hue);
            rgb+=vec3f(0.29,0.37,0.31)*pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.4)*peace;
            if m.y>0.5 {rgb*=0.25+0.55*smoothstep(0.141,0.26,length(p));}
            if p.z>0.048 {
                let x = abs(p.x);
                let eye = p.y-0.022-0.57*(x-0.055)*(1.0-peace)+peace*15.0*(x-0.055)*(x-0.055);
                let mouth = p.y+0.040+(1.0-2.0*peace)*16.0*x*x;
                if abs(x-0.055)<0.026 && abs(eye)<0.005+0.009*(1.0-peace) {
                    rgb=mix(vec3f(1.9,0.835,0.072),vec3f(0.047,0.123,0.151),peace);
                }
                if x<0.039 && abs(mouth)<0.0045 {rgb*=0.11;}
                rgb+=vec3f(0.43,0.142,0.06)*fxGlow(length(vec2f(x-0.082,p.y+0.02)),0.019)*peace;
            }
            break;
        }
        d+=m.x*0.75;
    }
    for(var i=0;i<10;i++){
        let f = f32(i%5);
        let sign = select(-1.0,1.0,i>4);
        let angle = 0.58+0.29*flutter-0.216*f;
        let x = vec3f(sign*cos(angle),sin(angle),0);
        let y = vec3f(-sign*sin(angle),cos(angle),0);
        let root = vec3f(sign*0.11,0.003,-0.03+0.007*f);
        let length0 = 0.009+peace*(0.127-0.011*f);
        let center = root+x*(length0-0.015);
        let radius = vec3f(length0,0.022+0.016*peace,0.026);
        let origin = vec3f(dot(ro-center,x),dot(ro-center,y),ro.z-center.z)/radius;
        let dir = vec3f(dot(rd,x),dot(rd,y),rd.z)/radius;
        let span0 = fxBall(origin,normalize(dir),1.0);
        let at = span0.x/length(dir);
        if span0.x<span0.y && at<block {
            block=at;
            let nn = normalize((origin+dir*at)/radius);
            let n = x*nn.x+y*nn.y+vec3f(0,0,nn.z);
            let key = 0.46+0.6*max(0.0,dot(n,normalize(vec3f(0.27,0.72,0.57))));
            rgb=vec3f(1.12,0.934,0.684)*key+vec3f(0.086,0.19,0.23)*abs(nn.x);
        }
    }
    let y = 0.166+peace*0.081+0.009*flutter;
    var light = 0.0;
    for(var i=0;i<40;i++){
        let a = fxTau*f32(i)/40.0;
        let b = a+fxTau/40.0;
        let p = vec3f(fxPolar(a)*0.117,y+0.026*sin(a+t*2.1)).xzy;
        let q = vec3f(fxPolar(b)*0.117,y+0.026*sin(b+t*2.1)).xzy;
        let edge = fxTrail(ro,rd,p,q);
        if edge.z<block {light=max(light,fxGlow(edge.x,0.0047));}
    }
    rgb+=vec3f(1.64,0.741,0.129)*light*peace;
    for(var i=0;i<30;i++){
        let f = f32(i);
        let phase = fract(t*(0.53+0.13*sin(f))+hash21(vec2f(f,14)));
        let ring = fxPolar(f*2.399+phase*1.843);
        let drift = ring*(0.176+0.19*phase);
        let pos = vec3f(drift,mix(-0.174,0.171,phase)+0.071*sin(3.56*f)).xzy;
        if dot(pos-ro,rd)<block {
            let tint = mix(warm,vec3f(1.12,0.741,0.34),peace);
            rgb+=tint*fxStar(pos-ro,rd,0.0029)*sin(3.14159*phase)*0.77;
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (calmRay(ro, normalize(rd + diagonal), time)
                + calmRay(ro, normalize(rd - diagonal), time));
}
