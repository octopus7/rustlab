// A ten-point diadem rises from liquid gold. Every sector owns its own
// emitter and the matching impact ring. Relative coordinates rotate together.
fn crown(p: vec3f) -> vec2f {
    let radius = length(p.xz);
    let section = fxFold(p.xz,10.0);
    let small = section.z - 2.0*floor(0.5*section.z);
    let side = abs(section.y);
    let h = p.y;
    let u = radius - 0.232 - 0.072*h;
    let stripe = max(abs(h-0.049)-0.046, abs(u)-0.012)-0.002;
    let steps = length(vec2f(u-0.007, abs(h-0.048)-0.041))-0.010;
    let rim = length(vec2f(u-0.011, abs(h-0.047)-0.028))-0.004;
    let ht = 0.298-0.097*small;
    let arc = u - 0.72*max(0.0,h-0.11)*max(0.0,h-0.11);
    let plane = abs(arc)-0.007;
    let bevel = (side + 0.073*(h-ht)/(ht-0.086))*0.86;
    let point = max(max(0.083-h,plane),bevel)-0.003;
    let throat = (abs(h-0.151+0.02*small)*0.36 + side - (0.017-0.008*small));
    let fillet = length(vec2f(arc-0.007,bevel+0.005))-0.004;
    let spike = max(min(point,fillet),max(-throat,0.083-h));
    let peak = length(vec2f(length(vec2f(arc,section.y)),h-ht))-0.012;
    let bead = length(vec2f(h-0.046, side-0.043))-0.006;
    let joinery = max(bead,abs(u-0.016)-0.005);
    let mount = abs(h-0.051)*0.76+side;
    let socket = max(abs(u-0.013)-0.009, (mount-0.034)*0.8);
    let garnet = (mount+abs(u-0.017)*0.95-0.029)*0.63;
    let gold = min(min(min(stripe, steps),min(spike,peak)),min(min(joinery,rim),socket));
    let inner = max(abs(u-0.014)-0.0035,max(abs(h-0.048)-0.019,0.036-mount));
    var shape = vec2f(gold,1);
    if inner<shape.x {shape=vec2f(inner,2);}
    if garnet<shape.x {shape=vec2f(garnet,3);}
    return shape;
}

fn trace(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let rise = 0.262+0.026*sin(time*1.94);
    let tilt = fxRotate(-0.56*time);
    let eye = tilt*ro.xz;
    let ray = tilt*rd.xz;
    let o = vec3f(eye.x,ro.y-rise,eye.y);
    let d = vec3f(ray.x,rd.y,ray.y);
    let ground = fxPlane(o,d,vec3f(0,1,0),-rise);
    let volume = boxRange(o,d,vec3f(-0.318,-0.021,-0.318),vec3f(0.318,0.318,0.318));
    var col = fxFloor(ro,rd,vec3f(0.13,0.047,0.015),0.35);
    var t = volume.x;
    var depth = select(20.0,ground,ground>0.0);
    let orange = vec3f(1.0,0.35,0.031);
    for(var i=0;i<110 && t<volume.y;i++) {
        let p = o+t*d;
        let hit = crown(p);
        if hit.x<0.00036 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*crown(p+e.xyy).x + e.yyx*crown(p+e.yyx).x
                + e.yxy*crown(p+e.yxy).x + e.xxx*crown(p+e.xxx).x);
            depth=t;
            let fleck=0.86+noise3(p*280.0)*0.21;
            let bronze=vec3f(1.0,0.62,0.18);
            let tint=select(bronze,vec3f(0.022,0.29,0.34),hit.y>1.5);
            col=fxBrass(n,d,tint)*fleck;
            let melt=exp(-abs(p.y)*34.0);
            col+=orange*melt*(1.0+0.27*sin(9.0*atan2(p.z,p.x)-time*4.4));
            if hit.y>2.5 {
                let l=max(dot(n,normalize(vec3f(-1.0,0.7,0.6))),0.0);
                let refl=reflect(d,n);
                col=vec3f(0.38,0.004,0.07)+vec3f(1.0,0.062,0.11)*l;
                col+=vec3f(1.0,0.23,0.14)*pow(abs(refl.x),5.0);
                col+=vec3f(1.0,0.7,0.47)*pow(abs(refl.z),12.0);
            }
            break;
        }
        t+=hit.x*0.79;
    }
    for(var i=0;i<10;i++){
        let k=f32(i);
        let seed=hash21(vec2f(1.9,k));
        let age=fract(time*(0.87+seed*0.35)+k*0.618);
        let a=fxTau*k/10.0;
        let r=fxPolar(a);
        let tall=select(0.201,0.298,i%2==0);
        let top=r*(0.232+0.072*tall+0.72*(tall-0.11)*(tall-0.11));
        let delta=vec3f(top.x,tall,top.y)-o;
        let gem=vec3f(r.x*0.283,0.056,r.y*0.283)-o;
        if dot(gem,d)<depth+0.008 {
            let glint=pow(max(0.0,sin(time*2.80+a*3.0)),10.0);
            col+=vec3f(1.0,0.64,0.43)*glint*fxStar(gem,d,0.0038);
        }
        if dot(delta,d)<depth+0.014 {
            let pulse=pow(0.5+0.5*sin(time*2.8+a),5.0);
            col+=vec3f(1.0,0.71,0.29)*(0.16+pulse)*fxStar(delta,d,0.005);
        }
        // The free drop leaves a short stretched neck on the still-liquid rim.
        let u=min(1.0,age/0.72);
        let hold=max(age-0.72,0.0)/(0.87+seed*0.35);
        let drop=fxPolar(a-u*0.24-hold*0.56)*0.230;
        let pos=vec3f(drop.x,-rise*u*u,drop.y);
        let streak=vec3f(-drop.y*0.011,0.041*u,drop.x*0.011);
        let neck=0.016+0.057*pow(max(0.0,sin(2.0*fxTau*age)),2.0);
        let drip=fxTrail(o,d,vec3f(r.x*0.23,0,r.y*0.23),vec3f(r.x*0.23,-neck,r.y*0.23));
        if drip.z < depth+0.003 && drip.x<0.057 {
            col+=orange*fxGlow(drip.x,0.009-0.005*drip.y)*(1.0-0.45*drip.y)*(1.0-smoothstep(0.021,0.057,drip.x));
        }
        if age<0.72 {
            let trail=fxTrail(o,d,pos,pos+streak);
            if trail.z<depth && trail.x<0.089 {
                let w=0.011-0.008*trail.y;
                col+=vec3f(1.0,0.56,0.12)*1.35*fxGlow(trail.x,w)*(1.0-smoothstep(0.029,0.089,trail.x));
                col+=vec3f(0.69,0.49,0.24)*fxGlow(trail.x,w*0.33);
            }
        }
        if ground>0.0 && depth==ground {
            let p=(o+d*ground).xz;
            let splash=length(p-drop);
            let stage=clamp((age-0.72)/0.28,0.0,1.0);
            let ring=fxGlow(splash-0.097*sqrt(stage),0.0038);
            col+=orange*ring*(1.0-stage)*smoothstep(0.70,0.73,age);
            col+=orange*exp(-splash*23.0)*(0.13+0.25*sin(3.14159*age));
        }
    }
    let center=vec3f(0,0.075,0)-o;
    let near=fxRay(center,d);
    col+=vec3f(0.21,0.061,0.013)*exp(-near*near*30.0)*smoothstep(-0.24,0.15,depth-dot(center,d));
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
