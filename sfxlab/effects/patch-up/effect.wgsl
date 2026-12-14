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

const coffee = vec3f(0.44,0.19,0.083);
const caramel = vec3f(0.87,0.47,0.19);
const custard = vec3f(1.0,0.811,0.52);
const ruby = vec3f(0.964,0.046,0.113);
const linen = vec3f(0.99,0.97,0.87);

fn velour(o: vec3f,d: vec3f,p: vec3f,r: vec3f,tint: vec3f,old: vec4f) -> vec4f {
    let hit=oval(o-p,d,r);
    if (hit.w>=old.w) {return old;}
    let n=hit.xyz;
    let q=(o+hit.w*d-p)/r;
    let stitch=pow(0.5+0.5*cos(atan2(q.y,q.z)*31.0),4.0)*exp(-sq(q.x*24.0));
    let pile=noise3(q*37.81);
    let key=0.68+0.31*n.y-0.17*n.x+0.29*(pile-0.5);
    let rim=sq(1.0-abs(dot(n,d)));
    let color=tint*key+custard*(0.23*rim+0.39*stitch);
    return vec4f(color,hit.w);
}

// Adjacent patches share both vertices along the common edge, preserving
// a continuous hem even when the free end of the bandage twists.
fn triangle(o: vec3f,d: vec3f,a: vec3f,b: vec3f,c: vec3f) -> vec3f {
    let u=b-a;
    let v=c-a;
    let n=cross(u,v);
    let det=dot(d,n);
    if (abs(det)<0.000001) {return vec3f(-1);}
    let ray=o-a;
    let z=-dot(ray,n)/det;
    let coord=cross(d,ray)/det;
    let h=dot(coord,v);
    let k=-dot(coord,u);
    if (min(h,k)<0.0 || h+k>1.0) {return vec3f(-1);}
    return vec3f(h,k,z);
}

fn strand(u: f32,t: f32,side: f32) -> vec3f {
    let wrap=0.5+0.5*sin(1.48*t);
    let turns=0.57+2.13*wrap;
    let a=u*turns*fxTau+0.41*t;
    let y=-1.56+1.18*u+0.054*sin(a*2.0);
    let free=smoothstep(0.68,1.0,u);
    let r=1.09-0.23*sq(2.0*u-1.0)+free*(2.14-0.71*wrap);
    let p=radial(a,r,y+free*(1.11+0.42*sin(t*3.19)));
    let roll=free*0.91*sin(a+t*2.36);
    let up=radial(a,sin(roll),cos(roll));
    return p+up*side*0.248;
}

fn bandage(o: vec3f,d: vec3f,t: f32,old: vec4f) -> vec4f {
    var img=old;
    let wrap=0.5+0.5*sin(1.48*t);
    let turns=0.57+2.13*wrap;
    var left=strand(0.0,t,-1.0);
    var right=strand(0.0,t,1.0);
    for (var i=1;i<=87;i++) {
        let u=f32(i)/87.0;
        let a=strand(u,t,-1.0);
        let b=strand(u,t,1.0);
        let one=triangle(o,d,left,right,a);
        let two=triangle(o,d,b,a,right);
        if ((one.z>0.0 && one.z<img.w) || (two.z>0.0 && two.z<img.w)) {
            let uv=select(vec2f(1.0)-two.xy,one.xy,one.z>0.0);
            let z=select(two.z,one.z,one.z>0.0);
            let n=normalize(cross(a-left,right-left));
            let v=0.248*(uv.x*2.0-1.0);
            let along=(u+(uv.y-1.0)/87.0)*turns*fxTau;
            let fibers=0.066*sin(181.0*v)*sin(74.0*along);
            let trim=smoothstep(0.183,0.216,abs(v));
            let pattern=abs(fract(along*0.57+0.5)-0.5);
            let mark=max(max(pattern,abs(v))-0.113,min(pattern,abs(v))-0.038);
            let color=mix(linen,ruby,0.59*trim+0.87*(1.0-smoothstep(0.0,0.014,mark)));
            let light=0.51+0.37*abs(dot(n,d))+fibers;
            img=vec4f(color*light,z);
        }
        left=a;
        right=b;
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let yaw=fxRotate(-0.68*sin(time*1.36));
    let healed=0.5+0.5*sin(time*1.48);
    let o=vec3f(yaw*eye.xz,eye.y-0.23*healed).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    var img=vec4f(fxFloor(ro,rd,ruby*0.18,0.26),1e4);
    let head=vec3f(0,0.71+0.17*healed,0.11);
    img=velour(o,d,vec3f(0,-0.83,0),vec3f(1.04,1.27,0.81),caramel,img);
    img=velour(o,d,head,vec3f(1.29,1.14,1.01),caramel,img);
    for (var i=-1;i<=1;i+=2) {
        let s=f32(i);
        let ear=head+vec3f(s*0.97,0.91,-0.14);
        img=velour(o,d,ear,vec3f(0.527,0.57,0.37),caramel,img);
        img=velour(o,d,ear+vec3f(0,0,0.177),vec3f(0.379,0.389,0.241),coffee,img);
        let paw=vec3f(0.83*s,-1.81,0.44);
        img=velour(o,d,paw,vec3f(0.577,0.631,0.588),caramel,img);
        img=velour(o,d,paw+vec3f(0,-0.041,0.437),vec3f(0.367,0.381,0.181),custard,img);
        let shoulder=vec3f(0.81*s,-0.33,-0.091);
        let a=fxRotate(s*(0.79-1.29*healed));
        let p=vec3f(a*(o.xy-shoulder.xy),o.z-shoulder.z);
        let ray=vec3f(a*d.xy,d.z);
        img=velour(p,ray,vec3f(0.57*s,0,0),vec3f(0.818,0.391,0.43),caramel,img);
        let blink=0.14+0.86*smoothstep(0.09,0.71,healed);
        let pos=head+vec3f(s*0.519,0.068,0.919);
        let eyeHit=oval(o-pos,d,vec3f(0.127,0.183*blink,0.105));
        if (eyeHit.w<img.w) {
            let sparkle=pow(max(dot(eyeHit.xyz,normalize(vec3f(-0.31,0.49,0.81))),0.0),14.0);
            img=vec4f(vec3f(0.047,0.019,0.024)+vec3f(sparkle*blink),eyeHit.w);
        }
        let cheek=head+vec3f(0.773*s,-0.186,0.786);
        img=velour(o,d,cheek,vec3f(0.181,0.091,0.087),mix(caramel,ruby,healed),img);
    }
    let snout=head+vec3f(0,-0.29,0.97);
    img=velour(o,d,snout,vec3f(0.501,0.373,0.239),custard,img);
    let nose=snout+vec3f(0,0.139,0.22);
    img=velour(o,d,nose,vec3f(0.186,0.104,0.092),vec3f(0.113,0.039,0.042),img);
    let smile=fxTrail(o,d,nose,snout+vec3f(0,-0.097,0.242));
    if (smile.x<0.021 && smile.z<=img.w+0.051) {img=vec4f(coffee,smile.z);}
    img=bandage(o,d,time,img);
    var rgb=img.rgb;
    let tip=strand(1.0,time,0.0)-o;
    let visibility=smoothstep(-0.33,0.066,img.w-dot(tip,d));
    rgb+=custard*fxStar(tip,d,0.093)*visibility;
    for (var i=0;i<53;i++) {
        let j=f32(i);
        let age=fract(j*0.61803+time*0.33);
        let p=radial(j*4.41+time*0.71,2.26+0.73*hash21(vec2f(j,61)),age*5.71-2.47);
        if (dot(p-o,d)>img.w) {continue;}
        rgb+=mix(ruby,custard,age)*fxStar(p-o,d,0.013+0.022*sq(sin(j)))*sin(age*3.14159);
    }
    return rgb;
}
