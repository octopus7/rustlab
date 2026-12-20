fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const bile = vec3f(0.49,0.95,0.076);
const amber = vec3f(1.0,0.42,0.048);
const violet = vec3f(0.37,0.085,0.69);

fn tide(t: f32) -> f32 {
    return 0.03+1.79*sin(t*1.71);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let a = abs(p.x);
    let bulb = length((p-vec3f(0,0.36,0))*vec3f(0.91,1.0,1.22))-1.74;
    let cheek = length((vec3f(a,p.yz)-vec3f(1.004,-0.44,0.74))*vec3f(1.13,1.31,1.4))-0.75;
    let jaw = fxBox(p-vec3f(0,-0.76,0.61),vec3f(0.84,0.31,0.44))-0.28;
    let row = vec3f(abs(a-0.49)-0.251,p.y+1.37,p.z-0.92+0.174*a);
    let tooth = fxBox(row,vec3f(0.122,0.33-0.103*a,0.211))-0.095;
    let pitch = fxRotate(-0.27);
    let orbit = pitch*vec2f(a-0.731,p.y-0.021);
    let eye = length(vec3f(orbit*vec2f(0.89,1.26),p.z-1.29))-0.605;
    let nose = length(vec3f(a-0.083,(p.y+0.634)*0.71,p.z-1.277))-0.162;
    let bone = min(min(bulb,cheek),min(jaw,tooth));
    let surface = max(bone,-min(eye,nose));
    return vec2f(surface*0.66,select(1.0,2.0,-min(eye,nose)>bone));
}

fn normal(p: vec3f, t: f32) -> vec3f {
    let e = vec2f(0.005,-0.005);
    let n = e.xyy*field(p+e.xyy,t).x + e.yyx*field(p+e.yyx,t).x
          + e.yxy*field(p+e.yxy,t).x + e.xxx*field(p+e.xxx,t).x;
    return n*inverseSqrt(max(1e-14,dot(n,n)));
}

fn trace(eye: vec3f, rd: vec3f, t: f32, bounds: vec3f) -> vec2f {
    let span = boxRange(eye,rd,-bounds,bounds);
    var z = span.x;
    for (var i=0; i<120 && z<span.y; i++) {
        let hit = field(eye+rd*z,t);
        if (hit.x<0.004) {return vec2f(z,hit.y);}
        z += 0.84*hit.x;
    }
    return vec2f(1e4,0);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.79*sin(time*1.51));
    let o = vec3f(yaw*eye.xz,eye.y-0.14*cos(time*2.18)).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let front = tide(time);
    var rgb = fxFloor(ro,rd,violet*0.27,0.27);
    let hit = trace(o,d,time,vec3f(2.02,2.23,1.65));
    var stop = hit.x;
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let n = normal(p,time);
        let fleck = fbm3(p*3.42+vec3f(0,-0.82*time,0));
        let key = 0.54+0.31*n.y-0.19*n.x;
        let rim = pow(1.0-abs(dot(n,d)),2.0);
        let molten = p.y-front+0.81*(fleck-0.5);
        let intensity = 0.74+0.47*noise3(p*5.57-vec3f(time));
        let cleaned = smoothstep(-0.16,0.28,molten);
        let uncloaked = rgb;
        if (hit.y==1.0) {
            let toxic = mix(vec3f(0.061,0.19,0.016),bile,fleck*intensity);
            let cured = vec3f(0.69,0.88,0.99)*(0.78+0.57*fleck);
            rgb = mix(cured,toxic,cleaned)*key;
            rgb += mix(vec3f(0.16,0.74,0.98),bile,cleaned)*rim*0.75;
            rgb += vec3f(1.0,0.82,0.42)*exp(-sq(molten/0.114));
        } else {
            let uv = vec2f(abs(p.x)-0.73,p.y-0.012);
            rgb = vec3f(0.022,0.011,0.039)+violet*0.19*rim;
            rgb += mix(amber,bile,cleaned)*fxGlow(length(uv),0.156);
        }
        let vanish = (1.0-smoothstep(-1.29,-0.31,molten+0.49*(fleck-0.5)));
        rgb = mix(rgb,uncloaked+vec3f(0.055,0.69,0.87)*(rim*0.61+0.31*fleck+pow(fleck,4.0))+amber*0.65*pow(fleck,6.0),vanish);
        if (vanish>0.91) {stop=1e4;}
    }
    let region = fxBall(o,d,3.76);
    if (region.y>region.x) {
        let stepLen = (min(region.y,stop)-region.x)/44.0;
        for (var i=0;i<44;i++) {
            let p = o+d*(region.x+(0.5+f32(i))*stepLen);
            let shape = length(p*vec3f(1.0,0.86,1.16));
            let cloud = exp(-sq((shape-2.06)/0.68));
            let wind = vec3f(0,-time*1.34,0);
            let vortex = fxRotate(0.41*time+p.y*0.43)*p.xz;
            let fleck = fbm3(vec3f(vortex,p.y).xzy*1.54+wind);
            let opacity = smoothstep(0.37,0.78,fleck);
            let fog = mix(violet,bile,smoothstep(0.44,0.86,fleck));
            rgb += fog*cloud*stepLen*opacity*0.61*smoothstep(front-0.19,front+0.27,p.y);
        }
    }
    for (var j=0;j<2;j++) {
        let k = f32(j);
        let r = 2.61-0.31*k;
        let h = front-0.17*k;
        var last = radial(0,r,h);
        var aura = vec3f(0);
        for (var i=1;i<=64;i++) {
            let phase = f32(i)*fxTau/64.0;
            let p = radial(phase,r,h);
            let line = fxTrail(o,d,last,p);
            if (line.z<stop) {
                let a = phase-(1.0-line.y)*fxTau/64.0;
                let sparkle = pow(max(0.0,cos(3.0*a-time*4.72)),11.0);
                let stripe = 0.43+0.57*sq(cos(7.0*a+time*3.14));
                let width = 0.043+0.047*sparkle-0.018*k;
                aura=max(aura,mix(amber,vec3f(1,0.91,0.43),sparkle)*fxGlow(line.x,width)*stripe);
            }
            last=p;
        }
        rgb+=aura;
    }
    for (var j=0;j<77;j++) {
        let f = f32(j);
        let phase = fract(time*0.51+f*0.618034);
        let angle = f*5.21+phase*0.72;
        let r = 1.81+abs(sin(f*4.11))*0.43+1.23*phase;
        let p = radial(angle,r,front+1.83*phase*phase+0.45*sin(f));
        if (dot(p-o,d)>stop) {continue;}
        let radius = 0.024+0.082*hash21(vec2f(f,92.31))*(1.0-phase);
        let spark = fxRay(p-o,d);
        let hue = mix(bile,amber,phase);
        let drop = fxGlow(spark-radius,radius*0.41);
        rgb += hue*(drop*0.59+fxStar(p-o,d,0.033)*phase)*sin(3.14159*phase);
    }
    return rgb;
}
