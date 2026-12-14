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

const lime = vec3f(0.47,0.98,0.21);
const teal = vec3f(0.047,0.73,0.53);
const lemon = vec3f(1.0,0.79,0.14);
const pool = vec3f(0.036,0.16,0.23);

fn node(index: f32,t: f32) -> vec3f {
    let a = index*fxTau*2.0/5.0+0.24*t;
    return radial(a,2.81,-1.57+0.29*sin(a*2.0+t*2.11));
}

fn path(a: vec3f,b: vec3f,u: f32,k: f32,t: f32) -> vec3f {
    let dir = normalize(b-a);
    let normal = normalize(cross(dir,vec3f(0,1,0)));
    let phase = u*11.61-t*7.21+k*2.094395;
    let swing = sin(3.14159*u);
    let side = normal*(0.42+0.148*cos(phase))*swing;
    let h = (3.82+0.17*sin(phase))*4.0*u*(1.0-u);
    return mix(a,b,u)+vec3f(0,h,0)+side;
}

fn bloom(o: vec3f,d: vec3f,index: f32,age: f32,t: f32,old: vec4f) -> vec4f {
    let start = node(index,t);
    let activation = smoothstep(0.0,0.42,age)*(1.0-smoothstep(1.76,3.48,age));
    let spin = t*1.21+index*2.39;
    let angle = 1.16-0.98*activation;
    let size = 0.73+0.14*activation;
    var img = old;
    for (var i=0;i<6;i++) {
        let a = spin+f32(i)*fxTau/6.0;
        let x = radial(a+1.570796,1,0);
        let y = radial(a,cos(angle),sin(angle));
        let z = cross(x,y);
        let basis = transpose(mat3x3f(x,y,z));
        let p = basis*(o-start-y*size*0.51);
        let ray = basis*d;
        let scale = vec3f(0.234,0.49*size,0.088);
        let hit = oval(p,ray,scale);
        if (hit.w>=img.w) {continue;}
        let q = (p+ray*hit.w)/scale;
        let edge = sq(1.0-abs(dot(ray,hit.xyz)));
        let hue = mix(pool+teal*0.23,lime,activation*(0.78+0.22*q.y));
        let vein = exp(-sq(q.x/0.18));
        let facet = 0.53+0.36*abs(q.z)+0.11*sign(q.x);
        let glow = mix(teal,lemon,activation);
        img=vec4f(hue*facet+glow*(0.84*edge+0.51*vein),hit.w);
    }
    let orb = start+vec3f(0,0.43+0.27*activation,0);
    let hit = oval(o-orb,d,vec3f(0.197,0.28,0.197));
    if (hit.w<img.w) {
        let rim = sq(1.0-abs(dot(d,hit.xyz)));
        img=vec4f(mix(teal,lemon,activation)+vec3f(rim),hit.w);
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o = (ro-fxCenter)*10.0;
    let beat = time*1.19;
    let head = floor(beat);
    let phase = fract(beat);
    var img = vec4f(fxFloor(ro,rd,pool*0.47,0.28),1e4);
    let z = fxPlane(o,rd,vec3f(0,1,0),-2.36);
    for (var i=0;i<5;i++) {
        let f = f32(i);
        let nodePos = node(f,time);
        let age = 5.0*fract((beat-f)/5.0);
        let pulse = exp(-sq((age-0.23)/0.31));
        let base = vec3f(nodePos.x,-2.36,nodePos.z);
        let beam = fxTrail(o,rd,base,nodePos);
        let cone = exp(-sq(beam.x/(0.78-0.43*beam.y)));
        let light = mix(teal,lemon,pulse);
        img=vec4f(img.rgb+light*(0.136*cone+0.23*fxGlow(beam.x,0.063)),img.w);
        if (z>0.0) {
            let q = (o+rd*z-nodePos).xz;
            let r = length(q);
            let ticks = 0.64+0.36*sin(12.0*atan2(q.y,q.x)-4.3*time);
            let ring = fxGlow(r-0.84,0.031)*ticks;
            let wave = fxGlow(r-1.42*min(age,1.0),0.046)*sin(3.14159*min(age,1.0));
            let tint = mix(teal,lemon,pulse);
            img=vec4f(img.rgb+tint*(ring+wave+0.27*exp(-sq(r/0.93))),img.w);
        }
    }
    for (var i=0;i<5;i++) {
        let f = f32(i);
        img=bloom(o,rd,f,5.0*fract((beat-f)/5.0),time,img);
    }
    var rgb = img.rgb;
    for (var j=0;j<3;j++) {
        let index = head-f32(j);
        let start = node(index,time)+vec3f(0,0.57,0);
        let end = node(index+1.0,time)+vec3f(0,0.57,0);
        for (var k=0;k<3;k++) {
            let f = f32(k);
            var last = start;
            var glow = vec3f(0);
            for (var i=1;i<=48;i++) {
                let u = f32(i)/48.0;
                let p = path(start,end,u,f,time);
                let line = fxTrail(o,rd,last,p);
                let v = u+(line.y-1.0)/48.0;
                let age = phase+f32(j)-v;
                if (line.z<img.w && age>=0.0) {
                    let intensity = exp(-1.31*age)*(1.0-smoothstep(1.79,2.24,age));
                    let width = (0.049+0.043*intensity)*(1.0-0.25*f);
                    let band = fxGlow(line.x,width)+0.094*fxGlow(line.x,0.26);
                    let tint = mix(lemon,teal,min(1.0,age+f*0.27));
                    glow=max(glow,tint*band*intensity);
                }
                last=p;
            }
            rgb+=glow;
        }
        if (j==0) {
            let tip = path(start,end,phase,0.0,time);
            let diff = tip-o;
            rgb+=lemon*(fxStar(diff,rd,0.103)+0.27*fxGlow(fxRay(diff,rd),0.51));
        }
        let burst = phase+f32(j);
        if (burst<1.41) {
            for (var i=0;i<26;i++) {
                let f = f32(i);
                let age = burst/1.41;
                let seed = hash21(vec2f(f,9.41));
                let r = age*(0.44+0.74*seed);
                let p = start+radial(f*2.39996,r,(1.28+seed)*4.0*age*(1.0-age));
                let trail = fxTrail(o,rd,p,p-vec3f(0,0.18*seed,0));
                if (trail.z<img.w) {
                    rgb+=mix(lime,lemon,seed)*fxGlow(trail.x,0.023)*sin(3.14159*age);
                }
            }
        }
    }
    return rgb;
}
