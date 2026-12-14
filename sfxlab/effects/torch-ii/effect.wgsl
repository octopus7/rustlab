// The crown is tilted with the grip. Gas and sparks rise in world space.
const socket = vec3f(-0.33, 3.22, 0.1);
const tau = 6.2831853;

fn mount(v: vec3f) -> vec3f {
    let x = dot(v.xy, vec2f(0.956305, -0.292372));
    let y = dot(v.xy, vec2f(0.292372, 0.956305));
    return vec3f(x, 0.990268 * y - 0.139173 * v.z, 0.139173 * y + 0.990268 * v.z);
}

fn slab(r: f32, y: f32, radius: f32, center: f32, half_height: f32) -> f32 {
    return max(r - radius, abs(y - center) - half_height);
}

fn band(ry: vec2f, radius: f32, center: f32, width: f32) -> f32 {
    return length(ry - vec2f(radius, center)) - width;
}

fn closer(hit: vec2f, dist: f32, mat: f32) -> vec2f {
    return select(hit, vec2f(dist, mat), dist < hit.x);
}

// 1 ash wood, 2 leather binding, 3 gold, 4 gunmetal, 5 crystal, 6 coals.
fn carving(p: vec3f) -> vec2f {
    let r = length(p.xz);
    let y = p.y;
    let ry = vec2f(r, y);
    var hit = vec2f(slab(r, y, 0.211 + 0.013 * y, -2.22, 1.81), 1.0);
    if (y < -0.98) {
        let helix = atan2(p.x, p.z) / tau;
        let seam = abs(fract(y / 0.164 + helix + 0.36 * p.z) - 0.5);
        let grip = slab(r, y, 0.246 - 0.068 * seam * seam, -2.92, 0.737) - 0.008;
        hit = closer(hit, grip, 2.0);
        var trim = slab(r, y, 0.258, -3.91, 0.069) - 0.022;
        trim = min(trim, length(vec2f(r, (y+4.007)*0.83)) - 0.158);
        trim = min(trim, band(ry, 0.221, -3.698, 0.056));
        trim = min(trim, band(ry, 0.222, -2.192, 0.057));
        trim = min(trim, band(ry, 0.192, -2.092, 0.022));
        trim = min(trim, band(ry, 0.206, -1.475, 0.031));
        hit = closer(hit, trim, 3.0);
    }
    // Turned base with an inset flute beneath the wider fire basket.
    var base = slab(r, y, 0.265, -1.133, 0.216) - 0.022;
    base = min(base, max((r - 0.924 - 0.565*y)*0.87, abs(y + 0.672) - 0.405));
    hit = closer(hit, base, 4.0);
    var rim = band(ry, 0.277, -1.32, 0.056);
    rim = min(rim, band(ry, 0.283, -1.129, 0.030));
    rim = min(rim, band(ry, 0.355, -0.982, 0.07));
    rim = min(rim, band(ry, 0.448, -0.827, 0.026));
    rim = min(rim, band(ry, 0.694, -0.362, 0.062));
    rim = min(rim, band(ry, 0.766, -0.247, 0.041));
    rim = min(rim, length(p - vec3f(0.273,-1.22,0.063)) - 0.14);
    hit = closer(hit, rim, 3.0);
    if (y < -1.10 || r > 1.17) {
        return vec2f(min(hit.x, max(-1.0-y,r-1.04)), hit.y);
    }

    // Six openwork leaves. Each carries a tiny lozenge of luminous stone.
    let a = atan2(p.x, p.z) + 0.205;
    let arc = abs(fract(a*(6.0/tau) + 0.5) - 0.5) * (tau/6.0);
    let s = r * sin(arc);
    let z = r * cos(arc);
    let arch = z - (0.787 + 0.217 * y - 0.139 * y * y);
    let leaf = max(abs(arch) - 0.046, 0.85 * s + 0.409 * abs(y + 0.144) - 0.332);
    let pierce = 0.854 * s + 0.427 * abs(y - 0.267) - 0.082;
    hit = closer(hit, max(leaf * 0.78, -pierce) - 0.013, 3.0);
    let keel = length(vec2f(s, arch - 0.05)) - 0.035;
    hit = closer(hit, max(keel, abs(y + 0.537) - 0.34), 3.0);
    let setting = 0.816*s + 0.523*abs(y+0.238);
    hit = closer(hit, max(setting - 0.188, abs(arch-0.065) - 0.05) - 0.014, 4.0);
    hit = closer(hit, max(setting - 0.151, abs(arch-0.114) - 0.023) - 0.009, 3.0);
    hit = closer(hit, max(setting + 0.48 * abs(arch-0.139) - 0.113,
        abs(arch-0.139) - 0.072), 5.0);
    let coal = max(r - 0.594 + 0.072 * cos(a*11.0+y*1.3), abs(y+0.134) - 0.219);
    return closer(hit, 0.51*coal, 6.0);
}

fn metalwork(p: vec3f, rd: vec3f, material: f32, light: f32) -> vec3f {
    let e = vec2f(-0.0021, 0.0021);
    let n = normalize(e.xxy * carving(p + e.xxy).x + e.xyx * carving(p + e.xyx).x
        + e.yxx * carving(p + e.yxx).x + e.yyy * carving(p + e.yyy).x);
    let ray = reflect(rd, n);
    let g = fbm3(p*11.0);
    let mottling = 0.6 + 0.57*g + 0.27 * noise3(p*54.0);
    if (material > 5.5) {
        let heat = smoothstep(0.32, 0.66, g);
        return vec3f(1.75, 0.54 * heat, 0.055) * (0.2 + heat) * light;
    }
    let key = max(0.0, dot(n, normalize(vec3f(-0.77, 0.53, 0.434))));
    let hot = normalize(vec3f(0.6, 0.85, 0.12) - p);
    let rim = pow(clamp(1.0+dot(n,rd), 0.0, 1.0), 3.0);
    let side = vec3f(0.15, 0.33, 0.55) * (0.15 + 0.95 * rim)
        * max(0.0, dot(n, normalize(vec3f(0.7, -0.42, -0.25))));
    let warm = vec3f(1.0, 0.48, 0.093) * light * (0.2 + 0.8 * max(0.0, dot(n, hot)))
        * exp(-0.7 * abs(p.y - 0.5));
    let etched = 0.045 * sin(atan2(p.x,p.z)*24.0 - p.y*14.0);
    var base = vec3f(0.22, 0.092, 0.039);
    if (material < 1.5) {
        let grain = fbm3(p * vec3f(42.0, 2.0, 42.0) + 0.5*g);
        base *= 0.53 + 1.53 * grain;
    } else if (material < 2.5) {
        base = vec3f(0.34, 0.043, 0.049);
        let strip = fract(p.y / 0.164 + atan2(p.x,p.z) / tau + 0.36*p.z);
        base *= 0.36 + 0.66 * smoothstep(0.0,0.19,strip);
        base += vec3f(0.15,0.062,0.015) * exp(-71.0 * abs(strip-0.106));
    } else {
        let gold = select(vec3f(0.21, 0.24, 0.29), vec3f(1.0, 0.59, 0.22), material < 3.5);
        let edge = pow(abs(ray.x), 9.0) * 0.59 + pow(max(0.0, ray.z), 12.0) * 0.28;
        let fire = pow(max(dot(ray, hot), 0.0), 8.0);
        let spec = pow(clamp(dot(ray, normalize(vec3f(-0.39,0.54,0.79))), 0.0, 1.0), 32.0);
        if (material > 4.5) {
            return vec3f(0.0,0.71,0.82)*(0.39 + 1.34*g*g + 0.41*key)*light
                + vec3f(0.51,0.95,1.0) * (0.7*edge + 0.6*rim + spec);
        }
        return mottling * (gold * (0.127 + 0.34*key + etched + edge + 0.84*warm
            + 0.83*fire*light) + 1.25*side + vec3f(1.0,0.85,0.63)*spec);
    }
    return mottling * (base * (0.35 + 0.79*key + 1.05*warm)
        + 0.43 * side + 0.16 * warm + vec3f(0.059,0.041,0.017)*rim);
}

// Advect two scales of curl along the bent buoyant plume. The narrowing
// envelope, torn combustion surface and thin hot filaments all live in 3D.
fn plume(p: vec3f, t: f32) -> vec4f {
    let h = p.y * 0.266;
    let root = smoothstep(-0.38,0.066,mount(p).y);
    let wind = vec2f(1.52+0.44*sin(3.13*t-4.9*h), 0.34*sin(2.9*t-4.1*h));
    let uv = p.xz - h * (wind + vec2f(0.16*sin(12.2*h-5.6*t),-0.23));
    let field = vec3f(1.95*uv.x, 1.59*p.y - 4.18*t, 1.95*uv.y);
    let curl = vec2f(noise3(field), noise3(field.zxy + vec3f(5.3,7.7,1.32))) - 0.5;
    let q = uv + (0.34 + 1.24*h)*curl;
    let edge = vec3f(q.x * 3.56, p.y * 1.88 - t*5.37, q.y*3.56);
    let ripples = fbm3(edge + 1.6*curl.yxy) - 0.5;
    let fold = noise3(edge * 1.88 - vec3f(t*0.78,0.0,1.8));
    let radius = length(q + 1.13 * ripples * vec2f(curl.y,-curl.x));
    let f = 0.686 - 0.76*h - radius + (0.72 + 0.54*h) * ripples
        + 0.116*(fold-0.5) + 0.11*sin(4.0*h);
    let envelope = root * (1.0 - smoothstep(0.74,1.18,h));
    let flame = smoothstep(-0.075,0.089,f) * envelope;
    let tongue = exp(-248.0 * (f-0.078)*(f-0.078));
    let core = smoothstep(0.009,0.404,f);
    let blue = (1.0 - smoothstep(0.0,0.32,mount(p).y)) * (1.0 - core);
    let hot = vec3f(2.38 - 0.91*core, 0.09 + 1.46*core + 0.16*tongue, 0.019 + 0.99*core*core);
    let emit = mix(hot, vec3f(0.26,0.51,1.48),blue);
    let thick = flame * (1.10 + 2.98*core + 0.74*tongue);
    let smoke = 0.64 * smoothstep(0.3,1.0,h) * (1.0 - smoothstep(1.07,1.42,h))
        * smoothstep(0.014,0.35,ripples) * (1.0-smoothstep(0.2,1.07,radius)) * (1.0-flame);
    return vec4f(emit*thick + vec3f(0.334,0.31,0.313)*smoke, thick + smoke);
}

fn cinders(ro: vec3f, rd: vec3f, end: f32, t: f32) -> vec3f {
    var stars = vec3f(0.0);
    for (var i = 0; i < 34; i++) {
        let k = f32(i);
        let seed = t*(0.651 + 0.46*hash21(vec2f(k,15.0))) + 0.61803*k;
        let u = fract(seed);
        let id = vec2f(k,floor(seed));
        let a = hash21(id + 9.31);
        let b = hash21(id + 6.73);
        let spin = a*tau + 2.5*u;
        let ring = vec2f(cos(spin),sin(spin));
        let radius = 0.55 + (0.438+b)*u;
        let side = ring*radius + vec2f(1.1 + hash21(id),0.09) * u*u;
        let rise = 2.1 + 2.21*hash21(id+1.517);
        let pos = vec3f(side.x,0.093+u*rise,side.y) - ro;
        let dist = dot(rd,pos);
        let delta = pos-rd*dist;
        if (dist > end || dot(delta,delta)>0.14) { continue; }
        let deriv = ring*(0.438+b) + vec2f(-ring.y,ring.x)*(2.5*radius)
            + vec2f(1.1 + hash21(id),0.09) * (2.0*u);
        let tangent = vec3f(deriv.x, rise, deriv.y) * (0.009 + 0.032*b);
        let v = tangent-rd*dot(tangent,rd);
        let f = clamp(dot(v,delta)/max(0.00001,dot(v,v)),0.0,1.0);
        let x = delta - v*f;
        let w = dot(x,x);
        let mask = smoothstep(0.0,0.074,u) * (1.0-smoothstep(0.52,1.0,u));
        let flare = exp(-w/(0.000108+0.00025*a)) + 0.181*exp(-w*312.0);
        stars += vec3f(1.68,0.558+0.47*a,0.13)*mask*flare*(1.0-0.59*f);
    }
    return stars;
}

// Wind ripples through a forked pennon. Piecewise ruled sections respect
// depth against the stem and each other when the viewer orbits the torch.
fn knot(u: f32, phase: f32) -> vec3f {
    return vec3f(0.234 + 1.914*u, -1.22 - 1.768*u + 0.778*u*u
        + u*0.197*sin(8.0*u - phase), 0.057 + u*(0.205 + 0.27*sin(10.0*u-phase)));
}

fn pennon(o: vec3f, d: vec3f, phase: f32, surface: vec4f) -> vec4f {
    let span = boxRange(o,d,vec3f(0.21,-2.64,-0.27),vec3f(2.18,-1.02,0.68));
    if (span.x >= min(surface.w,span.y)) { return surface; }
    var a = knot(0.0,phase);
    var c = surface;
    for (var i = 0; i < 18; i++) {
        let b = knot(f32(i+1)/18.0, phase);
        let n = normalize(cross(b-a,vec3f(0.0,1.0,0.21)));
        let denom = dot(n,d);
        let t = dot(a-o,n) / select(1e-6,denom,abs(denom)>1e-6);
        let p = o+d*t;
        if (t>0.0 && t<c.w && p.x>=a.x && p.x<b.x) {
            let s = (p.x-a.x)/(b.x-a.x);
            let u = (f32(i)+s)/18.0;
            let v = (p.y-mix(a.y,b.y,s)) / (0.139+0.041*u);
            if (abs(v)<1.0 && u < 0.887+0.113*abs(v)) {
                let trim = 1.0-smoothstep(0.049,0.111,abs(abs(v)-0.782));
                let crest = 1.0-smoothstep(0.045,0.12,abs(abs(u-0.754)*8.2+0.747*abs(v)-0.315));
                let weave = 0.92 + 0.19*noise2(vec2f(u*66.0,v*8.0));
                let folds = 0.37 + 0.41*abs(n.x) + 0.212*cos(10.0*u-phase+0.91);
                let dye = mix(vec3f(0.724,0.059,0.089),vec3f(1,0.595,0.157),max(trim,crest));
                c = vec4f(dye*weave*folds, t);
            }
        }
        a = b;
    }
    return c;
}

fn torch_ray(eye: vec3f, o: vec3f, rd: vec3f, time: f32, pulse: f32) -> vec3f {
    let d = mount(rd);
    var result = studio(rd);
    let span = boxRange(o,d,vec3f(-1.13,-4.23,-1.13),vec3f(1.13,0.79,1.13));
    var s = span.x;
    var end = 1e3;
    for (var i = 0; i < 92 && s < span.y; i++) {
        let p = o + d*s;
        let obj = carving(p);
        if (obj.x < 0.0017) {
            result = metalwork(p,d,obj.y,pulse);
            end = s;
            break;
        }
        s += 0.84*obj.x;
    }
    let drape = pennon(o,d,time*3.13,vec4f(result,end));
    result = drape.xyz;
    end = drape.w;
    let plume_span = boxRange(eye,rd,vec3f(-1.7,-0.62,-1.84),vec3f(4.36,5.33,1.86));
    let width = min(end,plume_span.y) - plume_span.x;
    if (width > 0.0) {
        let n = min(176.0,ceil(width / 0.032));
        let ds = width / n;
        var glow = vec3f(0.0);
        var trans = 1.0;
        for (var i = 0; i < i32(n); i++) {
            let p = eye + rd * (plume_span.x + (f32(i)+0.5)*ds);
            if (abs(p.x - 0.42*p.y) > 1.08 + p.y*0.24) { continue; }
            let c = plume(p,time);
            let a = 1.0 - exp(-c.w*ds);
            glow += c.rgb * (trans * a / max(0.0001,c.w));
            trans *= 1.0-a;
            if (trans < 0.004) { break; }
        }
        result = glow + result*trans;
        result += cinders(eye, rd, end, time);
    }
    for (var i = 0; i < 3; i++) {
        let h = f32(i);
        let delta = vec3f(0.127+h*0.376,0.28+h*0.90,0) - eye;
        let off = delta - rd*dot(delta,rd);
        result += vec3f(1,0.335,0.056)*pulse*(0.217-0.061*h)
            * exp(-dot(off,off)*(0.55-0.073*h)) * smoothstep(-1.37,0.9,end-dot(delta,rd));
    }
    return clamp(result, vec3f(0.0), vec3f(1.0));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = ro*10.0 - socket;
    let o = mount(eye);
    let d = mount(rd);
    let dx = dpdx(rd);
    let dy = dpdy(rd);
    let crown = boxRange(o,d,vec3f(-1.10,-1.48,-1.10),vec3f(1.10,0.78,1.10));
    let shaft = boxRange(o,d,vec3f(-0.39,-4.30,-0.39),vec3f(0.39,-1.29,0.39));
    let tie = boxRange(o,d,vec3f(0.18,-2.70,-0.31),vec3f(2.20,-0.94,0.72));
    let hard = crown.x<crown.y || shaft.x<shaft.y || tie.x<tie.y;
    let pulse = 0.806 + 0.39*noise3(vec3f(6.4,time*7.6,0.19));
    // Only supersample rays near the fine edges of the metal and cloth.
    let samples = select(1,4,hard);
    let taps = array<vec2f,4>(vec2f(1,3),vec2f(-3,1),vec2f(-1,-3),vec2f(3,-1));
    var result = vec3f(0.0);
    for (var j = 0; j<samples; j++) {
        let v = select(rd,normalize(rd+(dx*taps[j].x+dy*taps[j].y)*0.125),hard);
        result += torch_ray(eye,o,v,time,pulse);
    }
    return result / f32(samples);
}
