fn pawShape(p: vec3f) -> f32 {
    let x = abs(p.x);
    let left = (length((vec3f(x,p.y,p.z)-vec3f(0.063,-0.108,0))/vec3f(0.083,0.072,0.045))-1.0)*0.045;
    let arch = (length((p-vec3f(0,-0.058,0))/vec3f(0.097,0.091,0.048))-1.0)*0.048;
    let center = min(left,arch)-max(0.0,0.024-abs(left-arch))*0.23;
    let inner = vec3f(fxRotate(0.116)*(vec2f(x,p.y)-vec2f(0.055,0.126)),p.z);
    let outer = vec3f(fxRotate(0.493)*(vec2f(x,p.y)-vec2f(0.161,0.061)),p.z);
    let toe1 = (length(inner/vec3f(0.042,0.073,0.036))-1.0)*0.036;
    let toe2 = (length(outer/vec3f(0.038,0.066,0.031))-1.0)*0.031;
    return min(center,min(toe1,toe2));
}

fn glassHandle(p: vec3f) -> vec2f {
    let edge = length(p.xy)-0.139;
    let rim = length(max(vec2f(abs(edge)-0.005,abs(p.z)-0.011),vec2f(0)))-0.005;
    let g = vec3f(fxRotate(-0.617)*p.xy,p.z);
    let handle = max(length(g.xz)-0.017,abs(g.y+0.229)-0.083);
    let endcap = length(g-vec3f(0,-0.312,0))-0.024;
    let join = max(length(g.xz)-0.022,abs(g.y+0.167)-0.019);
    return vec2f(min(min(join,endcap),min(handle,rim)),select(0.0,1.0,handle<min(join,endcap)));
}

fn traceRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let r = fxRotate(0.51*sin(1.5*t-2.64));
    let o = ro0-vec3f(0,0.342,-0.047);
    let ro = vec3f(r*o.xz,o.y).xzy;
    let rd = vec3f(r*rd0.xz,rd0.y).xzy;
    let shift = vec3f(0.137*sin(1.96*t-3.61),0.054+0.063*cos(3.1*t),0.154);
    let aqua = vec3f(0.057,0.945,0.766);
    var rgb = fxFloor(ro0,rd0,aqua*0.075,0.19);
    let lens = fxPlane(ro-shift,rd,vec3f(0,0,1),0.0);
    let uv = ro+rd*lens-shift;
    let aperture = length(uv.xy);
    let focus = lens>0.0 && aperture<0.14;
    var start = ro;
    var direction = rd;
    if focus && rd.z<0.0 {
        start=shift+uv;
        direction=normalize(rd-vec3f(uv.xy*1.18,0));
    }
    let span = fxBall(start,direction,0.25);
    var d = span.x;
    var blocked = 8.0;
    var glow = 0.0;
    for(var k=0;k<63;k++){
        if d>span.y {break;}
        let p = start+direction*d;
        let a = pawShape(p);
        if a<0.00042 {
            let e = vec2f(0.00057,0);
            let n = normalize(vec3f(pawShape(p+e.xyy),pawShape(p+e.yxy),pawShape(p+e.yyx))-a);
            let rim = pow(1.0-clamp(-dot(n,direction),0.0,1.0),2.2);
            let pulse = 0.5+0.5*sin(113.0*p.y-6.0*t);
            let scan = 1.0-smoothstep(0.031,0.143,length(p.xy-shift.xy));
            rgb += aqua*scan*0.26;
            rgb += aqua*(0.093+0.59*rim+0.081*pulse);
            if focus && rd.z<0.0 {
                rgb+=vec3f(0.18,0.94,0.73)*(0.47+0.63*pulse+1.4*rim);
            }
            blocked=length(ro-p);
            break;
        }
        let step = min(a*0.85,0.019);
        glow+=exp(-77.0*a)*step;
        d+=step;
    }
    rgb+=aqua*glow*1.85;
    if focus && lens<blocked {
        rgb+=vec3f(0.045,0.171,0.196)*(0.31+smoothstep(0.11,0.132,aperture));
        rgb+=vec3f(0.62,0.92,1.1)*fxGlow(uv.x+0.37*uv.y+0.067,0.009)*0.34;
    }
    let search = boxRange(ro-shift,rd,vec3f(-0.16,-0.299,-0.028),vec3f(0.22,0.16,0.028));
    d=search.x;
    for(var k=0;k<48;k++){
        if d>search.y || d>blocked {break;}
        let p = ro+rd*d-shift;
        let sample = glassHandle(p);
        if sample.x<0.00046 {
            let e = vec2f(0.00049,0);
            let n = normalize(vec3f(glassHandle(p+e.xyy).x,glassHandle(p+e.yxy).x,glassHandle(p+e.yyx).x)-sample.x);
            rgb=fxBrass(n,rd,vec3f(1.27,0.72,0.191))+vec3f(0.169,0.065,0.012);
            let markings = fxFold(p.xy,32.0);
            if abs(length(p.xy)-0.139)<0.008 && abs(markings.y)<0.0019 {rgb*=0.35;}
            if sample.y>0.5 {rgb=rgb*0.09+vec3f(0.15,0.033,0.011)*(0.61+0.32*noise3(p*180.0));}
            blocked=d;
            break;
        }
        d+=sample.x*0.88;
    }
    for(var i=0;i<27;i++){
        let f = f32(i);
        let age = fract(hash21(vec2f(f,19.0))+t*(0.51+0.19*sin(f*0.98)));
        let pos = vec3f(0.21*sin(f*2.4)+0.045*sin(t+age*5.0),0.073+age*0.235,0.047*cos(f*1.3+age*2.6));
        if dot(pos-ro,rd)<blocked {
            rgb+=aqua*fxStar(pos-ro,rd,0.00221)*sin(3.14*age);
        }
    }
    let glint = shift+vec3f(fxPolar(2.66+0.37*sin(t*3.2))*0.139,0.014);
    if dot(glint-ro,rd)<blocked+0.014 {rgb+=vec3f(1.46,0.91,0.36)*fxStar(glint-ro,rd,0.0076);}
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (traceRay(ro, normalize(rd + diagonal), time)
                + traceRay(ro, normalize(rd - diagonal), time));
}
