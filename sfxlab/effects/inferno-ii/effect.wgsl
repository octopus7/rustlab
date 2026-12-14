// A cinder vent. Work in decimetres with the viewer looking toward (0,3,0).
const TAU: f32 = 6.283185307;

fn spin(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

// Hollow ring of split, outward-leaning basalt. Fold only where the local
// shard fits inside its sector, leaving a gap between neighbouring shards.
fn basalt(p: vec3f) -> f32 {
    let radial = length(p.xz);
    let angle = atan2(p.z, p.x);
    let k = round(angle * (14.0 / TAU));
    let seed = hash21(vec2f(k + 7.0 - 14.0 * floor((k + 7.0) / 14.0), 3.8));
    let u = spin(-k * TAU / 14.0) * p.xz;
    let v = vec2f(u.x - (2.55 + 0.34 * p.y + 0.27 * seed), u.y);
    let side = max(max(abs(v.x), abs(v.y)), dot(abs(v), vec2f(0.80, 0.64)));
    let edge = side - (0.46 + 0.13 * seed - p.y * 0.19);
    let bevel = p.y - (0.55 + 1.71 * seed) + v.x * 0.73 + (seed - 0.4) * v.y;
    let rock = max(edge, bevel * 0.70);
    let shelf = max(abs(radial - 2.53) - 0.75 + p.y + 0.12*sin(16.0*angle) + 0.06*sin(39.0*angle), p.y - 0.26 - 0.11 * sin(19.0 * angle));
    return min(rock, shelf) * 0.56;
}

fn rock_normal(p: vec3f) -> vec3f {
    let e = vec2f(0.005, -0.005);
    return normalize(e.xyy * basalt(p+e.xyy) + e.yyx * basalt(p+e.yyx)
                     + e.yxy * basalt(p+e.yxy) + e.xxx * basalt(p+e.xxx));
}

fn lava(p: vec3f, rd: vec3f, t: f32, solid: bool) -> vec3f {
    let r = length(p.xz);
    if r > 8.0 { return studio(rd); }
    let v = fbm3(3.7 * p + vec3f(2.2));
    let stone = vec3f(0.078, 0.052, 0.058) * (0.35 + v);
    let ember = vec3f(1.0, 0.093, 0.008);
    let yellow = vec3f(1.0, 0.60, 0.057);
    let flicker = 0.90 + 0.31 * noise3(p + vec3f(0.0, t*3.4, 0.0));
    let seam = abs(fbm3(1.8 * p) - 0.52 + (v - 0.5) * 0.26);
    if solid {
        let n = rock_normal(p);
        let grain = noise3(p*21.0) - 0.5;
        let light = normalize(vec3f(0, 2.4, 0)-p);
        let illumination = max(dot(n, light) + 0.18*grain, 0.0);
        let glare = pow(max(dot(reflect(rd, n), light), 0.0), 6.0);
        let veins = (1.0 - smoothstep(0.002, 0.030, seam)) * smoothstep(0.20, 0.7, v);
        let lip = pow(1.0 - clamp(dot(-rd, n), 0.0, 1.0), 3.0);
        var c = stone * (0.61 + grain) + vec3f(0.25,0.31,0.45)*max(0.0,dot(n,normalize(vec3f(-0.8,0.6,-0.6)))) * v;
        c += ember * (illumination*illumination*0.75 + 0.29*lip + 0.49*glare) * (0.29 + v) * flicker;
        c += vec3f(1.0,0.36,0.045) * (0.25 * glare + 0.47 * exp(-seam*24.0)) * illumination;
        return c + mix(ember, yellow, illumination) * veins * (1.0 - smoothstep(0.0,1.5,p.y));
    }
    let a = atan2(p.z,p.x);
    let ruptures = abs(sin(a*10.0 + 1.7 * v + r * 1.9));
    let crust = 1.0 - smoothstep(0.03, 0.13, ruptures);
    let molten = (1.0 - smoothstep(2.83, 4.27, r + 0.55*v)) * crust;
    let floor = (studio(rd) + stone * 0.84) * (0.32 + 0.67*smoothstep(2.7,3.8,r));
    let pool = mix(ember, yellow, smoothstep(0.34,0.74, v + 0.24 * sin(r*9.0 - t*5.0 + a*3.0)));
    var c = mix(floor, pool * 1.4, 1.0 - smoothstep(1.9,2.3,r));
    c += ember * (0.83 * molten + exp(-0.56 * (r-2.6)*(r-2.6)) * (0.12+v*0.17)) * flicker;
    return mix(c, studio(rd), smoothstep(3.8,6.0,r));
}

// Swirl a plume and two detached sheets around a meandering hot core.
// The noise is advected vertically in a rotating coordinate system.
fn plume(p: vec3f, time: f32) -> vec4f {
    let h = p.y / 7.3;
    let wind = vec2f(sin(5.0*h - time*2.1), cos(6.0*h - time*1.7));
    let xy = p.xz - (wind + vec2f(0.62,0.1))*h*0.69;
    let q = spin(6.8*h - time*2.72) * xy;
    let drift = vec3f(q.x, p.y - time*4.8, q.y);
    let e = vec2f(noise3(drift*1.22),noise3(drift.zxy*1.22+vec3f(4.7,1.0,13.1))) - 0.5;
    let s = q + (1.2 - h*0.42)*e;
    let turbulence = fbm3(2.15 * drift + vec3f(e.x, 0.3*time, e.y) * 1.2) - 0.5;
    let band = 0.58 + 0.28*sin(6.7*h+1.4*time) + 0.17*sin(h*14.0 - 2.1*time);
    let filaments = noise3(drift*7.9 + vec3f(e.x*3.0,1.5*turbulence,e.y*3.0)) - 0.5;
    let core = 1.14 - 1.09*h - length(s*vec2f(0.8,1.25)) + 0.11*band;
    let jet = 0.47 - 0.56*h - length(vec2f(abs(s.x) - 1.47 + 0.58*h, s.y*(1.0-0.4*h)));
    let body = max(core, jet + 0.08*band);
    let hot = body + 1.33*turbulence + 0.69*exp(-h*11.0) + filaments * 0.20;
    let sheet = exp(-142.0*(hot-0.055)*(hot-0.055));
    let combustion = smoothstep(-0.06,0.16,hot) * (1.0-smoothstep(0.73,1.06,h));
    let fire = combustion * (1.69+1.74*sheet);
    let temp = smoothstep(-0.01,0.50,hot);
    let hue = vec3f(1.60 + 0.43*sheet, 0.088 + temp*1.05 + sheet*0.13, 0.008 + 0.63*temp*temp*temp);
    let smoke = (1.0-combustion)*smoothstep(-0.23,0.30,hot + 0.13)*0.32
        * smoothstep(0.3,0.8,h)*(1.0-smoothstep(0.84,1.1,h));
    return vec4f(fire*hue + smoke*vec3f(0.34,0.185,0.17),fire+smoke);
}

fn sparks(ro: vec3f, rd: vec3f, limit: f32, t: f32) -> vec3f {
    var light = vec3f(0);
    for (var j = 0; j < 110; j++) {
        let k = f32(j);
        let seed = hash21(vec2f(k,9.1));
        let life = fract(t*(0.49+seed*0.38) + k*0.618034);
        let angle = k * 2.407 + 5.0*life;
        let r = 1.23+1.29*seed + 0.65*life;
        let height = 3.47+4.33*hash21(vec2f(k,19.0));
        let offset = vec3f(r*cos(angle)+life*0.63,0.24+life*height,r*sin(angle))-ro;
        let depth = dot(offset,rd);
        let lateral = offset - rd*depth;
        if depth>limit || dot(lateral,lateral)>0.13 {continue;}
        let tangent = vec3f(-r*sin(angle)*5.0,height,r*cos(angle)*5.0) * (0.004 + 0.009 * seed);
        let v = tangent - rd*dot(tangent,rd);
        let f = clamp(dot(lateral,v) / max(dot(v,v),0.00001),0.0,1.0);
        let d = length(lateral-f*v);
        let burn = (1.0-smoothstep(0.32,1.0,life))*smoothstep(0.0,0.10,life);
        light += vec3f(0.87,0.13+0.43*seed,0.038) * (1.0-0.77*f) * burn
            * (1.94*exp(-3500.0*d*d)+0.63*exp(-36.0*d));
    }
    return light;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = 10.0 * ro;
    var limit = 1000.0;
    if rd.y < -0.0001 {limit = -eye.y/rd.y;}
    let span = boxRange(eye,rd,vec3f(-4.1,0.0,-4.1),vec3f(4.1,2.9,4.1));
    var t = span.x;
    var solid = false;
    for (var i=0; i<70 && t<min(span.y,limit);i++) {
        let p = eye+rd*t;
        let d = basalt(p);
        if d<0.0018 {limit = t; solid=true; break;}
        t += d;
    }
    let bg = lava(eye+rd*limit,rd,time,solid);
    let bounds = boxRange(eye,rd,vec3f(-3.45,0.0,-3.45),vec3f(3.55,8.1,3.45));
    let end = min(limit,bounds.y);
    var light = vec3f(0);
    var trans = 1.0;
    if end>bounds.x {
        let count = min(168.0,ceil((end-bounds.x)/0.039));
        let step = (end-bounds.x)/count;
        // De-correlate adjacent sampling planes to avoid rings at grazing angles.
        let dither = hash21(floor(rd.xy*frame.size*3.55));
        for(var i=0; i<i32(count);i++) {
            let p = eye+rd*(bounds.x+(f32(i)+0.13+0.74*dither)*step);
            if dot(p.xz,p.xz)>11.0 {continue;}
            let gas = plume(p,time);
            let fade = exp(-step*gas.w);
            light += trans * gas.xyz * (1.0-fade) / max(gas.w,0.0001);
            trans *= fade;
            if trans < 0.005 {break;}
        }
    }
    let center = vec3f(0.0,2.52,0.0)-eye;
    let offset = center-rd*dot(rd,center);
    let halo = exp(-dot(offset,offset)*0.12) * select(1.0,0.24,solid);
    let glow = vec3f(0.38,0.105,0.025)*halo;
    let cinders = sparks(eye,rd,limit,time);
    return clamp(light + trans*bg + glow + cinders, vec3f(0), vec3f(1));
}
