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

const mint = vec3f(0.11,0.93,0.57);
const gold = vec3f(1.0,0.64,0.14);
const cream = vec3f(1.0,0.89,0.67);
const rose = vec3f(0.92,0.046,0.19);
const ink = vec3f(0.029,0.031,0.073);

fn patient(k: f32) -> vec3f {
    return radial(fxTau*k/3.0+1.57,2.34,-2.37);
}

fn restore(k: f32,t: f32) -> f32 {
    let age = fract((t*0.747-k)/3.0);
    return smoothstep(0.0,0.17,age)*(1.0-smoothstep(0.53,0.96,age));
}

fn slimePosition(k: f32,t: f32) -> vec3f {
    let lift = restore(k,t);
    let hop = sq(max(0.0,sin(6.7*t+2.13*k)));
    return patient(k)+vec3f(0,0.49+lift*(0.31+hop*0.47),0);
}

fn slime(o: vec3f,d: vec3f,k: f32,t: f32,old: vec4f) -> vec4f {
    let pivot = slimePosition(k,t);
    let healed = restore(k,t);
    let lift = 0.49+0.31*healed;
    let scale = vec3f(1.01-0.17*healed,lift,0.88-0.13*healed);
    let shape = oval(o-pivot,d,scale);
    var img = old;
    if (shape.w<img.w) {
        let n = shape.xyz;
        let p = (o+d*shape.w-pivot)/scale;
        let fresnel = sq(1.0-abs(dot(n,d)));
        let key = max(0.0,dot(reflect(d,n),normalize(vec3f(-0.57,0.71,0.41))));
        let tint = select(select(mint,vec3f(0.21,0.61,1.0),k==1.0),vec3f(1.0,0.18,0.38),k==2.0);
        let hue = mix(vec3f(0.29,0.19,0.42),tint,0.16+0.84*healed);
        var rgb = hue*(0.81+0.26*n.y-0.13*n.x)+cream*(0.52*fresnel+pow(key,28.0));
        if (p.z>0.0) {
            let x = abs(p.x);
            let uv = vec2f(x-0.35,p.y-0.16);
            let sleepy = length(vec2f(uv.x,uv.y*3.71))-0.13;
            let awake = length(vec2f(1.39*uv.x,uv.y))-0.154;
            let eye = mix(sleepy,awake,healed);
            let smile = max(abs(p.y+0.16+healed*0.119+(1.71-3.57*healed)*p.x*p.x),x-0.17)-0.027;
            if (min(eye,smile)<0.0) {rgb=ink;}
            if (length(uv-vec2f(-0.023,0.047))<0.036) {rgb+=vec3f(healed);}
            rgb+=rose*0.67*healed*exp(-sq(length(vec2f(x-0.54,(p.y+0.071)*1.61))/0.143));
        }
        img=vec4f(rgb,shape.w);
    }
    return img;
}

fn medic(o: vec3f,d: vec3f,body: vec3f,t: f32,old: vec4f) -> vec4f {
    let tilt = fxRotate(0.23*sin(t*4.21));
    let p = vec3f(tilt*(o.xy-body.xy),o.z-body.z);
    let ray = vec3f(tilt*d.xy,d.z);
    var img = old;
    let face = oval(p,ray,vec3f(0.712,0.706,0.623));
    if (face.w<img.w) {
        let q = p+ray*face.w;
        let n = face.xyz;
        let light = 0.73+0.21*n.y-0.23*n.x;
        let edge = sq(1.0-abs(dot(n,ray)));
        var rgb = cream*light+mint*edge*0.47;
        if (q.z>0.01 && length(vec2f(q.x,(q.y+0.064)*1.92))<0.589) {
            let eye = vec2f(abs(q.x)-0.253,(q.y+0.061)*0.53);
            rgb=ink+mint*fxGlow(length(eye),0.073);
        }
        if (abs(q.y-0.36)<0.059) {rgb=rose+cream*edge;}
        img=vec4f(rgb,face.w);
    }
    let hat=oval(p-vec3f(0,0.64,0.11),ray,vec3f(0.49,0.394,0.226));
    if (hat.w<img.w) {
        let q=p+ray*hat.w;
        let uv=abs(vec2f(q.x,q.y-0.71));
        let crossShape = max(max(uv.x,uv.y)-0.233,min(uv.x,uv.y)-0.082);
        img=vec4f(mix(cream*(0.73+0.29*hat.y),rose,1.0-smoothstep(-0.013,0.019,crossShape)),hat.w);
    }
    for (var i=-1;i<=1;i+=2) {
        let s=f32(i);
        let root=vec3f(0.55*s,0.11,-0.12);
        for (var j=0;j<5;j++) {
            let k=f32(j);
            let flap = 0.81+0.51*sin(11.91*t-k*0.14)-0.28*k;
            let x=normalize(vec3f(s*cos(flap),sin(flap),0.34*cos(9.7*t)+0.07*k));
            let y=normalize(cross(vec3f(0,0,1),x));
            let z=cross(x,y);
            let basis=transpose(mat3x3f(x,y,z));
            let radius=0.63-0.061*k;
            let feather=oval(basis*(p-root-x*radius),basis*ray,vec3f(radius,0.189,0.091));
            if (feather.w<img.w) {
                let edge=sq(1.0-abs(dot(feather.xyz,basis*ray)));
                let color=mix(cream,mint,0.08*k)*(0.74+0.19*abs(feather.z))+gold*edge;
                img=vec4f(color,feather.w);
            }
        }
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let yaw=fxRotate(0.68*cos(time*1.23+1.96));
    let o=vec3f(yaw*eye.xz,eye.y).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let phase=time*0.747;
    let index=floor(phase);
    let u=fract(phase);
    let theta=(index+smoothstep(0.63,1.0,u))*fxTau/3.0+1.57;
    let body=radial(theta,0.98,1.41+0.23*sin(time*4.12));
    var img=vec4f(fxFloor(ro,rd,mint*0.12,0.31),1e4);
    let floorZ=fxPlane(o,d,vec3f(0,1,0),-2.37);
    if (floorZ>0.0 && floorZ<100.0) {
        let p=o+d*floorZ;
        var glow=vec3f(0);
        for (var i=0;i<3;i++) {
            let k=f32(i);
            let r=length((p-patient(k)).xz);
            let healed=restore(k,time);
            glow+=mix(rose,mint,healed)*(0.56*fxGlow(r-1.17,0.041)+0.27*exp(-sq(r/1.21))*smoothstep(0.27,0.83,r));
        }
        img=vec4f(img.rgb+glow,floorZ);
    }
    for (var i=0;i<3;i++) {img=slime(o,d,f32(i),time,img);}
    img=medic(o,d,body,time,img);
    var rgb=img.rgb;
    let source=body-vec3f(0,0.63,0);
    let unit=index-3.0*floor(index/3.0);
    let goal=slimePosition(unit,time);
    let strength=smoothstep(0.0,0.18,u)*(1.0-smoothstep(0.62,0.87,u));
    let line=fxTrail(o,d,source,goal);
    if (line.z<img.w) {
        let pulse=pow(0.5+0.5*cos(line.y*34.2-time*12.53),4.0);
        rgb+=mint*strength*(fxGlow(line.x,0.071+0.077*pulse)+0.37*fxGlow(line.x,0.27));
    }
    rgb+=gold*strength*fxStar(source-o,d,0.146)*smoothstep(-0.39,0.21,img.w-dot(source-o,d));
    for (var i=0;i<21;i++) {
        let f=f32(i);
        let k=f-3.0*floor(f/3.0);
        let age=fract(time*0.63+f*0.71803);
        let pos=patient(k)+radial(f*2.4+age*1.86,0.71+0.59*age,0.72+2.47*age);
        if (dot(pos-o,d)>img.w) {continue;}
        let x=radial(f+time,0.13,0);
        let y=vec3f(0,0.13,0);
        let mark=min(fxTrail(o,d,pos-x,pos+x).x,fxTrail(o,d,pos-y,pos+y).x);
        rgb+=mint*fxGlow(mark,0.037)*restore(k,time)*sin(3.14159*age);
    }
    for (var i=0;i<28;i++) {
        let f=f32(i);
        let v=fract(time*1.1+f*0.61803);
        let p=mix(source,goal,v)+radial(f*2.397+v*4.71,0.13+0.34*v,0.0);
        if (dot(p-o,d)>img.w) {continue;}
        rgb+=gold*fxGlow(fxRay(p-o,d),0.023+0.011*sin(f))*strength*sin(3.14159*v);
    }
    return rgb;
}
