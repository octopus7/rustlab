fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

fn field(p: vec3f, time: f32) -> vec2f {
    let r = length(p.xz);
    let belly = length(p-vec3f(0,-0.54,0))-1.92;
    let neck = max(r-0.533,abs(p.y-1.26)-0.79);
    let lip = length(vec2f(r-0.55,p.y-1.95))-0.145;
    let glass = max(min(belly,min(neck,lip)),min(0.423-r, p.y-1.36));
    let collar = max(r-0.592,abs(p.y-1.56)-0.187)-0.029;
    let piping = length(vec2f(r-0.625,abs(p.y-1.56)-0.154))-0.042;
    let band = length(vec2f(r-1.33,p.y-0.84))-0.072;
    let foot = length(vec2f(r-1.09,p.y+2.11))-0.088;
    let gold = min(min(collar,piping),min(band,foot));
    let cork = max(r-0.45-0.066*(p.y-2.18),abs(p.y-2.52-0.52*sin(time*1.89))-0.366)-0.023;
    var result = vec2f(glass,1);
    if (gold<result.x) {result=vec2f(gold,2);}
    if (cork<result.x) {result=vec2f(cork,3);}
    return result;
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

fn slosh(p: vec3f,t: f32) -> f32 {
    return p.y+0.22+0.263*sin(p.x*1.46+t*3.6)+0.092*sin(p.z*2.9+t*2.8)+0.18*cos(p.x*1.3-t*2.36);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let y = 0.13*sin(2.6*time);
    let yaw = fxRotate(0.69*sin(time*1.86));
    let o = vec3f(yaw*eye.xz,eye.y-y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hit = trace(o,d,time,vec3f(2.09,3.64,2.09));
    let rose = vec3f(1.0,0.046,0.17);
    let honey = vec3f(0.98,0.59,0.16);
    let moon = vec3f(0.55,0.87,1.0);
    var rgb = fxFloor(ro,rd,rose*0.35,0.22);
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let n = normal(p,time);
        let v = reflect(d,n);
        let fresnel = pow(1.0-abs(dot(n,d)),2.4);
        let strip = exp(-sq(8.7*(v.x+0.61)))*smoothstep(-0.3,0.5,v.z);
        let key = pow(max(0.0,dot(v,normalize(vec3f(0.53,0.74,0.34)))),26.0);
        if (hit.y==2.0) {
            rgb = fxBrass(n,d,honey);
            let stud = exp(-sq((p.y-1.56)*13.0))*pow(max(cos(atan2(p.z,p.x)*8.0),0.0),9.0);
            rgb += vec3f(0.99,0.12,0.22)*stud;
        } else if (hit.y==3.0) {
            let uvw = vec3f(p.x,p.y-0.52*sin(time*1.89),p.z);
            rgb = vec3f(0.69,0.29,0.102)*(0.72+0.43*n.y+0.19*n.x)*(0.42+noise3(uvw*25.0));
            rgb += honey*0.42*fresnel;
        } else {
            // Sample along the refracted path. The air space above the tonic
            // is transparent and the liquid has a bright moving meniscus.
            let ray = refract(d,n,0.73);
            let q = p-vec3f(0,-0.54,0);
            let chord = max(0.0,-2.0*dot(ray,q));
            var density = 0.0;
            var foam = 0.0;
            for (var i=0;i<14;i++) {
                let a = (f32(i)+0.5)/14.0;
                let uvw = p+ray*(a*chord);
                let surface = slosh(uvw,time);
                density += (1.0-smoothstep(-0.09,0.09,surface))/14.0;
                foam += exp(-sq(surface/0.089))/14.0;
            }
            let caustic = fbm3((p+0.47*chord*ray)*2.19-vec3f(0,1.84*time,0));
            let syrup = rose*(0.39+0.96*caustic) + vec3f(0.36,0.016,0.18)*exp(-sq((p.y+1.8)/0.38));
            rgb = mix(vec3f(0.09,0.14,0.22)+moon*0.27*abs(n.y),syrup,smoothstep(0.12,0.86,density));
            rgb += vec3f(1.0,0.41,0.47)*foam*1.36;
            for (var i=0;i<32;i++) {
                let j = f32(i);
                let age = fract(time*0.39+j*0.57189);
                let bubble = radial(j*2.39996+age,0.31+0.88*hash21(vec2f(j,17)),age*1.8-1.96);
                let dv = bubble-p;
                let r = length(dv-ray*clamp(dot(dv,ray),0.0,chord));
                let size = 0.016+0.059*hash21(vec2f(j,7));
                rgb += vec3f(1.0,0.54,0.58)*exp(-sq((r-size)/0.018))*sin(3.14*age)*density*(0.37+0.46*hash21(vec2f(j,8)));
            }
            rgb += moon*(0.84*fresnel+0.62*strip+1.1*key);
            let seal = abs(p.xy+vec2f(0,0.57));
            let crossMark = max(min(seal.x,seal.y)-0.185,max(seal.x,seal.y)-0.60);
            let ring = abs(length(seal)-0.84);
            let brass = fxBrass(n,d,honey);
            rgb = mix(rgb,brass,1.0-smoothstep(0.042,0.067,min(crossMark,ring)));
            rgb += vec3f(1.0,0.96,0.77)*(1.0-smoothstep(-0.015,0.021,crossMark));
        }
    }
    let mouth = vec3f(0,2.13,0);
    for (var i=0;i<42;i++) {
        let j = f32(i);
        let age = fract(j*0.61803+time*0.315);
        let a = j*5.57+age*1.74;
        let seed = hash21(vec2f(j,67));
        let v = mouth+radial(a,0.55+age*(2.03+1.36*seed),sin(age*4.63)*(1.12+seed*0.73)-2.38*age);
        if (dot(v-o,d)>hit.x) {continue;}
        let size = 0.016+0.042*hash21(vec2f(j,7.0));
        rgb += mix(honey,rose,age)*sin(3.14159*age)*fxStar(v-o,d,size)*(0.75+0.23*sin(j+time*4.59));
    }
    rgb += rose*0.17*exp(-sq(fxRay(o+vec3f(0,0.69,0),d)/2.52));
    return rgb;
}
