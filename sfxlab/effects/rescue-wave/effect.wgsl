fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const sea=vec3f(0.055,0.36,0.86);
const cyan=vec3f(0.081,0.81,0.94);
const ivory=vec3f(0.87,0.99,1.0);
const gold=vec3f(1.0,0.83,0.39);

fn unite(x: f32,y: f32,k: f32) -> f32 {
    let h=max(k-abs(x-y),0.0)/k;
    return min(x,y)-0.25*h*h*k;
}

fn flipper(p: vec3f,h: f32,half: f32) -> f32 {
    let u=clamp(p.z/h,0.0,1.0);
    let v=vec2f(p.x+0.51*u,p.z-u*h);
    let cut=length(v)-half*(1.0-u*0.85);
    return max(cut,abs(p.y)-0.089*(1.0-0.78*u));
}

fn field(p: vec3f,t: f32) -> vec2f {
    let flex=sin(4.57*t);
    let y=p.y+0.139*sq(p.x-0.41)-0.079*sq(min(p.x,0.0))*flex;
    let q=vec3f(p.x,y,abs(p.z));
    let x=clamp(q.x,-1.83,1.04);
    let radius=0.116+0.51*smoothstep(-2.14,0.81,x);
    let torso=length(vec3f(q.x-x,q.y,1.14*q.z))-radius;
    let beak=fxRod(q,vec3f(1.37,-0.16,0),vec3f(2.059,0.067,0))-0.139;
    var body=unite(torso,beak,0.15);
    let sail=flipper(q.xzy-vec3f(-0.091,0,0.36),0.61,0.41);
    let fin=flipper(q-vec3f(0.67,-0.16-0.38*q.z,0.27),0.79,0.22);
    let tail=flipper(q-vec3f(-1.81,p.z*0.47,0),0.93,0.29);
    body=unite(body,min(sail,min(fin,tail)),0.091);
    let eye=length(q-vec3f(1.142,0.019,0.536))-0.084;
    let stripe=q.y+0.24+0.076*sin(4.57*q.x);
    if(eye<body){return vec2f(eye*0.73,3.0);}
    return vec2f(body*0.51,select(1.0,2.0,stripe<0.0 && fin>0.02));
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

fn wake(u: f32,t: f32) -> vec3f {
    let a=fxTau*u;
    let r=(2.71+0.31*sin(3.0*a+t))*(1.0-0.61*sq(u));
    let h=-1.87+0.16*sin(a*4.0+t*3.23)+0.61*u;
    return radial(a+1.36*t,r,h);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let t=1.94*time-3.89;
    let a=time*0.541-1.07;
    let b=mat3x3f(radial(a,1.0,0.0),vec3f(0,1,0),radial(a+1.570796,1.0,0.0));
    let o=transpose(b)*(10.0*(ro-fxCenter));
    let d=transpose(b)*rd;
    let center=vec3f(0.97*sin(t),0.72+0.62*cos(t),0.49*cos(t));
    let swing=fxRotate(0.49*sin(t)-0.171);
    let p=vec3f(swing*(o-center).xy,o.z-center.z);
    let v=vec3f(swing*d.xy,d.z);
    let hit=trace(p,v,time,vec3f(2.52,2.73,1.41));
    var rgb=fxFloor(ro,rd,cyan*0.26,0.26);
    if(hit.x<100.0){
        let q=p+hit.x*v;
        let n=normal(q,time);
        let rim=sq(1.0-abs(dot(n,v)));
        let vLight=reflect(v,n);
        let sheen=exp(-sq((vLight.y-0.49)*6.0));
        let light=0.65+0.27*n.y;
        let ripple=fbm3(q*3.57-vec3f(1.24*time,0,0));
        rgb=mix(sea,cyan,ripple*0.79)*light;
        if(hit.y==2.0){rgb=ivory*(0.61+0.19*n.y);}
        rgb+=ivory*(0.79*rim+0.38*sheen);
        if(hit.y==3.0){rgb=vec3f(0.004,0.012,0.042)+ivory*0.71*sheen;}
    }
    for(var k=0;k<4;k++){
        let f=f32(k);
        var last=wake(0.0,time+f*0.081);
        var light=vec3f(0);
        for(var i=1;i<=57;i++){
            let u=f32(i)/57.0;
            let next=wake(u,time+f*0.081)+radial(u*27.1,0.16*f,0.11*f*sin(u*12.56+time));
            let h=fxTrail(o,d,last,next);
            if(h.z<hit.x){
                let w=0.041+0.039*sq(sin(u*14.1-time*3.0+f));
                light=max(light,mix(sea,cyan,u)*0.69*fxGlow(h.x,w)*sin(u*3.14159));
            }
            last=next;
        }
        rgb+=light;
    }
    for(var i=0;i<127;i++){
        let j=f32(i);
        let h=hash21(vec2f(j,21));
        let u=fract(time*0.41+j*0.61803);
        let angle=j*2.57+u*1.91;
        let q=radial(angle,1.37+1.93*u,-2.03+(1.42+2.93*h)*4.0*u*(1.0-u));
        let delta=q-o;
        if(dot(delta,d)>hit.x){continue;}
        let w=(0.023+0.054*h)*sin(u*3.14159);
        let dist=fxRay(delta,d);
        let bubble=1.0-smoothstep(w,w+0.013,dist);
        rgb+=mix(sea,ivory,h)*bubble*0.81+cyan*0.28*fxGlow(dist-w,0.019)*sin(u*3.14159);
    }
    let orb=vec3f(0,-0.97+0.18*cos(t*2.0),0);
    if(dot(orb-o,d)<hit.x){rgb+=gold*fxGlow(fxRay(orb-o,d),0.249)+ivory*fxStar(orb-o,d,0.069);}
    return rgb+sea*0.21*exp(-sq(fxRay(o,d)/2.26));
}
