fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const blue = vec3f(0.044,0.36,0.91);
const mint = vec3f(0.058,0.89,0.77);
const ice = vec3f(0.54,0.91,1.0);

fn crown(t: f32) -> vec3f {
    return vec3f(0,2.27+0.27*sin(2.27*t),0);
}

fn channel(u: f32,t: f32) -> vec3f {
    let angle = -0.39*t+1.01*u-0.21*sin(4.13*u+1.7*t);
    let r = 2.41*(1.0-u)+1.78*sin(3.14159*u);
    let height = mix(-2.44,crown(t).y,u);
    return vec3f(angle,r,height);
}

fn stream(u: f32,j: f32,t: f32) -> vec3f {
    let coord = channel(u,t);
    return radial(coord.x+j*fxTau/7.0,coord.y,coord.z);
}

// The sheet spreads along each current's tangent, then pinches back
// into a round column before it reaches the suspended source.
fn layer(p: vec3f,t: f32) -> vec4f {
    let u = clamp((p.y+2.44)/(crown(t).y+2.44),0.0,1.0);
    let track = channel(u,t);
    let local = fxFold(fxRotate(-track.x)*p.xz,7.0);
    let wave = sin(u*18.2-t*6.71+local.z*fxTau/7.0);
    let width = 0.149+0.194*sq(sin(u*3.14159))+0.061*wave;
    let depth = 0.116+0.041*sin(41.6*u-9.1*t+local.y*9.31);
    let ripple = 0.061*sin(24.1*u+4.7*local.y-t*8.71);
    let v = vec2f((local.x-track.y+ripple)/depth,local.y/width);
    let dist = (length(v)-1.0)*min(depth,width);
    let shell = max(dist,abs(track.z-p.y)-0.079);
    return vec4f(shell,u,v);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let bubble = length(p-crown(t))-0.74-0.051*sin(4.31*t);
    let sheet = layer(p,t);
    if (bubble<sheet.x) {return vec2f(bubble*0.36,2);}
    return vec2f(sheet.x*0.36,1);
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
    for (var i=0; i<171 && z<span.y; i++) {
        let hit = field(eye+rd*z,t);
        if (hit.x<0.004) {return vec2f(z,hit.y);}
        z += 0.84*hit.x;
    }
    return vec2f(1e4,0);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let hit = trace(eye,rd,time,vec3f(3.68,3.44,3.68));
    let orb = crown(time);
    let floorZ = fxPlane(eye,rd,vec3f(0,1,0),-2.46);
    var rgb = studio(rd);
    var stop = hit.x;
    if (hit.y>0.0) {
        let p = eye+rd*stop;
        let n = normal(p,time);
        let v = reflect(rd,n);
        let ray = refract(rd,n,0.72);
        let rim = pow(1.0-abs(dot(n,rd)),1.61);
        let key = max(0.0,dot(v,normalize(vec3f(-0.78,0.69,0.41))));
        let stripe = exp(-sq((v.x+0.41)*6.9))*smoothstep(-0.41,0.74,v.z);
        let ripple = fbm3(3.12*p+ray*1.29-vec3f(0,time*4.71,0));
        if (hit.y==1.0) {
            let local = layer(p,time);
            let edge = abs(local.w);
            let pulse = pow(0.5+0.5*cos(local.y*17.91-time*7.63),4.0);
            let bright = 0.41+0.26*pulse;
            rgb = mix(blue,mint,local.y)*(0.19+0.46*ripple+0.11*abs(n.y));
            rgb += ice*(bright*edge+0.46*rim+0.36*stripe+pow(key,19.0));
            rgb += mint*0.42*pulse*exp(-sq(local.w*3.2));
            rgb += ice*0.73*pow(smoothstep(0.44,0.78,ripple),3.0);
        } else {
            let a = atan2(n.z,n.x);
            let knot = pow(0.5+0.5*cos(7.0*a+4.76*time+8.31*n.y),5.0);
            rgb = mix(blue,mint,ripple)*(0.66+0.31*n.y);
            rgb += ice*(0.69*rim+0.43*stripe+0.31*knot+pow(key,19.0));
        }
    } else if (floorZ>0.0) {
        stop=floorZ;
        let p = (eye+rd*floorZ).xz;
        let r = length(p);
        let surf = noise2(p*7.92-time*0.41);
        let lines = pow(0.5+0.5*cos(19.1*r+time*6.42+surf*3.2),6.0);
        let uv = fxFold(fxRotate(-channel(0.0,time).x)*p,7.0);
        let q = uv.xy-vec2f(2.41,0);
        let splash = exp(-sq(length(q)/0.57));
        let ring = fxGlow(length(q)-fract(time*0.81)*1.21,0.036)*sin(fract(time*0.81)*3.14159);
        let reflection = exp(-sq(dot(p,vec2f(rd.z,-rd.x))/0.87));
        rgb += (blue*(0.32+0.69*lines)+mint*(0.36*reflection+0.46*ring+0.98*splash))*exp(-sq(r/3.29));
    }
    rgb += mint*0.27*exp(-sq(fxRay(orb-eye,rd)/1.44));
    let lightPoint = orb+radial(time*2.04,0.62,0.39);
    rgb += ice*fxStar(lightPoint-eye,rd,0.091)*smoothstep(-0.21,0.0,stop-dot(lightPoint-eye,rd));
    for (var j=0;j<7;j++) {
        let f = f32(j);
        let origin = stream(0.0,f,time);
        rgb+=ice*0.47*exp(-sq(fxRay(origin-eye,rd)/0.36))*smoothstep(-0.44,0.09,stop-dot(origin-eye,rd));
        for (var k=0;k<11;k++) {
            let id = f*11.0+f32(k);
            let u = fract(time*1.23+id*0.61803);
            let splash = origin+radial(id*2.39996,(1.0-u)*0.87,1.87*u*(1.0-u));
            if (dot(splash-eye,rd)>stop) {continue;}
            rgb += ice*fxGlow(fxRay(splash-eye,rd),0.023+0.019*sin(id)*sin(id))*sin(3.14159*u);
        }
    }
    for (var i=0;i<141;i++) {
        let j = f32(i);
        let v = fract(time*0.51+0.61803*j);
        let seed = hash21(vec2f(j,31.71));
        let pos = stream(v,floor(j/20.0),time)+radial(j*2.08+v*4.18,0.29+seed*0.53,0.0);
        if (dot(pos-eye,rd)>stop) {continue;}
        let r = 0.017+0.036*seed;
        let light = fxGlow(fxRay(pos-eye,rd),r);
        rgb += mix(ice,mint,v)*light*sin(3.14159*v);
    }
    for (var i=0;i<34;i++) {
        let j = f32(i);
        let v = fract(time*0.66+j*0.5813);
        let r = 0.37+0.94*hash21(vec2f(j,7.1));
        let angle = j*2.39;
        let pos = radial(angle,r,mix(orb.y,-2.44,v*v));
        let trail = fxTrail(eye,rd,pos,pos+vec3f(0,0.23*v,0));
        if (trail.z<stop) {rgb+=ice*fxGlow(trail.x,0.028)*sin(3.14159*v);}
    }
    return rgb;
}
