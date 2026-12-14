// Distance to a moving point from a unit camera ray and its depth along it.
fn mote(o: vec3f, d: vec3f, center: vec3f) -> vec2f {
    let v = center-o;
    let s = dot(v,d);
    let off = v-d*s;
    return vec2f(dot(off,off),s);
}

struct Pane {
    t: vec2f,
    normal: vec3f,
}

fn clip_face(o: vec3f, d: vec3f, n: vec3f, h: f32, hit: Pane) -> Pane {
    let c = dot(d,n);
    let t = (h-dot(o,n))/select(1e-7,c,abs(c)>1e-7);
    if (c<0.0 && t>hit.t.x) { return Pane(vec2f(t,hit.t.y),normalize(n)); }
    return Pane(vec2f(hit.t.x,select(hit.t.y,min(hit.t.y,t),c>0.0)),hit.normal);
}

// Planes bound the entrance and exit of each sheared hexagonal prism.
fn icicle(o: vec3f, d: vec3f, skew: vec2f, h: f32, w: f32, delta: f32) -> Pane {
    var hit = Pane(vec2f(0,200), vec3f(0));
    hit = clip_face(o,d,vec3f(0,-1,0),0.0,hit);
    for(var i=0; i<6; i++) {
        let a = f32(i)*1.047198 + delta;
        let xy = vec2f(cos(a),sin(a));
        let n = vec3f(xy.x, -dot(skew,xy),xy.y);
        hit = clip_face(o,d,n+vec3f(0,0.031,0),w,hit);
        hit = clip_face(o,d,n+vec3f(0,0.43,0),0.43*h,hit);
        if (hit.t.y < hit.t.x) { break; }
    }
    return hit;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o = ro*10.0 + vec3f(0,0.54,0);
    var col = studio(rd);
    var end = 100.0;
    if (rd.y < -0.001) {
        end = -o.y/rd.y;
        let p = (o+rd*end).xz;
        let grain = fbm(p*4.1);
        let r = length(p);
        let star = abs(sin(9.0*atan2(p.x,p.y) + grain*1.5));
        col += vec3f(0.133,0.52,1.0)*exp(-0.18*r*r)*(0.94*grain+0.63*exp(-8.4*star));
    }
    let pulse = 0.5 + 0.5*sin(time*2.7);
    var haze = 0.0;
    var glints = vec3f(0.0);
    for (var i=0;i<16;i++) {
        let k = f32(i);
        let a = k*2.39996 + 1.39;
        let n = vec2f(cos(a),sin(a));
        let u = hash21(vec2f(k,6.31));
        let v = hash21(vec2f(k,14.71));
        let outer = i>6;
        var tilt = n*select(0.26+0.34*v,0.68+0.54*v,outer);
        var offset = n*select(0.568,0.91+0.42*u,outer);
        var height = select(3.27+2.36*u,1.15+1.23*u,outer);
        var width = select(0.47+0.21*v,0.193+0.29*v,outer);
        if (i==0) {
            tilt=vec2f(0.078,-0.076);
            offset=vec2f(0.0);
            height=7.03;
            width=0.968;
        }
        let grow = 0.5+0.5*sin(1.93*time+0.8-v*2.5);
        height *= 0.785+0.215*grow;
        let start = o-vec3f(offset.x,0.0,offset.y);
        let tip = vec3f(tilt.x,1.0,tilt.y)*height;
        let dust = mote(start,rd,tip);
        haze += exp(-dust.x*3.66)*(0.15+0.5*grow);
        if (dust.x < 0.138) {
            let ray = tip-start-rd*dust.y;
            let cross_a = dot(ray,normalize(cross(rd,vec3f(0,1,0))));
            let cross_b = sqrt(max(0.0,dust.x-cross_a*cross_a));
            let blink = pow(max(0.0,cos(time*2.87+k*6.72)),7.0);
            glints += vec3f(0.735,0.95,1.0)*blink*exp(-dust.x*27.0)
                * (exp(-62.0*abs(cross_a))+exp(-88.0*cross_b));
        }
        let hit = icicle(start,rd,tilt,height,width,v*1.9);
        if (hit.t.x>=min(end,hit.t.y)) { continue; }
        end = hit.t.x;
        let p = start + rd*end;
        let nrm = hit.normal;
        let refl = reflect(rd,nrm);
        let light = max(dot(nrm,normalize(vec3f(-0.68,0.77,0.52))),0.0);
        let spec = pow(max(0.0,dot(refl,normalize(vec3f(-0.71,0.63,-0.26)))),21.0);
        let edge = pow(clamp(1.0+dot(nrm,rd),0.0,1.0),2.0);
        let deep = exp(-2.1*(hit.t.y-end));
        let lines = fbm3((p+refract(rd,nrm,0.72)*0.16)*vec3f(6.6,1.7,6.6));
        let stripe = exp(-20.0*abs(lines-0.38));
        let bands = smoothstep(0.42,0.71,lines);
        let lit = pow(max(0.0,p.y/height),3.1);
        let surge = exp(-6.0*abs(p.y - (fract(time*0.29+0.09*v)*9.0-1.0)));
        let gleam = pow(max(0.0,dot(refl,vec3f(sin(time),0.45,cos(time))*0.91)),22.0);
        col = vec3f(0.018,0.106,0.315)*(0.74+0.68*bands);
        col += vec3f(0.083,0.674,1.0)*(light*0.61+0.25*bands+0.146*stripe+0.33*surge);
        col += vec3f(0.576,0.953,1.0)*(spec+0.68*edge+deep*0.47+0.64*lit+0.95*gleam);
        col += vec3f(0.4,0.78,1.0)*exp(-1.85*p.y)*(0.6+0.6*pulse);
    }
    col += vec3f(0.116,0.61,1.0)*0.32*haze + glints;
    if (rd.y < -0.0001) {
        let ground = -o.y/rd.y;
        let p = (o+ground*rd).xz;
        let r = length(p);
        if (ground<=end && r<4.6) {
            let a=atan2(p.x,p.y);
            let branch = abs(fract(a*2.864789+0.5)-0.5);
            let vein = exp(-pow(branch*r*14.0,2.0));
            let fork = exp(-pow(abs(fract((r-branch)*4.5)-0.5)*18.0,2.0));
            let lace = (vein+fork*exp(-branch*6.0))*(1.0-smoothstep(1.5,3.86,r));
            col += vec3f(0.11,0.59,0.88)*lace*(0.34+0.38*pulse);
        }
    }
    for(var i=0;i<49;i++) {
        let k=f32(i);
        let h=fract(0.226*time+0.618034*k);
        let a=k*1.74+time*0.37;
        let r=1.24+2.02*hash21(vec2f(k,14.8));
        let m=mote(o,rd,vec3f(cos(a)*r,6.62*h,sin(a)*r));
        if(m.y<end && m.x<0.09) {
            col += vec3f(0.52,0.91,1.0)*sin(h*3.14159)*(1.4*exp(-m.x*1275.0)+0.24*exp(-m.x*76.0));
        }
    }
    return col;
}
