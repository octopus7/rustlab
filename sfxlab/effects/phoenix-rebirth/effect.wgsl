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

const ember = vec3f(0.95,0.074,0.024);
const sun = vec3f(1.0,0.73,0.135);
const wine = vec3f(0.24,0.009,0.094);

// Longitudinal and transverse coordinates follow each articulated plume.
fn vane(eye: vec3f, rd: vec3f, a: vec3f, b: vec3f, width: f32, tint: f32, twist: f32, old: vec4f) -> vec4f {
    let axis = normalize(b-a);
    let across = normalize(cross(axis,vec3f(sin(twist),0.21,cos(twist))));
    let up = cross(axis,across);
    let basis = transpose(mat3x3f(across,up,axis));
    let p = basis*(eye-(a+b)*0.5);
    let d = basis*rd;
    let radii = vec3f(width,width*0.29,length(b-a)*0.517);
    let hit = oval(p,d,radii);
    if (hit.w>=old.w) {return old;}
    let q = (p+hit.w*d)/radii;
    let v = 0.5+0.5*q.z;
    let rib = exp(-sq((q.x+0.19*sin(3.14159*v))*12.0));
    let thread = pow(0.5+0.5*cos((v-0.087*abs(q.x))*104.0),6.0);
    let gloss = 1.0-abs(dot(hit.xyz,d));
    let heat = mix(wine,ember,smoothstep(0.0,0.73,v+0.23*tint));
    let yellow = mix(heat,sun,smoothstep(0.56,1.16,v+0.26*tint));
    var rgb = yellow*(0.72+0.29*abs(q.y)+0.145*thread);
    rgb += sun*(0.50*rib*(1.0-v)+0.29*gloss+0.23*v*v);
    return vec4f(rgb,hit.w);
}

fn body(eye: vec3f, rd: vec3f, pos: vec3f, size: vec3f, hue: vec3f, old: vec4f) -> vec4f {
    let hit = oval(eye-pos,rd,size);
    if (hit.w>=old.w) {return old;}
    let n = hit.xyz;
    let glow = pow(1.0-abs(dot(n,rd)),2.0);
    let p = (eye-pos+rd*hit.w)/size;
    let scales = pow(0.5+0.5*sin(24.0*p.y+2.0*cos(atan2(p.x,p.z)*8.0)),4.0);
    var rgb = hue*(0.78+0.24*n.y-0.19*n.x+0.08*scales);
    rgb += sun*(0.39*glow+0.43*pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.61,0.76,0.32)))),19.0));
    return vec4f(rgb,hit.w);
}

fn tail(u: f32, index: f32, t: f32, h: f32) -> vec3f {
    let fan = index*0.68*u;
    let wave = 0.36*u*sin(t*3.46-7.19*u+index);
    let rise = (-2.43-h+0.21*abs(index))*u;
    return vec3f(fan+wave,-0.39+rise+0.18*sin(6.28*u),-0.18-1.29*u+0.48*u*cos(index*1.62+5.21*u-t*2.19));
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let h = 0.29+0.51*sin(time*1.63);
    let yaw = fxRotate(-0.21+0.27*sin(time*1.19));
    let o = vec3f(yaw*eye.xz,eye.y-h).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    var img = vec4f(fxFloor(ro,rd,ember*0.43,0.27),1e4);
    for (var side=-1;side<=1;side+=2) {
        let s = f32(side);
        for (var j=0;j<3;j++) {
            let layer = f32(j);
            for (var i=0;i<13;i++) {
                let f = f32(i)/12.0;
                let phase = 2.74*time-f*1.05;
                let lift = 0.66*sin(phase);
                let fold = 0.24+0.44*cos(phase);
                let root = vec3f(s*(0.31+0.89*sq(1.0-f)),0.19+0.76*(1.0-f)+lift*0.36,0.04-f*0.66+0.13*layer);
                let x = 3.77-2.69*pow(f,1.81);
                let y = 2.35-3.47*f+lift;
                let tip = vec3f(s*x*cos(fold),y,x*sin(fold)-1.1*f);
                let end = mix(tip,root,layer*0.255)+vec3f(0,0.02,0.093)*layer;
                img = vane(o,d,root,end,0.243-0.025*layer,0.23+0.32*layer,-s*fold,img);
            }
        }
        img = vane(o,d,vec3f(0.06*s,0.23,-0.14),vec3f(1.47*s,0.39+0.21*sin(time*2.74),-0.61),0.43,0.61,s*0.18,img);
        img = vane(o,d,vec3f(0.06*s,0.13,0.07),vec3f(1.71*s,1.22+0.32*sin(time*2.74),0.48*cos(time*2.74)),0.39,0.97,s*0.18,img);
    }
    img = body(o,d,vec3f(0,0.22,-0.04),vec3f(0.48,0.82,0.49),ember,img);
    img = body(o,d,vec3f(0,0.84,0.16),vec3f(0.31,0.63,0.33),mix(ember,sun,0.50),img);
    for (var j=-2;j<=2;j++) {
        let k = f32(j);
        let root = vec3f(0.069*k,0.71,0.46);
        let tip = vec3f(0.213*k,-0.61+0.21*abs(k),0.38-0.065*abs(k));
        img = vane(o,d,root,tip,0.145,1.26,-0.2*k,img);
    }
    let head = vec3f(-0.092,1.44+0.061*sin(time*3.26),0.34);
    for (var i=-1;i<=1;i++) {
        let j = f32(i);
        let end = head+vec3f(0.46+0.34*j,1.24-0.32*abs(j),-0.81+0.12*sin(time*3.41+j));
        img = vane(o,d,head,end,0.103,0.88,0.0,img);
    }
    img = body(o,d,head,vec3f(0.364,0.319,0.423),sun,img);
    img = vane(o,d,head+vec3f(-0.11,0,0.17),head+vec3f(-0.59,-0.19,0.84),0.118,0.72,0.0,img);
    for (var i=-1;i<=1;i+=2) {
        let s = f32(i);
        let look = normalize(vec3f(-0.35+0.70*s,0.15,0.56+0.35*s));
        let pos = head+look*vec3f(0.338,0.296,0.393);
        img = body(o,d,pos,vec3f(0.079),wine*0.38,img);
        img = body(o,d,pos+look*0.063+vec3f(0,0.017,0),vec3f(0.029),vec3f(1.7,1.4,0.52),img);
    }
    var rgb = img.rgb;
    for (var i=-2;i<=2;i++) {
        let j = f32(i);
        var last = tail(0.0,j,time,h);
        var light = vec3f(0);
        for (var k=1;k<=18;k++) {
            let u = f32(k)/18.0;
            let point = tail(u,j,time,h);
            let hit = fxTrail(o,d,last,point);
            if (hit.z<img.w) {
                let w = 0.034+0.129*(1.0-u)+0.089*exp(-sq((u-0.83)/0.089));
                let heat = mix(ember,sun,0.38+0.37*sin(u*12.0+time*4.1+j));
                light = max(light,heat*fxGlow(hit.x,w)+sun*0.51*fxGlow(hit.x,w*0.29));
            }
            last = point;
        }
        rgb += light*(0.74-0.078*abs(j));
    }
    rgb += ember*0.26*exp(-sq(fxRay(o,d)/2.35));
    for (var i=0;i<115;i++) {
        let j = f32(i);
        let u = fract(time*0.36+j*0.75487);
        let seed = hash21(vec2f(j,8.0));
        let pos = radial(j*2.39+1.5*u,0.27+seed*2.46+0.69*sin(u*3.1),-2.94+u*(4.12+seed*2.21));
        let hit = fxTrail(eye,rd,pos,pos+vec3f(0.06*sin(j),0.031+0.135*seed,0.0));
        if (hit.z<img.w) {
            rgb += mix(sun,ember,u)*fxGlow(hit.x,0.013+0.015*seed)*sin(3.14159*u);
        }
    }
    return rgb;
}
