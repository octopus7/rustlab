fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const lilac = vec3f(0.71,0.12,0.97);
const blue = vec3f(0.063,0.61,1.0);
const gold = vec3f(1.0,0.61,0.14);

fn center(u: f32,t: f32) -> vec3f {
    let y = 6.51*(u-0.5);
    let x = 0.34*sin(7.27*u+1.1*t)+0.081*sin(26.1*u+t);
    let z = 0.42*cos(5.41*u+1.28*t);
    return vec3f(x,y,z);
}

fn radius(u: f32,front: f32) -> f32 {
    let open = smoothstep(front-0.11,front+0.097,u);
    let shape = max(0.0,4.0*u*(1.0-u));
    return 0.041+shape*(0.067+1.04*open);
}

// The two threads alternate over and under the edges of the opening.
fn stitch(v: f32,side: f32,t: f32,front: f32) -> vec3f {
    let u = 0.063+v*0.872;
    let phase = v*fxTau*4.0+3.141593*side;
    let r = radius(u,front)+0.49+0.21*exp(-sq((u-front)/0.13));
    let tip = exp(-sq((u-front)/0.068));
    return center(u,t)+vec3f(r*0.63662*asin(clamp(cos(phase),-1.0,1.0)),0.0,0.15*sin(phase)+0.39+0.41*tip);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(0.61*sin(1.39*time));
    let tilt = fxRotate(-0.38);
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let p = vec3f(tilt*o.xy,o.z);
    let ray = vec3f(tilt*d.xy,d.z);
    let front = 0.50+0.416*sin(1.57*time);
    var rgb = fxFloor(ro,rd,blue*0.16,0.27);
    let box = boxRange(p,ray,vec3f(-2.39,-3.42,-1.67),vec3f(2.39,3.42,1.67));
    if (box.y>box.x) {
        let stepLen = (box.y-box.x)/68.0;
        var opacity = 1.0;
        var glow = vec3f(0);
        // Integrate the curling rim in world space. The inside absorbs
        // distant curls so each half reads as a solid jagged lip.
        for (var i=0;i<68;i++) {
            let q = p+ray*(box.x+(f32(i)+0.5)*stepLen);
            let u = 0.5+q.y/6.51;
            let r = radius(u,front);
            let delta = q-center(u,time);
            let rim = abs(delta.x)-r;
            let fade = smoothstep(0.0,0.074,min(u,1.0-u));
            let healed = 1.0-smoothstep(front-0.06,front+0.09,u);
            let smoke = fbm3(q*vec3f(3.73,1.84,4.11)-vec3f(0,time*2.68,0));
            let offset = (smoke-0.5)*0.55;
            let width = length(vec2f(rim-offset,delta.z+offset*0.68));
            let edge = exp(-sq(width/0.077))+0.26*exp(-sq(width/0.39));
            let veil = exp(-sq(delta.z/0.22))*smoothstep(0.0,0.11,-rim);
            let ink = mix(lilac,blue,healed);
            let light = ink*edge*3.47+mix(lilac,vec3f(0.18,0.81,1.0),healed)*veil*smoke*0.61;
            glow += light*stepLen*fade*opacity;
            opacity *= exp(-stepLen*veil*fade*3.8);
        }
        rgb = rgb*opacity+glow;
    }
    for (var j=0;j<2;j++) {
        let side = f32(j);
        let top = clamp((front-0.063)/0.872,0.0,1.0);
        var last = stitch(0.0,side,time,front);
        var light = vec3f(0);
        for (var i=1;i<=98;i++) {
            let v = top*f32(i)/98.0;
            let next = stitch(v,side,time,front);
            let hit = fxTrail(p,ray,last,next);
            let age = top-v;
            let glow = fxGlow(hit.x,0.041+0.018*exp(-sq(age/0.07)));
            let shade = 0.42+0.58*smoothstep(-0.18,0.39,next.z-center(0.063+v*0.872,time).z);
            let tint = mix(gold,vec3f(1,0.87,0.52),side);
            light=max(light,tint*glow*shade);
            last=next;
        }
        let a = last+0.4*normalize(stitch(top+0.004,side,time,front)-last);
        let needle = fxTrail(p,ray,last,a);
        rgb += light+gold*fxGlow(needle.x,0.056);
        rgb += vec3f(1,0.84,0.42)*fxStar(a-p,ray,0.089);
    }
    for (var i=0;i<87;i++) {
        let j = f32(i);
        let age = fract(0.66*time+j*0.571);
        let u = 0.05+0.90*hash21(vec2f(j,9));
        let a = j*2.39996;
        let r = radius(u,front)+0.29+1.81*age;
        let spark = center(u,time)+radial(a,r,0.48*age*age);
        let hue = mix(gold,lilac,smoothstep(front-0.06,front+0.06,u));
        let streak = fxTrail(p,ray,spark,spark+radial(a,0.146,0.084*age));
        rgb += hue*fxGlow(streak.x,0.022)*sin(age*3.14159);
    }
    return rgb;
}
