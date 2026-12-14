fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

fn field(p: vec3f,t: f32) -> vec2f {
    let y = p.y;
    let x = abs(p.x);
    let breadth = 1.14-0.19*clamp(y,-1.71,1.77);
    let q = vec3f((x-1.38+0.21*y)/breadth,(y+0.45)/2.37,p.z/1.09);
    let inside = length(q)-1.0;
    let base = -2.031-y-0.19*(x-1.72)+0.079*cos(2.9*x+t);
    let cut = 0.16-x;
    let lo = max(inside,cut);
    let bevel = max(max(lo,base),0.7071*(lo+base+0.21));
    return vec2f(bevel*0.66,1.0);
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
    for (var i=0; i<120 && z<span.y; i++) {
        let hit = field(eye+rd*z,t);
        if (hit.x<0.004) {return vec2f(z,hit.y);}
        z += 0.84*hit.x;
    }
    return vec2f(1e4,0);
}

const sky = vec3f(0.19,0.67,1.0);
const mint = vec3f(0.19,1.0,0.59);
const deep = vec3f(0.069,0.15,0.57);

fn airway(o: vec3f,d: vec3f,a: vec3f,b: vec3f,w: f32,t: f32) -> vec3f {
    let hit = fxTrail(o,d,a,b);
    let h = mix(a.y,b.y,hit.y);
    let flow = 0.5+0.5*sin(h*4.73+t*5.84);
    let pulse = 0.57+0.43*flow;
    let hue = mix(mint,sky,smoothstep(-1.64,1.64,h));
    return hue*fxGlow(hit.x,w)*pulse + vec3f(0.68,0.96,1.0)*fxGlow(hit.x,w*0.26)*0.38;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    let yaw = fxRotate(-0.67*sin(1.29*time));
    let o = vec3f(yaw*eye.xz,eye.y).xzy;
    let d = vec3f(yaw*rd.xz,rd.y).xzy;
    let breath = 0.5-0.5*cos(2.21*time);
    let scale = 0.84+0.21*breath;
    var rgb = fxFloor(ro,rd,sky*0.21,0.29);
    let root = vec3f(0,0.38,0);
    let inlet = vec3f(0,2.27,0);
    var veins = airway(o,d,inlet,root,0.136,time);
    for (var i=0;i<11;i++) {
        let h = 0.66+f32(i)*0.145;
        let line = fxTrail(o,d,vec3f(-0.172,h,0),vec3f(0.172,h,0));
        rgb += sky*fxGlow(line.x,0.024)*0.53;
    }
    let p = o/scale;
    let hit = trace(p,d,time,vec3f(3.45,2.79,1.52));
    if (hit.y>0.0) {
        let q = p+d*hit.x;
        let n = normal(q,time);
        let rim = pow(1.0-abs(dot(n,d)),1.57);
        let reflections = 0.5+0.5*sin(n.x*4.26-q.y*4.47+time*2.31);
        let curl = fbm3(q*2.41-vec3f(0,time,0));
        let hue = mix(deep,mint,0.31*breath+0.41*reflections);
        let pulse = exp(-sq((q.y-2.17+4.51*fract(time*0.352))/0.26));
        rgb += hue*(0.16+0.53*rim+0.23*curl)+sky*(0.54*rim+0.13*pulse);
    }
    for (var side=-1;side<=1;side+=2) {
        let s = f32(side);
        let base = vec3f(s*1.21,0.019,0.0)*scale;
        veins=max(veins,airway(o,d,root,base,0.118,time));
        // Every branch follows the expansion of its own lobe.
        for (var j=0;j<7;j++) {
            let f = f32(j);
            let u = f/6.0;
            let x = 0.24+0.76*sin(u*3.14159);
            let end = vec3f(s*(1.01+0.94*x+u*0.52),1.49-3.45*u,0.29*cos(f*3.47))*scale;
            let joint = mix(base,end,0.56)+vec3f(0.131*s*cos(f),0.16*cos(1.27*f),0.091);
            veins=max(veins,airway(o,d,base,joint,0.063,time));
            veins=max(veins,airway(o,d,joint,end,0.042,time));
            let twig = end+vec3f(-s*(0.28+0.29*u),0.16*cos(f),0.28)*scale;
            veins=max(veins,airway(o,d,joint,twig,0.031,time));
            let pulse = pow(0.5+0.5*cos(2.21*time+f*0.39),3.0);
            for (var k=0;k<4;k++) {
                let a = f32(k);
                let u2 = fract(time*0.51+0.25*a+0.32*f);
                let bud = end+radial(2.39*a+f,0.29*u2,0.26*cos(f+a)*u2);
                rgb += mint*fxGlow(fxRay(bud-o,d),0.023+0.012*cos(f+a))*sin(3.14159*u2);
            }
            rgb += mint*pulse*fxStar(end-o,d,0.058);
        }
        // Two curled currents reverse direction at the turn of the breath.
        for (var j=0;j<4;j++) {
            let f = f32(j);
            var prev = inlet;
            var glow = vec3f(0);
            for (var k=1;k<=41;k++) {
                let v = f32(k)/41.0;
                let a = v*5.42+f*0.092;
                let x = (1.0-cos(a))*1.56+0.41*v;
                let y = 2.27+1.33*sin(a)-3.7*v;
                let z = sin(8.7*v+time*2.31+f*0.73)*(0.18+1.27*v);
                let point = vec3f(s*x*(0.91+0.16*breath)+s*f*v*0.089,y,z);
                let line = fxTrail(o,d,prev,point);
                let t = v+(line.y-1.0)/41.0;
                let pulse = exp(-sq((t-breath)/0.123));
                let fade = sin(3.14159*t);
                let width = 0.016+0.037*pulse;
                let hue = mix(sky,mint,breath);
                glow=max(glow,hue*fxGlow(line.x,width)*(0.17+0.88*pulse)*fade);
                prev=point;
            }
            rgb+=glow;
        }
    }
    rgb += veins;
    for (var i=0;i<64;i++) {
        let j = f32(i);
        let u = fract(time*0.38+j*0.754877);
        let a = j*2.39996+u*3.14;
        let pos = radial(a,0.23+u*1.49,2.17+1.67*u);
        rgb += sky*fxGlow(fxRay(pos-o,d),0.027+0.021*cos(j))*sin(3.14159*u);
    }
    return rgb;
}
