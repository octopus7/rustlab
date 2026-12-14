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

const pink = vec3f(0.99,0.189,0.42);
const ruby = vec3f(0.61,0.039,0.25);
const ivory = vec3f(1.0,0.81,0.62);
const gold = vec3f(0.98,0.61,0.139);

fn orbit(u: f32,f: f32,t: f32) -> vec3f {
    let turn=t*0.87+u*9.51+f*3.14159;
    let curl=0.5+0.5*sin(1.67*t-2.11*u);
    let r=0.71+1.61*sin(3.14159*u)+0.61*curl;
    let h=-2.64+5.62*u+0.31*sin(2.0*turn);
    return radial(turn,r,h);
}

// Each petal rides the stream tangent. The tip is cut into two lobes and
// the veins spread from the base to the lighter scalloped edge.
fn petal(o: vec3f,d: vec3f,u: f32,f: f32,t: f32,j: f32,old: vec4f) -> vec4f {
    let v=orbit(u,f,t);
    let offset=radial(j*2.39+1.38*t,0.41*sin(j),0.261*cos(3.79*j));
    let p=v+offset;
    let size=(0.31+0.24*hash21(vec2f(j,49.2)))*pow(max(0.0,sin(3.14159*u)),0.47);
    if (size<0.011 || fxRay(o-p,d)>size*1.07) {return old;}
    let axis=normalize(orbit(u+0.009,f,t)-v);
    let side=normalize(cross(axis,radial(j+t*1.72,1.0,sin(j*9.21))));
    let n=cross(axis,side);
    let basis=mat3x3f(side,axis,n);
    let eye=transpose(basis)*(o-p);
    let ray=transpose(basis)*d;
    let r=vec3f(0.71,1.0,0.139)*size;
    let hit=oval(eye,ray,r);
    if (hit.w>=old.w) {return old;}
    let q=(eye+ray*hit.w)/r;
    if (q.y< -0.53 && abs(q.x)>1.87*(1.0+q.y)) {return old;}
    if (q.y>0.77+0.83*abs(q.x)) {return old;}
    let normal=basis*hit.xyz;
    let edge=sq(1.0-abs(dot(normal,d)));
    let veins=pow(0.5+0.5*sin(18.0*q.x/(1.46+q.y)),5.0);
    let key=0.61+0.24*normal.y+0.19*abs(q.z)+0.12*veins;
    let base=mix(ruby,pink,0.54+q.y*0.44);
    let blush=mix(base,ivory,sq(smoothstep(-0.29,1.0,q.y))*0.68);
    let sheen=pow(max(0.0,dot(reflect(d,normal),normalize(vec3f(-0.81,0.47,0.37)))),11.0);
    return vec4f(blush*key+ivory*(0.41*edge+0.39*sheen),hit.w);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let q=p-vec3f(0,0.23*sin(t*2.14),0);
    let r=length(q.xz);
    let width=0.829+0.078*cos(t*2.64);
    let h=1.96;
    let slope=width/h;
    let tangent=sqrt(1.0-slope*slope);
    let y=q.y+0.39;
    let along=y*tangent-r*slope;
    var dist=length(vec2f(r,y))-width;
    if (along>0.0) {dist=r*tangent+y*slope-width;}
    if (along>h*tangent) {dist=length(vec2f(r,y-h));}
    return vec2f(dist-0.023,1);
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
    let o=10.0*(ro-fxCenter);
    let angle=fxRotate(0.32);
    let p=vec3f(angle*o.xy,o.z);
    let d=vec3f(angle*rd.xy,rd.z);
    let hit=trace(o,rd,time,vec3f(1.31,2.42,1.31));
    var img=vec4f(fxFloor(ro,rd,ruby*0.41,0.24),hit.x);
    if (hit.y>0.0) {
        let q=o+rd*hit.x;
        let n=normal(q,time);
        let v=reflect(rd,n);
        let rim=sq(1.0-abs(dot(n,rd)));
        let glint=pow(max(dot(v,normalize(vec3f(-0.53,0.46,0.63))),0.0),23.0);
        let shine=exp(-sq((v.x-0.49)*7.61))*smoothstep(-0.47,0.74,v.z);
        let vein=fbm3(3.21*q-vec3f(0,1.73*time,0));
        let color=mix(vec3f(0.96,0.17,0.041),gold,vein);
        img=vec4f(color*(0.66+0.39*abs(n.y))+ivory*(0.87*rim+glint+0.29*shine),hit.x);
    }
    for (var i=0;i<72;i++) {
        let j=f32(i);
        let u=fract(time*0.181+j*0.61803);
        img=petal(p,d,u,floor(j/36.0),time,j,img);
    }
    var rgb=img.rgb;
    for (var f=0;f<2;f++) {
        var last=orbit(0.0,f32(f),time);
        var glow=vec3f(0);
        for (var i=1;i<=69;i++) {
            let u=f32(i)/69.0;
            let next=orbit(u,f32(f),time);
            let line=fxTrail(p,d,last,next);
            if (line.z<img.w) {
                let pulse=0.5+0.5*sin(31.56*u-time*6.21);
                let light=fxGlow(line.x,0.021+0.027*pulse)+0.11*fxGlow(line.x,0.19);
                glow=max(glow,mix(gold,pink,u)*light*sin(3.14159*u));
            }
            last=next;
        }
        rgb+=glow;
    }
    rgb+=gold*0.19*exp(-sq(fxRay(o,rd)/1.39));
    for (var i=0;i<93;i++) {
        let j=f32(i);
        let u=fract(j*0.75487+time*0.23);
        let q=orbit(u,floor(j/47.0),time)+radial(2.39*j,0.93*sq(sin(j)),0.74*cos(j));
        if (dot(q-p,d)>img.w) {continue;}
        rgb+=ivory*fxStar(q-p,d,0.013+0.017*sq(sin(j)))*sin(3.14159*u);
    }
    return rgb;
}
