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

const dawn = vec3f(1.0,0.394,0.091);
const amber = vec3f(1.0,0.743,0.239);
const indigo = vec3f(0.106,0.119,0.324);
const dusk = vec3f(0.55,0.141,0.91);

fn meridian(k: f32) -> vec3f {
    let hues = array<vec3f,7>(vec3f(1,0.04,0.08),dawn,amber,vec3f(0.09,0.92,0.32),vec3f(0.08,0.71,0.97),vec3f(0.17,0.25,1),dusk);
    return hues[u32(k)];
}

fn limb(o: vec3f,d: vec3f,a: vec3f,b: vec3f,w: vec2f,hue: vec3f,old: vec4f) -> vec4f {
    let y = normalize(b-a);
    let axis = select(vec3f(0,0,1),vec3f(1,0,0),abs(y.z)>0.914);
    let x = normalize(cross(y,axis));
    let z = cross(x,y);
    let basis = mat3x3f(x,y,z);
    let p = transpose(basis)*(o-0.5*(a+b));
    let ray = transpose(basis)*d;
    let size = vec3f(w.x,0.5*length(b-a),w.y);
    let hit = oval(p,ray,size);
    if (hit.w>=old.w) {return old;}
    let q = (p+hit.w*ray)/size;
    let n = basis*hit.xyz;
    let light = 0.59+0.28*n.y+0.17*n.z-0.18*n.x;
    let edge = pow(1.0-abs(dot(d,n)),2.4);
    let silk = 0.073*sin(24.1*q.y+3.4*abs(q.x));
    let sheen = pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.62,0.41,0.45)))),21.0);
    let band = exp(-sq((abs(q.y)-0.754)/0.043));
    var rgb = hue*(light+silk);
    rgb+=amber*(0.47*edge+0.49*sheen+0.29*band);
    return vec4f(rgb,hit.w);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.76*sin(1.52*time));
    let inhale = 0.5+0.5*sin(1.67*time);
    let height = -0.31+0.57*inhale;
    let o = vec3f(yaw*eye.xz,eye.y-height).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hips = vec3f(0,-1.31,-0.069);
    let chest = vec3f(0,0.37+0.14*inhale,0);
    let face = chest+vec3f(0,0.94,0.041);
    var img = vec4f(fxFloor(ro,rd,dusk*0.24,0.26),1e4);
    img=limb(o,d,hips-vec3f(0,0.29,0),chest+vec3f(0,0.28,0),vec2f(0.674,0.41+0.076*inhale),mix(indigo,dawn,0.39),img);
    img=limb(o,d,hips-vec3f(0,0.31,0),hips+vec3f(0,0.51,0),vec2f(0.86,0.53),indigo,img);
    img=limb(o,d,chest-vec3f(0,0.12,0),face,vec2f(0.32,0.31),indigo,img);
    img=limb(o,d,face+vec3f(0,0.39,-0.071),face+vec3f(0,1.07,-0.091),vec2f(0.33),indigo,img);
    let head = oval(o-face,d,vec3f(0.61,0.711,0.626));
    if (head.w<img.w) {
        let p = o+head.w*d-face;
        let n = head.xyz;
        let rim = sq(1.0-abs(dot(n,d)));
        let eyeArc = abs(p.y+0.093-2.73*sq(abs(p.x)-0.249));
        let lid = max(eyeArc,abs(abs(p.x)-0.249)-0.109);
        let bead = abs(p.x)+abs(p.y-0.21)*0.71;
        var rgb=indigo*(0.57+0.27*n.y-0.13*n.x)+amber*0.47*rim;
        if (p.z>0.0) {
            rgb+=amber*(fxGlow(lid,0.019)+fxGlow(bead,0.068));
        }
        rgb+=dawn*fxGlow(p.y-0.423,0.029);
        img=vec4f(rgb,head.w);
    }
    for (var i=-1;i<=1;i+=2) {
        let s = f32(i);
        let knee = vec3f(s*1.59,-1.27,0.51);
        let ankle = vec3f(-0.63*s,-1.14+0.21*s,0.93);
        let shoulder = chest+vec3f(s*0.52,-0.14,0.012);
        let elbow = vec3f(0.94*s,-0.48,0.13);
        let hand = vec3f(1.57*s,-0.69+0.26*inhale,0.59);
        img=limb(o,d,hips-vec3f(0.199*s,0,0),knee+vec3f(0.32*s,0,0),vec2f(0.34,0.35),indigo,img);
        img=limb(o,d,knee+vec3f(0.24*s,0,0),ankle-vec3f(0.08*s,0,0),vec2f(0.253,0.267),indigo,img);
        img=limb(o,d,ankle+vec3f(0.11*s,0,0),ankle-vec3f(0.57*s,0.02,0.17),vec2f(0.163,0.17),dawn,img);
        img=limb(o,d,shoulder+vec3f(-0.12*s,0.21,0),elbow-vec3f(0,0.28,0),vec2f(0.313,0.29),dawn,img);
        img=limb(o,d,elbow-vec3f(0.19*s,0,0.11),hand,vec2f(0.174,0.181),indigo,img);
        img=limb(o,d,hand-vec3f(0.25*s,0,0),hand+vec3f(0.36*s,0.11,0),vec2f(0.108,0.194),indigo,img);
    }
    var rgb = img.rgb;
    let halo = vec3f(0,0.31,-0.88);
    let z = fxPlane(o-halo,d,vec3f(0,0,1),0);
    if (z>0.0 && z<img.w) {
        let q = (o+z*d-halo).xy;
        let r = length(q);
        let p = fxFold(fxRotate(time*0.19)*q,16.0);
        let petal = length((p.xy-vec2f(2.12,0))*vec2f(0.48,1.0))-0.297;
        let signs = fxFold(fxRotate(-time*0.24)*q,32.0);
        let jewel = abs(signs.x-2.93)+abs(signs.y)*1.23;
        let bands = fxGlow(r-2.39,0.027)+0.61*fxGlow(r-2.77,0.016);
        rgb += amber*(0.51*bands+0.61*fxGlow(jewel-0.086,0.026)+0.56*fxGlow(petal,0.019));
        rgb += dawn*0.19*exp(-sq(r/2.17));
    }
    for (var i=0;i<7;i++) {
        let f = f32(i);
        let locations = array<vec2f,7>(vec2f(-0.60,0.61),vec2f(-0.27,0.53),vec2f(0.07,0.51),
            vec2f(0.42,0.48),vec2f(0.8,0.485),vec2f(face.y+0.22,0.69),vec2f(face.y+1.12,0.31));
        let h = locations[i].x;
        let depth = locations[i].y;
        let point = vec3f(0,h,depth);
        let color = meridian(f);
        let phase = fract(time*0.42-0.116*f);
        let pulse = exp(-sq((phase-0.13)/0.106));
        let opacity = smoothstep(-0.27,0.036,img.w-dot(point-o,d));
        if (opacity>0.0) {
            let distance = fxRay(point-o,d);
            rgb+=color*opacity*(fxGlow(distance,0.091)*0.91+pulse*fxStar(point-o,d,0.061)+0.17*fxGlow(distance,0.18));
        }
    }
    for (var i=0;i<62;i++) {
        let j=f32(i);
        let u=fract(time*0.23+j*0.75483);
        let p=radial(j*2.398+u*2.74,1.93+1.29*hash21(vec2f(j,7)),u*5.78-2.79);
        if (dot(p-o,d)<img.w) {
            rgb+=mix(dusk,amber,u)*fxGlow(fxRay(p-o,d),0.019+0.028*sq(cos(j)))*sin(3.14159*u);
        }
    }
    for (var j=0;j<2;j++) {
        let age = fract(time*0.37+0.5*f32(j));
        let center = vec3f(0,-1.72-1.03*age,0);
        var last = center+radial(0.0,0.24+2.31*age,0);
        var light = 0.0;
        for (var i=1;i<=48;i++) {
            let p = center+radial(f32(i)*fxTau/48.0,0.24+2.31*age,0);
            let line = fxTrail(o,d,last,p);
            if (line.z<img.w) {light=max(light,fxGlow(line.x,0.041));}
            last=p;
        }
        rgb+=mix(amber,dusk,age)*light*sin(age*3.14159)*0.69;
    }
    return rgb;
}
