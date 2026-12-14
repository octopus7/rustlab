fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const aqua = vec3f(0.071,0.89,0.86);
const iris = vec3f(0.63,0.31,0.97);
const pearl = vec3f(1.0,0.72,0.66);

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

fn jewel(t: f32) -> vec3f {
    let a = t*1.46;
    return radial(a,0.53,1.32+0.89*sin(a));
}

fn coral(p: vec3f, d: vec3f, a: vec3f, b: vec3f, size: f32, tip: f32, old: vec4f) -> vec4f {
    let hit = branch(p,d,a,b,size,tip);
    if (hit.w<old.w) {return hit;}
    return old;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(0.18*sin(time*1.42));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let orb = jewel(time);
    let pulse = 0.5+0.5*sin(time*1.46);
    let phase = fract(time*1.46/fxTau+0.25);
    let wave = phase*4.53;
    let energy = sin(3.14159*phase);
    var rgb = studio(rd);
    var stop = 1e4;
    let hit = fxBall(o-orb,d,0.79);
    if (hit.y>hit.x) {
        stop=hit.x;
        let n = normalize(o+d*stop-orb);
        let v = reflect(d,n);
        let fresnel = 1.0-abs(dot(n,d));
        let key = 0.58+0.29*dot(n,normalize(vec3f(-0.57,0.69,0.43)));
        let refl = max(dot(v,normalize(vec3f(-0.46,0.86,0.41))),0.0);
        let strip = exp(-sq(7.8*(v.x-0.52)))*smoothstep(-0.69,0.71,v.z);
        let shift = n.y*3.17+fresnel*3.92+0.19*sin(time*2.2);
        let nacre = vec3f(0.74)+0.25*cos(vec3f(shift)+vec3f(0,2.09,4.19));
        rgb = nacre*(0.52+0.61*key)+pearl*(0.34*strip+pow(refl,26.0))+aqua*sq(fresnel)*0.69;
    }
    let water = fxPlane(o,d,vec3f(0,1,0),-2.42);
    var reef = vec4f(0,0,0,select(stop,min(stop,water),water>0.0));
    let limit = reef.w;
    var shade = 1.0;
    var color = vec3f(0);
    var caustics = vec3f(0);
    // Independent fans regenerate from a delayed wave passing the reef.
    for (var j=0;j<7;j++) {
        let f = f32(j);
        let a = f*fxTau/7.0+0.53;
        let r = 1.46+0.64*hash21(vec2f(f,9));
        let root = radial(a,r,-2.51);
        let offset = (o+d*water-root).xz;
        shade *= 0.29+0.71*smoothstep(0.13,0.51,length(offset));
        let sway = 0.12*sin(time*2.61+f);
        let growth = 0.5+0.5*sin(time*1.46-r*0.58-f*0.17);
        let height = (1.29+0.73*growth)*(0.84-0.32*sin(a));
        let trunk = radial(a+0.09,r+0.28,-2.41+height*0.37);
        let axis = radial(a+1.57+0.49*cos(f*17.43),0.73,0);
        let bend = radial(a,0.36+sway,0);
        let up = vec3f(0,height,0);
        let hue = mix(vec3f(1,0.18,0.22),vec3f(1,0.46,0.19),0.5+0.5*cos(f*3.8));
        let before = reef.w;
        reef = coral(o,d,root,trunk,0.23,0.156,reef);
        for (var i=-1;i<=1;i++) {
            let s = f32(i);
            let joint = trunk+axis*s*0.63+up*(0.24+0.09*s)+bend*abs(s);
            let top = joint+up*(0.34+0.11*cos(f*6.73+s))+axis*(0.26*s+sway);
            reef = coral(o,d,trunk,joint,0.132,0.108,reef);
            reef = coral(o,d,joint,top,0.11,0.088,reef);
            let twig = mix(joint,top,0.51)+bend*(-0.42+0.78*abs(s))+axis*(0.38*cos(f*6.71+s*7.24));
            let bud = twig+up*(0.17+growth*0.11)+axis*0.11*sin(f+3.11*s);
            reef = coral(o,d,mix(joint,top,0.21),twig,0.086,0.056,reef);
            reef = coral(o,d,twig,bud,0.062,0.059,reef);
            if (dot(bud-o,d)<reef.w+0.11) {
                caustics += pearl*growth*fxGlow(fxRay(bud-o,d),0.064);
            }
        }
        if (reef.w<before) {color=mix(iris*0.61,hue,0.31+0.69*growth);}
    }
    if (reef.w<limit) {
        stop=reef.w;
        let p = o+stop*d;
        let n = reef.xyz;
        let porous = noise3(p*23.0);
        let light = max(0.0,dot(n,normalize(orb-p)));
        let edge = sq(1.0-abs(dot(d,n)));
        let restoration = exp(-sq((length(p.xz)-wave)/0.58))*energy;
        rgb = color*(0.49+0.41*light+0.31*porous+0.14*n.y);
        rgb += pearl*(0.27*edge+0.34*pow(porous,5.0))+aqua*light*0.27*restoration;
        rgb *= smoothstep(-2.63,-2.04,p.y);
    } else if (stop>9e3 && rd.y< -0.0001) {
        stop = water;
        let p = (eye+rd*stop).xz;
        let r = length(p);
        let tide = 0.5+0.5*cos(17.1*r-5.37*time+noise2(p*5.6)*3.17);
        let foam = pow(tide,7.0)*smoothstep(0.18,0.89,fbm(p*8.7));
        let reflection = exp(-sq(dot(p,vec2f(rd.z,-rd.x))/0.57));
        let ring = fxGlow(r-wave,0.065)*energy;
        rgb += (aqua*(0.27+0.73*foam+1.25*ring)+iris*(0.28*tide+0.69*reflection))*shade*exp(-sq(r/3.01));
    }
    rgb += caustics*0.58;
    // Three streams pour from the ascending pearl into the growing coral.
    for (var j=0;j<3;j++) {
        let f = f32(j);
        var last = orb;
        var trail = vec3f(0.0);
        for (var i=1;i<=29;i++) {
            let u = f32(i)/29.0;
            let a = time*1.81+f*2.094395+u*3.71;
            let pos = mix(orb,vec3f(0,-2.34,0),u)+radial(a,1.94*u+0.75*sin(3.14*u),0);
            let thread = fxTrail(o,d,last,pos);
            if (thread.z<stop) {
                let v = u+(thread.y-1.0)/29.0;
                let brightness = 0.46+0.54*pow(0.5+0.5*cos(18.0*v-time*6.41),2.0);
                let width = 0.116-0.061*v;
                let light = fxGlow(thread.x,width)+0.13*fxGlow(thread.x,width*2.7);
                trail=max(trail,mix(aqua,iris,v)*light*brightness);
            }
            last=pos;
        }
        rgb += trail;
    }
    rgb += aqua*(0.21+0.18*pulse)*exp(-sq(fxRay(orb-o,d)/1.52))*smoothstep(-2.05,0.18,stop-dot(orb-o,d));
    // A moving highlight skims the nacre, disappearing behind the pearl
    // when the orbit carries it around the far side.
    let gleam = orb+radial(1.13*time,0.58,0.494);
    rgb += pearl*fxStar(gleam-o,d,0.064)*smoothstep(-0.17,0.05,stop-dot(gleam-o,d));
    for (var i=0;i<41;i++) {
        let j = f32(i);
        let u = fract(0.21*time+j*0.75487);
        let seed = hash21(vec2f(j,17.6));
        let q = radial(j*1.37+0.38*sin(time+j),1.67+seed*1.6,-1.87+u*5.51);
        if (dot(q-o,d)>stop) {continue;}
        let r = (0.056+0.134*seed*seed)*sin(3.14159*u);
        let depth = fxBall(o-q,d,r);
        if (depth.y>depth.x) {
            let n = normalize(o+d*depth.x-q);
            let edge = pow(1.0-abs(dot(n,d)),1.32);
            let glint = pow(max(0.0,dot(n,normalize(-d+vec3f(-0.43,0.66,0.15)))),17.0);
            rgb += mix(iris,aqua,u)*(0.11+0.97*edge)+vec3f(glint);
        }
        rgb += aqua*0.16*fxGlow(fxRay(q-o,d),r+0.02)*sin(3.14159*u);
    }
    return rgb;
}
