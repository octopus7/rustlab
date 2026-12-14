fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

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


const dusk = vec3f(0.29,0.139,0.96);
const moon = vec3f(0.16,0.84,1.0);
const sun = vec3f(1.0,0.59,0.14);
const dawn = vec3f(1.0,0.26,0.13);

fn river(u: f32,v: f32,t: f32) -> vec3f {
    let x = 6.27*(u-0.5);
    let envelope = sin(3.14159*u);
    let y = 2.14*(u-0.5)+envelope*(1.61*cos(u*6.283-1.07+t*0.92)+0.13*sin(v*3.47+t*3.4));
    let z = 1.43*sin(u*fxTau)*cos(t*1.13);
    let width = 0.81+0.26*sin(3.0*u*fxTau-t*2.6);
    let angle = 0.58*sin(u*9.37-t*1.41)*envelope;
    return vec3f(x,y,z)+vec3f(0,sin(angle),cos(angle))*width*v;
}

// Each elliptic gate shares its moving center with one end of the river.
fn gate(o: vec3f,d: vec3f,k: f32,t: f32) -> vec3f {
    let center = river(k,0.0,t);
    let normal = normalize(vec3f(1,-0.29+0.17*k,0.69-k*1.38+0.14*cos(t*2.47+k)));
    let across = normalize(cross(normal,vec3f(0,1,0)));
    let up = cross(across,normal);
    let z = fxPlane(o-center,d,normal,0.0);
    if (z<=0.0) {return vec3f(0);}
    let p = o+d*z-center;
    let uv = vec2f(dot(p,across),dot(p,up)*0.69);
    let r = length(uv);
    let a = atan2(uv.y,uv.x);
    let f = fxFold(fxRotate((1.0-2.0*k)*t*0.71)*uv,14.0);
    let tick = abs(f.x-1.42)+0.91*abs(f.y);
    let blade = fxGlow(tick-0.149,0.019);
    let rings = fxGlow(r-1.21,0.037)+0.59*fxGlow(r-1.61,0.028);
    let tint = mix(dusk,dawn,k);
    let hot = mix(moon,sun,k);
    let vortex = noise3(vec3f(fxRotate(2.9*r-2.63*t)*uv*4.3,t));
    let wave = pow(0.5+0.5*cos(14.0*a+9.14*r-t*4.71),3.0);
    let mist = smoothstep(0.0,0.37,1.22-r)*(0.21+0.23*wave+0.43*vortex);
    let color = hot*(rings+0.79*blade)+tint*(mist+0.19*fxGlow(r-1.31,0.241));
    let angle = (1.0-2.0*k)*t*2.43;
    let spark = center+across*(1.61*cos(angle))+up*(2.33*sin(angle));
    return color+hot*fxStar(spark-o,d,0.067);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.91;
    let yaw = fxRotate(-0.47*sin(time*1.27));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    var rgb = fxFloor(ro,rd,dusk*0.21,0.26);
    rgb+=gate(o,d,0.0,time)+gate(o,d,1.0,time);
    var lastA = river(0.0,-1.0,time);
    var lastB = river(0.0,1.0,time);
    var banks = vec3f(0);
    var water = vec3f(0);
    var front = 1e4;
    for (var i=1;i<=51;i++) {
        let u = f32(i)/51.0;
        let a = river(u,-1.0,time);
        let b = river(u,1.0,time);
        let one = triangle(o,d,lastA,lastB,a);
        let two = triangle(o,d,b,a,lastB);
        if (one.z>0.0 || two.z>0.0) {
            let coord = select(vec2f(1.0)-two.xy,one.xy,one.z>0.0);
            let h = u+(coord.y-1.0)/51.0;
            let crossRiver = 2.0*coord.x-1.0;
            let swirl = fbm3(vec3f(h*6.71-time*2.37,crossRiver*2.21,0.79*time));
            let ripple = pow(0.5+0.5*cos(28.71*crossRiver+6.19*swirl),3.0);
            let hue = mix(dusk,moon,0.26+0.51*swirl);
            let z=select(two.z,one.z,one.z>0.0);
            let foam=hue*(0.26+0.46*swirl+0.34*ripple);
            if (z<front) {
                water=foam+0.21*water;
                front=z;
            } else {water+=0.21*foam;}
        }
        let edge = min(fxTrail(o,d,lastA,a).x,fxTrail(o,d,lastB,b).x);
        banks=max(banks,mix(moon,sun,u)*fxGlow(edge,0.039));
        lastA=a;
        lastB=b;
    }
    rgb+=banks*0.77+water;
    for (var j=0;j<7;j++) {
        let f=f32(j);
        let age = fract(f*0.142857+time*0.31);
        let seed = hash21(vec2f(f,42.13));
        let side = 0.57*sin(f*2.39);
        let lift = 0.47+0.33*seed+0.14*sin(time*4.17+f);
        let p = river(age,side,time)+vec3f(0,lift,0);
        let size = (0.091+0.077*seed)*pow(max(0.0,sin(3.14159*age)),0.33);
        let dist=fxRay(p-o,d);
        let hue = mix(moon,sun,age);
        rgb+=hue*fxGlow(dist,max(0.001,size*1.32))*0.66;
        let depth=fxBall(o-p,d,size);
        if (depth.x<depth.y) {
            let n=normalize(o+d*depth.x-p);
            let rim=sq(1.0-abs(dot(n,d)));
            rgb=hue+vec3f(rim+0.36);
        }
        var last = p;
        var tail = 0.0;
        for (var i=1;i<=17;i++) {
            let v=f32(i)/17.0;
            let u=max(0.0,age-0.137*v);
            let next=river(u,side+0.19*sin(v*7.63),time)+vec3f(0,lift*(1.0-0.56*v),0);
            let line=fxTrail(o,d,last,next);
            tail=max(tail,fxGlow(line.x,0.031+0.11*(1.0-v))*(1.0-v));
            last=next;
        }
        rgb+=hue*tail*0.67*sin(3.14159*age);
    }
    for (var i=0;i<63;i++) {
        let j=f32(i);
        let age=fract(time*0.42+j*0.61803);
        let spread=hash21(vec2f(j,13));
        let p=river(age,2.0*spread-1.0,time)+vec3f(0,0.11+1.17*sq(cos(j)),0);
        rgb+=mix(moon,sun,age)*fxStar(p-o,d,0.011+0.019*spread)*sin(age*3.14159);
    }
    return 1.14*(vec3f(1.0)-exp(-rgb*1.17));
}
