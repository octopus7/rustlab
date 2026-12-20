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

const turquoise = vec3f(0.18,0.98,0.83);
const sky = vec3f(0.11,0.42,0.96);
const blush = vec3f(1.0,0.17,0.52);
const gold = vec3f(1.0,0.67,0.16);

fn hatch(t: f32) -> f32 {
    return smoothstep(-0.91,0.93,sin(t*1.57-1.17));
}

fn husk(p: vec3f,t: f32) -> vec3f {
    let angle = 0.71*hatch(t);
    let q = fxRotate(angle)*vec2f(abs(p.x),p.y+2.41);
    return vec3f(q.x,q.y-1.84,p.z);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let q = husk(p,t);
    let ell = length(q*vec3f(1.0,0.681,1.0))-1.33+0.094*q.y;
    let edge = -q.x+0.026*sin(q.y*9.31);
    return vec2f(0.71*max(abs(ell)-0.057,edge),1);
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

fn butterfly(o: vec3f,d: vec3f,t: f32,id: f32,scale: f32,old: vec4f) -> vec4f {
    let angle = id*2.39996+t*0.67;
    let age = fract(id*0.43587+0.24987*t+0.156);
    let envelope = sin(3.14159*age);
    let pos = radial(angle,(1.09+1.65*age)*hatch(t)+0.87*age,0.26+3.09*age+0.21*sin(t*3.21+id));
    let size = max(0.002,scale*envelope*(0.43+0.57*hatch(t)));
    let yaw = fxRotate(angle+0.87*sin(t+id));
    let q = vec3f(yaw*(o.xz-pos.xz),o.y-pos.y).xzy/size;
    let ray = vec3f(yaw*d.xz,d.y).xzy;
    let bounds = fxBall(q,ray,1.46);
    if (bounds.x>bounds.y) {return old;}
    let body = oval(q,ray,vec3f(0.092,0.51,0.093));
    var img = old;
    if (body.w<1e3 && body.w*size<img.w) {
        img=vec4f(gold*(0.67+0.22*body.y),body.w*size);
    }
    for (var i=-1;i<=1;i+=2) {
        let s = f32(i);
        let flap = 0.39+0.75*sin(16.28*t+id);
        let axis = vec3f(s*cos(flap),0,sin(flap));
        let up = vec3f(0,1,0);
        let n = cross(axis,up);
        let z = fxPlane(q,ray,n,0);
        if (z<0.0 || z*size>=img.w) {continue;}
        let p = q+ray*z;
        let uv = fxRotate(s*0.21*sin(2.03*t+id))*vec2f(dot(p,axis),p.y);
        let top = fxRotate(-0.71)*(uv-vec2f(0.55,0.29));
        let low = fxRotate(0.51)*(uv-vec2f(0.41,-0.28));
        let r = min(length(top/vec2f(0.71,0.324)),length(low/vec2f(0.47,0.332)));
        if (r>1.0 || uv.x<0.0) {continue;}
        let veins = pow(abs(sin(atan2(uv.y,uv.x)*11.0)),8.0);
        let spot = length(uv-vec2f(0.731,0.451));
        let hue = mix(blush,gold,0.51+0.49*cos(id*2.71));
        let edge = smoothstep(0.75,0.83,r);
        var rgb = mix(hue*(1.19-0.29*veins),vec3f(0.119,0.057,0.22),edge);
        rgb+=gold*(exp(-sq((spot-0.12)/0.031))+0.87*pow(r,21.0));
        img=vec4f(rgb,z*size);
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.79*sin(1.28*time));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let hit = trace(o,d,time,vec3f(3.69,3.31,1.67));
    let open = hatch(time);
    var img = vec4f(fxFloor(ro,rd,sky*0.32,0.27),hit.x);
    let core = vec3f(0,-0.53+0.93*open,0);
    if (hit.y>0.0) {
        let p = o+d*hit.x;
        let q = husk(p,time);
        let n = normal(p,time);
        let a = atan2(q.z,q.x);
        let weave = 0.5+0.5*cos(11.0*a+38.17*q.y+2.73*sin(3.1*q.y));
        let warp = 0.5+0.5*cos(8.0*a-16.23*q.y+1.37*sin(7.19*q.y));
        let fiber = max(pow(weave,4.0),pow(warp,7.0));
        let pulse = 0.5+0.5*cos(4.2*q.y-time*5.71);
        let rim = sq(1.0-abs(dot(d,n)));
        let light = max(0.0,dot(n,normalize(core-p)));
        let tint = mix(sky,turquoise,0.49+0.45*sin(q.y*1.67+a*2.0));
        var rgb = tint*(0.22+0.27*fiber+0.28*pulse+0.13*n.y);
        rgb+=vec3f(0.74,0.94,1.0)*(0.22*fiber+0.56*rim);
        rgb+=gold*(0.21*light+0.49*fxGlow(q.x,0.041));
        img=vec4f(rgb,hit.x);
    }
    for (var i=0;i<8;i++) {
        let s = f32(i);
        img=butterfly(o,d,time,s,0.57+0.19*hash21(vec2f(s,31.9)),img);
    }
    var rgb = img.rgb;
    let sun = core-o;
    let visible = smoothstep(-1.41,0.42,img.w-dot(sun,d));
    rgb += gold*visible*(fxGlow(fxRay(sun,d),0.41)+fxStar(sun,d,0.119));
    for (var i=0;i<57;i++) {
        let j=f32(i);
        let u=fract(0.32*time+j*0.61803);
        let p=radial(j*3.47+u*2.46,1.64+0.41*cos(j)+1.17*open*u,u*5.86-2.49);
        if (dot(p-o,d)>img.w) {continue;}
        let hue=mix(turquoise,gold,u);
        rgb += hue*fxGlow(fxRay(p-o,d),0.021+0.039*hash21(vec2f(j,73.1)))*sin(3.14159*u);
    }
    return rgb;
}
