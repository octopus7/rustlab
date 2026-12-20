fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

// Intersect a world ray with a scaled local sphere. Return its outward
// unit normal and the entry depth, or a large distance on a miss.
fn oval(o: vec3f, d: vec3f, scale: vec3f) -> vec4f {
    let p = o/scale;
    let v = d/scale;
    let t = -dot(p,v)/dot(v,v);
    let q = p+t*v;
    let k = 1.0-dot(q,q);
    if (k<=0.0) {return vec4f(0,0,0,1e4);}
    let z = t-sqrt(k/dot(v,v));
    return vec4f(normalize((p+z*v)/scale),z);
}

const mint = vec3f(0.082,0.944,0.73);
const gold = vec3f(1.0,0.62,0.13);
const steel = vec3f(0.48,0.66,0.83);
const navy = vec3f(0.071,0.091,0.22);

fn rise(t: f32) -> f32 {
    return smoothstep(0.04,0.96,0.5-0.5*cos(t*1.45));
}

// An oriented ellipsoid carries the local engraving along each limb.
fn plate(o: vec3f,d: vec3f,a: vec3f,b: vec3f,r: vec2f,hue: vec3f,old: vec4f) -> vec4f {
    let y = normalize(b-a);
    let forward = select(vec3f(0,0,1),vec3f(1,0,0),abs(y.z)>0.93);
    let x = normalize(cross(y,forward));
    let z = cross(x,y);
    let axes = mat3x3f(x,y,z);
    let p = transpose(axes)*(o-0.5*(a+b));
    let ray = transpose(axes)*d;
    let size = vec3f(r.x,0.5*length(b-a),r.y);
    let hit = oval(p,ray,size);
    if (hit.w>=old.w) {return old;}
    let q = (p+hit.w*ray)/size;
    let n = axes*hit.xyz;
    let line = abs(abs(q.y)-0.59);
    let band = 1.0-smoothstep(0.053,0.097,line);
    let metal = fxBrass(n,d,mix(hue,gold,band));
    let edge = sq(1.0-abs(dot(n,d)));
    return vec4f(metal+mint*edge*0.23,hit.w);
}

fn helm(o: vec3f,d: vec3f,head: vec3f,up: vec3f,old: vec4f) -> vec4f {
    let z = cross(vec3f(1,0,0),up);
    let basis = transpose(mat3x3f(vec3f(1,0,0),up,z));
    let ray = basis*d;
    let p = basis*(o-head);
    let hit = oval(p,ray,vec3f(0.414,0.519,0.436));
    if (hit.w>=old.w) {return old;}
    let q = p+ray*hit.w;
    let n = transpose(basis)*hit.xyz;
    let ridge = abs(q.x);
    let trim = min(ridge,abs(q.y-0.122));
    let tint = mix(steel,gold,1.0-smoothstep(0.036,0.063,trim));
    var rgb = fxBrass(n,d,tint);
    if (q.z>0.13) {
        let visor = max(abs(q.y-0.026-0.097*ridge)-0.064,ridge-0.349);
        let grate = max(abs(q.x)-0.21,abs(q.y+0.21)-0.114);
        let groove = abs(fract(q.x/0.107+0.5)-0.5);
        if (grate<0.0 && groove<0.19) {rgb=navy*0.46;}
        if (visor<0.0) {rgb=navy+mint*1.42*exp(-sq((q.y-0.038)/0.032));}
    }
    return vec4f(rgb,hit.w);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.55*sin(time*1.57));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let s = rise(time);
    let floorY = -2.69;
    let hover = 0.53*s*s*s;
    let pelvis = vec3f(0,floorY+1.03+1.13*s+hover,-0.18+0.18*s);
    let angle = 0.62-0.77*s;
    let up = vec3f(0,cos(angle),sin(angle));
    let front = vec3f(0,-sin(angle),cos(angle));
    let neck = pelvis+up*1.31;
    let head = neck+0.51*up+0.059*front;
    let center = pelvis+up*0.89+front*0.454;
    var result = vec4f(studio(rd),1e4);
    result=plate(o,d,pelvis-up*0.27,pelvis+up*0.61,vec2f(0.57,0.38),navy,result);
    result=plate(o,d,pelvis+up*0.15,neck+up*0.18,vec2f(0.71,0.439),steel,result);
    result=plate(o,d,neck-up*0.12,neck+up*0.29,vec2f(0.37,0.31),navy,result);
    result=helm(o,d,head,up,result);
    result=plate(o,d,head+up*0.38,head+up*0.77-front*0.26,vec2f(0.088,0.17),mint,result);
    for (var i=-1;i<=1;i+=2) {
        let side = f32(i);
        let across = vec3f(side,0,0);
        let hip = pelvis+across*0.298;
        let ankle = vec3f(side*0.39,floorY+0.21+hover,side*(1.16-0.96*s));
        // Two-bone inverse kinematics maintain leg length through the rise.
        let delta = hip-ankle;
        let joint = normalize(vec3f(0,-delta.z,delta.y));
        let knee = 0.5*(hip+ankle)+joint*sqrt(max(0.0,sq(1.019)-0.25*dot(delta,delta)));
        result=plate(o,d,hip+up*0.11,knee,vec2f(0.258,0.276),navy,result);
        result=plate(o,d,knee,ankle-up*0.08,vec2f(0.225,0.216),steel,result);
        result=plate(o,d,knee+vec3f(0,0.27,0.11),knee+vec3f(0,-0.27,0.11),vec2f(0.251,0.214),steel,result);
        result=plate(o,d,ankle-vec3f(0,0.045,0.21),ankle+vec3f(0,-0.047,0.49),vec2f(0.183,0.217),navy,result);
        let shoulder = neck-up*0.27+across*0.673;
        let elbow = shoulder+normalize(across*(0.17+0.74*s)+up*(-0.76+0.88*s)+front*0.26)*0.838;
        let wrist = elbow+normalize(across*(-0.59+1.28*s)+up*(0.06+0.61*s)+front*0.61)*0.773;
        result=plate(o,d,shoulder,elbow+0.13*(elbow-shoulder),vec2f(0.216,0.209),navy,result);
        result=plate(o,d,elbow-0.14*(wrist-elbow),wrist+0.08*(wrist-elbow),vec2f(0.221,0.208),steel,result);
        result=plate(o,d,wrist-up*0.11,wrist+up*0.22+across*0.14,vec2f(0.182,0.155),navy,result);
        result=plate(o,d,shoulder-up*0.29,shoulder+up*0.294,vec2f(0.397,0.398),steel,result);
    }
    var rgb = result.rgb;
    let level = -2.81+5.94*s;
    let beam = fxTrail(o,d,vec3f(0,floorY,0),vec3f(0,3.81,0));
    if (result.w<1e3) {
        let p = o+d*result.w;
        let sweep = p.y-level+0.19*sin(8.6*p.x+time);
        let spirit = 0.5+0.49*noise3(p*4.62+vec3f(time));
        rgb=mix(rgb,navy*spirit+rgb*0.27,smoothstep(0.0,0.37,sweep));
        rgb+=mint*exp(-sq(sweep/0.163));
    } else if (d.y< -0.001) {
        let p = (o+d*(floorY-o.y)/d.y).xz;
        let r = length(p);
        let a = atan2(p.y,p.x);
        let sector = fxFold(fxRotate(time*0.59)*p,8.0);
        let petal = length((sector.xy-vec2f(1.67,0))*vec2f(0.51,1.24))-0.51;
        let arc = fxGlow(r-2.85,0.033)+fxGlow(r-3.14,0.031);
        let ticks = pow(0.5+0.5*cos(64.0*a-time*4.3),9.0)*exp(-sq((r-3.0)/0.081));
        rgb += mint*(0.23*exp(-sq(r/2.56))+0.59*arc+0.42*fxGlow(petal,0.023));
        rgb += gold*ticks;
    }
    let shafts = exp(-sq(beam.x/1.54))*sin(3.14159*beam.y);
    let strength = 0.68+0.32*sin(21.0*beam.x+time*1.78);
    rgb+=mint*shafts*strength*0.29*select(1.0,0.34,result.w<beam.z);
    let heart = mix(vec3f(0,2.97,0.97),center,smoothstep(0.0,0.83,s));
    let gap = heart-o;
    let vis = smoothstep(-0.63,0.03,result.w-dot(gap,d));
    rgb += gold*vis*(fxGlow(fxRay(gap,d),0.241)+fxStar(gap,d,0.102));
    let line = fxTrail(o,d,center,heart);
    if (line.z<result.w+0.061) {rgb+=gold*fxGlow(line.x,0.029);}
    for (var i=0;i<79;i++) {
        let j = f32(i);
        let age = fract(0.38*time+j*0.71827);
        let theta = j*2.397+0.54*age;
        let r = 1.58+1.42*hash21(vec2f(j,73));
        let p = radial(theta,r,floorY+age*6.29);
        let streak=fxTrail(o,d,p,p+vec3f(0,0.061+0.58*sq(sin(j)),0));
        if (streak.z>result.w) {continue;}
        let light = fxGlow(streak.x,0.016+0.007*cos(j))*sin(3.14159*age);
        rgb += mix(mint,gold,0.49+0.48*cos(j*81.21))*light;
    }
    // A ring follows the boundary between dormant and restored armor.
    let strengthRing = 0.36+0.64*sin(s*3.14159);
    var previous = radial(0,1.61,level);
    var band = vec3f(0);
    for (var i=1;i<=64;i++) {
        let a = f32(i)*fxTau/64.0;
        let next = radial(a,1.61,level);
        let arc = fxTrail(o,d,previous,next);
        if (arc.z<result.w) {
            let t = a+(arc.y-1.0)*fxTau/64.0;
            let flare = pow(max(cos(3.0*t-4.81*time),0.0),11.0);
            band=max(band,mix(mint,gold,flare)*fxGlow(arc.x,0.022+0.043*flare));
        }
        previous=next;
    }
    return rgb+band*strengthRing;
}
