fn polar(a: f32) -> vec2f {
    return vec2f(cos(a), sin(a));
}

fn up(xz: vec2f, y: f32) -> vec3f {
    return vec3f(xz.x, y, xz.y);
}

fn sq(x: f32) -> f32 {
    return x*x;
}

fn sphere(eye: vec3f, ray: vec3f, center: vec3f, radius: f32) -> vec2f {
    let q = center - eye;
    let h = dot(q, ray);
    let delta = radius*radius - l2(q - ray*h);
    let s = sqrt(max(delta, 0.0));
    return vec2f(h-s, h+s);
}

fn l2(v: vec3f) -> f32 {
    return dot(v, v);
}

fn glow(eye: vec3f, ray: vec3f, stop: f32, pos: vec3f, r: f32) -> f32 {
    let p = pos-eye;
    let t = dot(p,ray);
    let d = p-ray*t;
    return exp(-dot(d,d)/(r*r)) * smoothstep(-1.15,0.45,(stop-t)/r);
}

// Project a glowing, finite 3D filament onto this camera ray.
fn streak(eye: vec3f, rd: vec3f, stop: f32, a: vec3f, b: vec3f, width: f32) -> f32 {
    let origin = a-eye;
    let axis = b-a;
    let v = axis-rd*dot(axis,rd);
    let u = origin-rd*dot(origin,rd);
    let h = clamp(-dot(u,v)/max(dot(v,v), 1e-7), 0.0, 1.0);
    let d = u+v*h;
    let depth = dot(origin+axis*h,rd);
    if (depth < 0.0 || depth > stop || dot(d,d) > 30.0*width*width) { return 0.0; }
    let f = dot(d,d)/(width*width);
    return exp(-f)+0.17*exp(-0.11*f);
}

fn eyeWorld(ro: vec3f) -> vec3f {
    return 10.0*ro - vec3f(0, 3, 0);
}

// Front and rear shell crossings have different opacity. Sample
// the latitude bands independently to keep complete cells around the seam.
fn shell(n: vec3f, rd: vec3f, time: f32, impact_dir: vec3f, radius: f32) -> vec4f {
    let longitude = atan2(n.z,n.x)*0.15915494+0.5;
    let v = asin(clamp(n.y,-1.0,1.0))*5.89;
    let row = min(9.0,floor(v*1.1547005));
    // The Voronoi edge is halfway to the second nearest seed. This
    // avoids open cracks as the cell count decreases towards the pole.
    var best = vec3f(10.0);
    for (var k=-1; k<=2; k++) {
        let j = clamp(row+f32(k), 0.0, 10.0);
        if (row+f32(k)!=j) { continue; }
        let count = select(max(1.0,round(36.0*cos(j*0.147))),36.0,j<=4.0);
        let u = longitude*count-fract(j*0.5);
        let x = select(abs(fract(u+0.5)-0.5),0.0,j==10.0);
        let y2 = sq(v-select(0.8660254*j,9.23,j==10.0));
        let first = x*x+y2;
        let second = select(sq(1.0-x)+y2,10.0,j==10.0);
        if (first < best.x) {
            best = vec3f(first,min(second,best.x),j);
        } else {
            best.y = min(best.y,first);
        }
    }
    let pulse = length(n-impact_dir)*radius;
    let wave = exp(-sq((pulse-4.5*fract(time*0.66))/0.19))*(1.0-smoothstep(0.71,1.0,fract(time*0.66)));
    let impact = exp(-0.95*pulse*pulse)*exp(-5.5*fract(time*0.66));
    let border = exp(-sq((best.y-best.x)*6.9));
    let sheen = pow(1.0-abs(dot(n,rd)),2.0);
    let flare = pow(max(0.0,cos(v*1.36-2.47*time)),9.0);
    let ledge = exp(-sq(n.y*16.0));
    let gold = vec3f(1.0,0.52,0.055);
    var color = vec3f(0.37,0.122,0.021)*(0.19+sheen+0.086*sin(6.17*best.z));
    color += gold*(0.54*sheen+0.34*flare+0.81*ledge);
    color += gold*border*(0.38+0.61*sheen+0.53*flare);
    color += vec3f(1.0,0.93,0.56)*(wave*(border+0.31)+2.65*impact);
    return vec4f(color,0.17+0.41*border+0.38*sheen);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = eyeWorld(ro);
    let origin = vec3f(0,-1.62,0);
    let radius = 3.47+0.061*sin(3.2*time);
    let span = sphere(eye,rd,origin,radius);
    let shot = floor(time*0.66);
    let impact_dir = normalize(vec3f(0.64*sin(shot*2.217+1.65),0.73+0.19*cos(shot*1.27),0.82));
    let gold = vec3f(1.0,0.48,0.05);
    var rgb = studio(rd);
    if (rd.y < -0.0001) {
        let p = eye-rd*(eye.y-origin.y)/rd.y;
        let r = length(p.xz);
        let a = atan2(p.z,p.x)+time*0.243;
        let cells = abs(fract(a*5.72958)-0.5);
        let ring1 = exp(-sq((r-radius)*12.0));
        let ring2 = exp(-sq((r-radius-0.49)*26.0));
        let glyph = exp(-sq((cells*0.23+abs(r-radius-0.25)-0.084)*46.0));
        rgb += gold*(1.7*ring1 + 1.14*ring2 + 1.28*glyph + 0.23*exp(-sq((r-radius)*1.36)));
        rgb += gold*0.18*exp(-sq(r/2.26));
    }
    if (span.y>span.x) {
        let n2 = (eye+rd*span.y-origin)/radius;
        if (n2.y>0.0) {
            let back = shell(n2,rd,time,impact_dir,radius);
            rgb = rgb*(1.0-0.29*back.w)+0.29*back.xyz;
        }
        let n = (eye+rd*span.x-origin)/radius;
        if (n.y>0.0) {
            let front = shell(n,rd,time,impact_dir,radius);
            rgb = rgb*(0.59-0.48*front.w)+front.xyz;
        }
    }
    let hit = origin+impact_dir*radius;
    let spark_age = fract(time*0.66);
    rgb += gold*glow(eye,rd,1e4,hit,0.95)*exp(-4.0*spark_age);
    for (var i=0; i<32; i++) {
        let s = f32(i);
        let speed = hash21(vec2f(s,11.42));
        let offset = up(polar(2.3999*s)*(1.2+3.67*speed),1.9+3.09*speed);
        let start = hit+offset*spark_age-vec3f(0,5.9*sq(spark_age),0);
        let end = start-(offset-vec3f(0,11.8*spark_age,0))*0.044;
        rgb += vec3f(1.0,0.91,0.54)*streak(eye,rd,1e4,start,end,0.023+0.014*speed)*exp(-2.28*spark_age)*(1.0-smoothstep(0.74,1.0,spark_age));
    }
    return rgb;
}
