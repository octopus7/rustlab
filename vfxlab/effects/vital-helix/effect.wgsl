fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const mint = vec3f(0.064,0.93,0.69);
const azure = vec3f(0.025,0.42,1.0);
const coral = vec3f(1.0,0.23,0.29);
const citrus = vec3f(1.0,0.76,0.14);

fn strand(u: f32, side: f32, t: f32) -> vec3f {
    let a = 11.61*u + t*1.29 + 3.141593*side;
    let r = 1.11 + 0.11*sin(u*8.27-t*3.09);
    return radial(a,r,(u-0.5)*6.93);
}

fn bead(o: vec3f, d: vec3f, center: vec3f, radius: f32, hue: vec3f, old: vec4f) -> vec4f {
    let depth = fxBall(o-center,d,radius);
    if (depth.y<depth.x || depth.x>old.w) {return old;}
    let n = normalize(o+d*depth.x-center);
    let shine = pow(max(dot(reflect(d,n),normalize(vec3f(-0.74,0.2,0.77))),0.0),13.0);
    let edge = pow(1.0-abs(dot(n,d)),2.0);
    let light = dot(n,normalize(vec3f(-0.79,1.0,0.32)));
    return vec4f(hue*(0.69+0.27*light)+vec3f(0.92,0.97,1.0)*(shine+0.68*edge),depth.x);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let axis = fxRotate(0.51+0.16*sin(time));
    let o = vec3f(axis*eye.xy,eye.z);
    let d = vec3f(axis*rd.xy,rd.z);
    var img = vec4f(fxFloor(ro,rd,mint*0.14,0.27),1e4);
    let wave = fract(0.29*time)*1.48-0.24;
    let activation = sin(3.14159*clamp(wave,0.0,1.0));
    for (var i=0; i<=19; i++) {
        let u = f32(i)/19.0;
        let pulse = exp(-sq((u-wave)/0.106));
        let a = strand(u,0.0,time);
        let b = strand(u,1.0,time);
        let r = (0.128+0.065*pulse)*(1.0+0.12*sin(u*26.21+time*2.6));
        img = bead(o,d,a,r,mix(azure,mint,u),img);
        img = bead(o,d,b,r,mix(coral,citrus,u),img);
    }
    // Occlude distant bonds where the front helical backbone crosses the ray.
    var occlusion = img.w;
    for (var side=0;side<2;side++) {
        var last = strand(0.0,f32(side),time);
        for (var i=1;i<=57;i++) {
            let p = strand(f32(i)/57.0,f32(side),time);
            let hit = fxTrail(o,d,last,p);
            if (hit.x<0.068) {occlusion=min(occlusion,hit.z+0.11);}
            last = p;
        }
    }
    var rgb = img.rgb;
    // A short gap runs just ahead of the repair wave. Both halves of each
    // bond reconnect in place, then the energy fades back to a soft core.
    for (var i=0;i<=19;i++) {
        let u = f32(i)/19.0;
        let pulse = exp(-sq((u-wave)/0.091));
        let opening = 0.87*exp(-sq((u-wave-0.112)/0.081));
        let a = strand(u,0.0,time);
        let b = strand(u,1.0,time);
        let hit = fxTrail(o,d,a,b);
        let gap = (1.0-2.0*abs(hit.y-0.5))-1.0+opening;
        let dist = length(vec2f(hit.x,max(gap,0.0)));
        if (hit.z<occlusion) {
            let hue = mix(mix(azure,mint,u),mix(coral,citrus,u),smoothstep(0.45,0.55,hit.y));
            rgb += hue*(0.59+0.63*pulse)*fxGlow(dist,0.038+0.021*pulse);
            rgb += vec3f(0.81,1.0,0.93)*pulse*fxGlow(dist,0.016);
        }
    }
    for (var j=0;j<2;j++) {
        let side = f32(j);
        var last = strand(0.0,side,time);
        var core = vec3f(0);
        for (var i=1;i<=76;i++) {
            let u = f32(i)/76.0;
            let p = strand(u,side,time);
            let hit = fxTrail(o,d,last,p);
            if (hit.z<occlusion) {
                let pulse = exp(-sq((u-wave)/0.086));
                let hue = mix(mix(azure,mint,u),mix(coral,citrus,u),side);
                let band = hue*(fxGlow(hit.x,0.076)*0.84+fxGlow(hit.x,0.22)*0.084);
                core = max(core,band+vec3f(0.86,1.0,0.95)*fxGlow(hit.x,0.031)*(0.62+0.76*pulse));
            }
            last = p;
        }
        rgb += core;
    }
    let center = vec3f(0,(wave-0.5)*6.93,0);
    if (activation>0.0) {
        var last = center+radial(0.0,1.71,0.0);
        var scan = vec3f(0.0);
        for (var i=1;i<=64;i++) {
            let a = f32(i)*fxTau/64.0;
            let p = center+radial(a,1.71,0);
            let hit = fxTrail(o,d,last,p);
            let angle = a-(1.0-hit.y)*fxTau/64.0;
            let hue = mix(citrus,mint,0.5+0.5*cos(angle+time));
            let tick = pow(max(cos(angle*22.0+time*4.3),0.0),6.0);
            if (hit.z<occlusion) {
                scan=max(scan,hue*fxGlow(hit.x,0.019+0.025*tick));
            }
            last=p;
        }
        rgb += scan*activation;
    }
    rgb += mint*activation*0.21*exp(-sq(fxRay(o-center,d)/1.59));
    for (var i=0;i<55;i++) {
        let j = f32(i);
        let a = fract(0.32*time+0.61803*j);
        let p = radial(j*3.73+a*2.46,1.66+0.61*hash21(vec2f(j,93)),7.2*a-3.6);
        if (dot(p-o,d)>img.w) {continue;}
        let width = 0.014+0.033*hash21(vec2f(j,31));
        let hue = mix(mint,citrus,0.5+0.5*cos(j*2.43));
        rgb += hue*fxStar(p-o,d,width)*0.61*sin(3.14159*a);
    }
    return rgb;
}
