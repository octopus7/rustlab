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
// Closest approach with a tapered, round branch. Intersect a narrow
// cone body, and close its free ends with spherical caps.
fn branch(eye: vec3f, rd: vec3f, a: vec3f, b: vec3f, r1: f32, r2: f32) -> vec4f {
    let len = length(b-a);
    let y = (b-a)/max(0.0001,len);
    let k = (r2-r1)/max(0.0001,len);
    let o = eye-a;
    let h = dot(y,o);
    let dh = dot(y,rd);
    let u = o-h*y;
    let v = rd-dh*y;
    let base = r1+k*h;
    let aa = dot(v,v)-k*k*dh*dh;
    let bb = dot(u,v)-k*dh*base;
    let cc = dot(u,u)-base*base;
    let discr = bb*bb-aa*cc;
    var hit = vec4f(0.0,0.0,0.0,1e4);
    if (discr > 0.0 && abs(aa)>1e-6) {
        let t = (-bb-sqrt(discr))/aa;
        let at = h+t*dh;
        if (t>0.0 && at>=0.0 && at<=len) {
            hit = vec4f(normalize(u+v*t-y*k*(r1+k*at)),t);
        }
    }
    let start = sphere(eye,rd,a,r1);
    if (start.x<start.y && start.x<hit.w) {
        hit = vec4f(normalize(eye+rd*start.x-a),start.x);
    }
    let end = sphere(eye,rd,b,r2);
    if (end.x<end.y && end.x<hit.w) {
        hit = vec4f(normalize(eye+rd*end.x-b),end.x);
    }
    return hit;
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


const mint = vec3f(0.048,0.96,0.64);
const blue = vec3f(0.063,0.42,0.94);
const amber = vec3f(1.0,0.69,0.17);

fn joint(o: vec3f,d: vec3f,a: vec3f,b: vec3f,w: f32,v: f32,old: vec4f) -> vec4f {
    let h=branch(o,d,a,b,w,v);
    if (h.w<old.w) {return h;}
    return old;
}

fn stride(u: f32) -> vec3f {
    let plant=min(u/0.39,1.0);
    let swing=clamp((u-0.39)/0.61,0.0,1.0);
    let lift=sin(swing*3.14159);
    let x=mix(1.29,-1.22,plant)+2.51*smoothstep(0.11,0.93,swing)-0.47*sin(6.28318*swing);
    let y=-2.39+lift*(1.08+0.41*cos(swing*3.14159));
    return vec3f(x,y,0);
}

fn pelvis(t: f32) -> vec3f {
    return vec3f(0.041*cos(t*fxTau),-0.61-0.146*cos(2.0*t*fxTau-1.77),0.051*sin(t*fxTau));
}

fn figure(o: vec3f,d: vec3f,t: f32) -> vec4f {
    let hip=pelvis(t);
    let shoulders=hip+vec3f(0.49,1.36,0);
    let head=shoulders+vec3f(0.31,0.69,0);
    var body=vec4f(0,0,0,1e4);
    body=joint(o,d,hip,shoulders,0.271,0.397,body);
    body=joint(o,d,shoulders,head,0.186,0.191,body);
    let helm=oval(o-head,d,vec3f(0.376,0.453,0.361));
    if (helm.w<body.w) {body=helm;}
    for (var i=0;i<2;i++) {
        let s=2.0*f32(i)-1.0;
        let age=fract(t+0.5*f32(i));
        let root=hip+vec3f(0,0,0.214*s);
        let ankle=stride(age)+vec3f(0,0,0.251*s);
        let delta=root-ankle;
        let pole=normalize(vec3f(delta.y,-delta.x,0));
        let knee=(root+ankle)*0.5+pole*sqrt(max(0.0,sq(1.149)-0.25*dot(delta,delta)));
        body=joint(o,d,root,knee,0.251,0.172,body);
        body=joint(o,d,knee,ankle,0.181,0.116,body);
        let angle=-0.81*sin(clamp((age-0.29)/0.59,0.0,1.0)*3.14159);
        let toe=ankle+vec3f(fxRotate(angle)*vec2f(0.392,-0.092),0);
        body=joint(o,d,ankle,toe,0.158,0.136,body);
        let sweep=cos((age+0.01)*fxTau);
        let shoulder=shoulders+vec3f(-0.13*sweep,0,0.431*s);
        let upper=fxRotate(-0.88*sweep-0.28)*vec2f(0,-0.87);
        let elbow=shoulder+vec3f(upper,0.137*s);
        let hand=elbow+vec3f(fxRotate(1.78-0.09*sweep)*upper, -0.124*s);
        body=joint(o,d,shoulder,elbow,0.198,0.131,body);
        body=joint(o,d,elbow,hand,0.142,0.101,body);
        body=joint(o,d,hand,hand+0.128*normalize(hand-elbow),0.14,0.154,body);
    }
    return body;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let yaw=fxRotate(-0.61*sin(time*1.67));
    let o=vec3f(yaw*eye.xz,eye.y).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let t=time*1.24;
    let hip=pelvis(t);
    let core=hip+vec3f(0.59,1.14,0);
    let phase=fract(2.0*t);
    let beat=exp(-sq((phase-0.116)/0.14));
    let body=figure(o,d,t);
    var rgb=fxFloor(ro,rd,mint*0.17,0.28);
    if (body.w<1e3) {
        let p=o+d*body.w;
        let n=body.xyz;
        let rim=pow(1.0-abs(dot(n,d)),1.67);
        let pulse=exp(-sq((p.y-4.47*phase+2.56)/0.32));
        let fabric=0.51+0.49*cos(56.0*p.y-time*9.47);
        let hue=mix(blue,mint,smoothstep(-2.1,1.63,p.y));
        rgb=hue*(0.21+0.086*fabric+0.43*rim+0.19*pulse);
        rgb+=vec3f(0.48,1.0,0.89)*(0.52*rim+0.39*pulse);
        let q=p-hip-vec3f(0.8,2.05,0);
        if (q.x> -0.071 && abs(q.y+0.061+q.x*0.18)<0.079) {rgb=amber;}
    } else if (d.y< -0.0001) {
        let p=(o-d*(o.y+2.617)/d.y).xz;
        let dash=abs(fract((p.x+6.44*t)*0.61)-0.5);
        let tread=fxGlow(abs(p.y)-1.18,0.036)*smoothstep(0.07,0.16,dash);
        let x=1.29-6.44*phase*0.5;
        let ring=fxGlow(length(p-vec2f(x,0))-1.47*phase,0.044);
        rgb+=(blue*tread+mint*ring*sin(3.14159*phase))*exp(-sq(p.x/2.91));
    }
    for (var j=0;j<5;j++) {
        let f=f32(j);
        var last=core;
        var glow=vec3f(0);
        for (var i=1;i<=33;i++) {
            let u=f32(i)/33.0;
            let h=sin(3.14159*u);
            let x=core.x-u*4.1;
            let y=core.y+u*(f*0.53-0.62)+h*0.38*sin(u*11.74+time*6.21+f);
            let z=h*(1.31+0.24*f)*cos(u*3.18+f*1.28+time*2.34);
            let p=vec3f(x,y,z);
            let hit=fxTrail(o,d,last,p);
            if (hit.z<body.w+0.19) {
                let v=u+(hit.y-1.0)/33.0;
                let pulse=pow(max(cos(17.81*v+time*8.79+f),0.0),5.0);
                let trail=fxGlow(hit.x,0.023+0.034*pulse);
                glow=max(glow,mix(mint,amber,pulse)*trail*(1.0-v));
            }
            last=p;
        }
        rgb+=glow;
    }
    rgb+=amber*fxGlow(fxRay(core-o,d),0.32)*(0.73+0.68*beat);
    for (var i=0;i<85;i++) {
        let f=f32(i);
        let age=fract(time*0.87+f*0.75487);
        let r=hash21(vec2f(f,7.33));
        let p=vec3f(3.69-7.61*age,4.83*r-2.43,1.49*sin(f*2.39));
        let line=fxTrail(o,d,p,p-vec3f(0.44*r+0.061,0,0));
        if (line.z<body.w) {
            rgb+=mix(blue,mint,r)*fxGlow(line.x,0.017)*sin(age*3.14159);
        }
    }
    for (var i=0;i<29;i++) {
        let j=f32(i);
        let age=fract(phase*0.77+j*0.138);
        let k=hash21(vec2f(j,92.4));
        let origin=vec3f(1.29-3.22*phase,-2.55,0.29*sin(j*5.21));
        let p=origin+vec3f(-age*1.49*k,4.81*age*(1.0-age)*(1.0-k),age*0.47*cos(j));
        if (dot(p-o,d)<body.w) {
            rgb+=mix(amber,mint,age)*fxGlow(fxRay(p-o,d),0.026)*sin(3.14159*age)*(1.0-phase);
        }
    }
    return rgb;
}
