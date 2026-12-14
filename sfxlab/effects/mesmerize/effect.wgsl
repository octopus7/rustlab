// The lids are arcs on the spherical cornea, so blinking works on an orbit.
fn eyelid(t: f32) -> f32 {
    let phase = fract(t/3.91);
    let blink = exp(-1910.0*(phase-0.21)*(phase-0.21));
    return 0.159 - 0.147 * blink + 0.009*sin(t*2.0);
}

fn eyeSurface(p: vec3f, opening: f32) -> vec2f {
    let q = vec3f(p.xy, abs(p.z));
    let r = length(q);
    let lid = abs(q.y) + 2.18*q.x*q.x - opening;
    let shell = max(abs(r-0.282)-0.018, -lid*0.63);
    let seam = length(vec2f(r-0.302,lid*0.76))-0.009;
    let gem = length(vec2f(r-0.298,(lid-0.041)*0.82))-0.006;
    let side = length(vec2f(length(q.xy)-0.311,q.z))-0.011;
    let rim = min(min(seam,gem),side);
    var result = vec2f(r-0.273,1);
    if shell < result.x { result=vec2f(shell,2); }
    if rim < result.x { result=vec2f(rim,3); }
    return result;
}

fn gaze(n: vec3f, d: vec3f, time: f32) -> vec3f {
    let offset = vec2f(0.186*sin(1.38*time),0.091*cos(1.91*time));
    let p = n.xy-offset;
    let r = length(p);
    let a = atan2(p.y,p.x);
    let grain = 0.51*noise3(vec3f(fxPolar(a)*52.0,r*5.0))
        +0.49*noise3(vec3f(fxPolar(a+0.015*sin(11.0*r))*130.0,r*17.0));
    let pulse = 0.88+0.12*sin(5.0*time);
    let limbal = 1.0-smoothstep(0.451,0.486,r);
    let filament = smoothstep(0.21,0.70,grain);
    let hue = mix(vec3f(0.018,0.053,0.32),vec3f(0.15,0.98,0.95),filament);
    let glint = 0.55 + 0.34*dot(n,normalize(vec3f(-0.31,0.51,sign(n.z))));
    let ribs = 0.5+0.5*cos(74.0*r+16.0*noise3(n*7.0)+time);
    let ivory = mix(vec3f(0.11,0.18,0.39),vec3f(0.58,0.80,1),smoothstep(0.23,0.81,abs(n.z)))
        *glint*(0.85+0.15*ribs);
    let pupil = length(p*vec2f(1.92,0.85));
    var c = mix(ivory,hue*limbal*pulse,smoothstep(-0.55,-0.50,-r));
    c += vec3f(0.52,0.66,0.74)*fxGlow(r-0.529,0.006);
    let iris = 0.21+0.022*sin(time*2.6);
    c += vec3f(1.0,0.61,0.16)*fxGlow(pupil-iris,0.022);
    c = mix(vec3f(0.012,0.018,0.051),c,smoothstep(iris-0.027,iris-0.005,pupil));
    let spec = reflect(d,n);
    let axis = normalize(vec3f(-0.54,0.69,sign(n.z)));
    c += vec3f(0.94,0.96,1.0)*pow(max(dot(spec,axis),0.0),177.0);
    c += vec3f(0.79,0.87,1.0)*fxGlow(length(p-vec2f(-0.044,0.173)),0.033);
    return c;
}

fn eyeRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let h = 0.321+0.013*sin(2.03*time);
    let az = fxRotate(-0.28*sin(0.81*time));
    let u = az*ro.xz;
    let v = az*rd.xz;
    let tilt = fxRotate(0.125);
    let o = vec3f(u.x,tilt*vec2f(ro.y-h,u.y));
    let d = vec3f(v.x,tilt*vec2f(rd.y,v.y));
    let opening = eyelid(time);
    let bounds = fxBall(o,d,0.328);
    var depth = 6.0;
    var t = bounds.x;
    var color = fxFloor(ro,rd,vec3f(0.09,0.11,0.23),0.31);
    for(var i=0; i<84 && t<bounds.y; i++){
        let p = o+d*t;
        let hit = eyeSurface(p, opening);
        if hit.x<0.00034 {
            depth = t;
            let e = vec2f(0.0005,-0.0005);
            let n = normalize(e.xyy*eyeSurface(p+e.xyy,opening).x+e.yyx*eyeSurface(p+e.yyx,opening).x
                            +e.yxy*eyeSurface(p+e.yxy,opening).x+e.xxx*eyeSurface(p+e.xxx,opening).x);
            if hit.y<1.5 {
                color=gaze(n,d,time);
            } else if hit.y<2.5 {
                let q = fxFold(p.xz,24.0);
                let groove = abs(abs(q.y)+0.019*sin(44.0*p.y)-0.018);
                color=fxBrass(n,d,vec3f(0.117,0.19,0.37));
                color+=vec3f(0.92,0.59,0.28)*0.61*fxGlow(groove,0.0018);
            } else {
                color=fxBrass(n,d,vec3f(1.0,0.67,0.29))+vec3f(0.18,0.065,0.014);
            }
            break;
        }
        t += hit.x*0.81;
    }
    for(var i=0; i<26; i++){
        let a = fxTau*f32(i)/26.0;
        let ray=fxPolar(a);
        let head = vec3f(ray*0.321,0.0);
        let amp = 0.019+0.053*abs(sin(a))*pow(0.5+0.5*cos(13.0*a-1.9*time),0.75);
        let tail = vec3f(ray*(0.333+amp),0.063*sin(a*3.0+time));
        let f=fxTrail(o,d,head,tail);
        if f.z<depth && f.x<0.074 {
            color+=vec3f(1,0.61,0.195)*fxGlow(f.x,0.0034*(1.2-f.y))*0.85;
            color+=vec3f(0.26,0.87,1)*fxStar(tail-o,d,0.0038);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(eyeRay(ro, normalize(rd+offset), time) + eyeRay(ro, normalize(rd-offset), time));
}
