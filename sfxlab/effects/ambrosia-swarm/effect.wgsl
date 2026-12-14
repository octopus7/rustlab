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

const honey = vec3f(1.0,0.62,0.092);
const golden = vec3f(1.0,0.31,0.022);
const mint = vec3f(0.16,0.88,0.67);
const velvet = vec3f(0.094,0.042,0.081);

fn flight(j: f32,t: f32) -> vec3f {
    let angle = j*2.094395+t*1.27;
    let y = 0.81+1.29*sin(angle*2.0+t*1.6+1.23)+0.16*sin(t*7.41+j);
    return radial(angle,2.44+0.29*cos(t*2.34+j),y);
}

// A local frame tangent to the swarm's path carries each body and its
// two pairs of wings. Wing root rotation is independent of body banking.
fn bee(o: vec3f,d: vec3f,f: f32,t: f32,old: vec4f) -> vec4f {
    let pos = flight(f,t);
    let ahead = normalize(flight(f,t+0.031)-pos);
    let side = normalize(cross(ahead,vec3f(0,1,0)));
    let up = cross(side,ahead);
    let basis = transpose(mat3x3f(ahead,up,side));
    let p = basis*(o-pos);
    let ray = basis*d;
    let bounds = fxBall(p,ray,1.27);
    if (bounds.x>bounds.y) {return old;}
    var img = old;
    let body = oval(p,ray,vec3f(0.583,0.371,0.37));
    if (body.w<img.w) {
        let q = p+body.w*ray;
        let stripe = smoothstep(-0.17,0.12,cos(q.x*18.9));
        let fuzz = 0.81+0.24*noise3(q*45.0);
        let rim = 1.0-abs(dot(body.xyz,ray));
        let color = mix(velvet,honey,stripe)*(0.81+body.y*0.36)*fuzz;
        img=vec4f(color+honey*0.53*rim,body.w);
    }
    let head = oval(p-vec3f(0.48,0.072,0),ray,vec3f(0.292));
    if (head.w<img.w) {
        img=vec4f(vec3f(0.83,0.39,0.074)*(0.83+0.29*head.y),head.w);
    }
    for (var j=-1;j<=1;j+=2) {
        let s = f32(j);
        let eye = oval(p-vec3f(0.633,0.104,s*0.184),ray,vec3f(0.091,0.136,0.088));
        if (eye.w<img.w) {
            let shine = pow(max(dot(eye.xyz,normalize(vec3f(0.43,0.68,s*0.42))),0.0),17.0);
            img=vec4f(velvet+vec3f(shine),eye.w);
        }
        let a = vec3f(0.57,0.28,s*0.079);
        let b = vec3f(0.697,0.492,s*0.19);
        let antenna = fxTrail(p,ray,a,b);
        if (antenna.x<0.024 && antenna.z<img.w) {img=vec4f(honey*0.51,antenna.z);}
        let tip = oval(p-b,ray,vec3f(0.051));
        if (tip.w<img.w) {img=vec4f(honey,tip.w);}
        for (var k=0;k<2;k++) {
            let j2 = f32(k);
            let flap = 0.81+0.58*sin(28.61*t+f+j2*0.42);
            let axis = normalize(vec3f(-0.17-j2*0.64,sin(flap),s*cos(flap)));
            let across = normalize(cross(axis,vec3f(0,cos(flap),-s*sin(flap))));
            let n = cross(across,axis);
            let root = vec3f(0.133-j2*0.19,0.26,s*0.13);
            let z = fxPlane(p-root,ray,n,0.0);
            if (z<0.0 || z>img.w) {continue;}
            let q = p+ray*z-root;
            let u = dot(q,axis)/(0.89-0.19*j2);
            let v = dot(q,across)/(0.242-0.061*j2);
            let r = sq(u*2.0-1.0)+v*v;
            if (r>1.0) {continue;}
            let vein = exp(-sq((v+0.28*sin(3.14159*u))*11.0));
            let film = mix(vec3f(0.91,0.99,1.0),mint,0.5+0.5*sin(u*7.31+v));
            let albedo = film*(0.56+0.43*vein)+vec3f(0.89)*pow(r,9.0);
            img = vec4f(mix(img.rgb,albedo,0.79),z);
        }
    }
    return img;
}

fn cell(q: vec2f) -> vec3f {
    let tile = vec2f(1.0,1.73205);
    let a = q-round(q/tile)*tile;
    let b = q-(floor(q/tile)+vec2f(0.5))*tile;
    let v = select(a,b,dot(b,b)<dot(a,a));
    let d = max(abs(v.x),dot(abs(v),vec2f(0.5,0.866025)));
    return vec3f(q-v,d);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let phase = fract(time*0.47);
    let age = clamp((phase-0.39)/0.61,0.0,1.0);
    let ground = -2.43;
    var img = vec4f(studio(rd),1e4);
    let z = fxPlane(eye,rd,vec3f(0,1,0),ground);
    if (z>0.0 && z<100.0) {
        let p = (eye+z*rd).xz;
        let c = cell(p/0.74);
        let r = length(c.xy)*0.74;
        let wave = exp(-sq((r-3.85*age)/0.77))*smoothstep(0.0,0.06,age)*(1.0-smoothstep(0.83,1.0,age));
        let decay = 1.0-smoothstep(2.23,4.15,r);
        let edge = fxGlow(c.z-0.443,0.022);
        let light = (0.39+0.73*wave)*decay;
        let color = mix(golden,honey,0.5+0.5*cos(r*4.13-time*2.61));
        img = vec4f(img.rgb+color*light*(edge+0.37)+honey*0.19*exp(-sq(r/2.94)),z);
    }
    for (var i=0;i<3;i++) {img=bee(eye,rd,f32(i),time,img);}
    var rgb = img.rgb;
    for (var i=0;i<3;i++) {
        let j = f32(i);
        let start = flight(j,time);
        let end = vec3f(0,0.83+0.13*sin(5.62*time),0);
        var last = start;
        var flow = vec3f(0.0);
        for (var k=1;k<=23;k++) {
            let v = f32(k)/23.0;
            let p = mix(start,end,v)+vec3f(0,0.49*sin(3.14159*v),0);
            let line = fxTrail(eye,rd,last,p);
            if (line.z<img.w) {
                let u = v+(line.y-1.0)/23.0;
                let knots = pow(0.5+0.5*cos(u*21.47-time*8.14),6.0);
                flow=max(flow,honey*fxGlow(line.x,0.024+0.041*knots)*(0.55+0.57*knots));
            }
            last=p;
        }
        rgb+=flow;
    }
    let center = vec3f(0,0.83,0);
    let fall = min(1.0,phase/0.39);
    let drop = mix(center,vec3f(0,ground,0),fall*fall);
    for (var i=0;i<2;i++) {
        let k = f32(i);
        let radius = select(0.26+0.31*smoothstep(0.12,0.96,phase),0.57*(1.0-smoothstep(0.36,0.43,phase)),i==1);
        if (radius<0.01) {continue;}
        let pos = mix(center,drop,k);
        let hit = oval(eye-pos,rd,vec3f(1,1.0+k*fall,1)*radius);
        if (hit.w<img.w) {
            let v = reflect(rd,hit.xyz);
            let sky = pow(max(0.0,dot(v,normalize(vec3f(-0.65,0.72,0.42)))),16.0);
            let edge = sq(1.0-abs(dot(hit.xyz,rd)));
            rgb = mix(honey,golden,0.52+0.48*hit.y)+vec3f(sky)+honey*edge;
        }
        rgb += honey*fxGlow(fxRay(pos-eye,rd),radius*1.29)*0.19;
    }
    for (var i=0;i<61;i++) {
        let j = f32(i);
        let v = fract(j*0.61803+time*0.47);
        let theta = j*2.795+1.3*v;
        let pos = radial(theta,0.33+v*(2.19+hash21(vec2f(j,3.5))),ground+13.36*v*(1.0-v));
        if (dot(pos-eye,rd)>img.w) {continue;}
        rgb += honey*fxStar(pos-eye,rd,0.017+0.012*sin(j))*sin(3.14159*v);
    }
    if (age>0.0 && age<0.68) {
        let u = age/0.68;
        for (var i=0;i<38;i++) {
            let f = f32(i);
            let seed = hash21(vec2f(f,5.28));
            let r = (1.59+seed*1.74)*u;
            let v = radial(2.39996*f,r,ground+(6.72-3.84*seed)*u*(1.0-u));
            if (dot(v-eye,rd)<img.w) {
                rgb += honey*fxGlow(fxRay(v-eye,rd),0.029+0.031*seed)*sin(3.14159*u);
            }
        }
    }
    return rgb;
}
