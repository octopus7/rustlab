fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const jade=vec3f(0.021,0.49,0.179);
const lime=vec3f(0.71,0.96,0.089);
const sun=vec3f(1.0,0.65,0.081);
const ivory=vec3f(1.0,0.96,0.59);

fn unfold(t: f32,i: f32) -> f32 {
    let phase=sin(1.93*t-1.81-0.61*i);
    return 0.13+0.94*smoothstep(-1.0,0.121,phase);
}

fn leaf(p: vec3f,t: f32,i: f32) -> vec3f {
    let q=fxRotate(0.27*t-1.24+1.5707963*i)*p.xy;
    let turn=fxRotate(-0.96+0.78*unfold(t,i));
    let v=turn*vec2f(q.x,p.z);
    let fold=0.23*abs(q.y)-0.101*sq(v.x-1.04);
    return vec3f(v.x,q.y,v.y-fold);
}

fn stem(u: f32,t: f32) -> vec3f {
    return vec3f(-1.21*sq(u)+0.31*sin(t+4.31*u)*u,-3.07*u,-0.56*u+0.31*sin(6.21*u)*u);
}

fn field(p: vec3f,t: f32) -> vec2f {
    var hit=vec2f(length(p)-0.19,0.0);
    for(var i=0;i<4;i++){
        let q=leaf(p,t,f32(i));
        let side=abs(q.y);
        let dist=length(vec2f(q.x-1.39,side-0.548))-0.626;
        let point=max((side-0.849*q.x)*0.751,q.x-1.39);
        let thick=0.061+0.039*exp(-13.0*side);
        let h=max(min(dist,point),abs(q.z)-thick);
        if(h<hit.x){hit=vec2f(h,f32(i+1));}
    }
    let v=clamp(-p.y/3.07,0.0,1.0);
    let stalk=fxRod(p,stem(max(0.0,v-0.057),t),stem(min(1.0,v+0.057),t))-0.071;
    if(stalk<hit.x){hit=vec2f(stalk,-1.0);}
    return vec2f(hit.x*0.69,hit.y);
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

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let turn= -0.91+0.427*time;
    let a=radial(turn,1,0);
    let n=radial(turn+1.570796,cos(0.29),sin(0.29));
    let m=transpose(mat3x3f(a,cross(n,a),n));
    let pos=vec3f(0,0.54+0.22*sin(2.33*time),0);
    let o=m*((ro-fxCenter)*10.0-pos);
    let d=m*rd;
    let hit=trace(o,d,time,vec3f(2.79,3.31,2.91));
    var rgb=fxFloor(ro,rd,jade*0.37,0.21);
    if(hit.x<100.0){
        let p=o+d*hit.x;
        let normalV=normal(p,time);
        let key=0.67+0.33*dot(normalV,normalize(vec3f(-0.47,0.71,0.53)));
        let rim=pow(1.0-abs(dot(normalV,d)),2.0);
        rgb=mix(jade,lime,0.23)*key+lime*rim*0.51;
        if(hit.y>0.0){
            let q=leaf(p,time,hit.y-1.0);
            let side=abs(q.y);
            let vein=exp(-side*36.0)+0.27*pow(0.5+0.5*cos(31.41*(q.x-0.77*side)),13.0);
            let blush=exp(-sq((q.x-1.29-0.28*side)/0.11));
            let glow=exp(-sq((q.x-2.17*fract(time*0.61-0.06*hit.y))/0.22));
            rgb=mix(jade,lime,0.024+0.22*side+0.13*q.x+0.09*noise3(q*12.0))*key;
            rgb+=lime*(0.28*blush+0.28*vein+0.26*glow)+ivory*0.28*rim;
        }
    }
    for(var i=0;i<112;i++){
        let j=f32(i);
        let u=fract(j*0.618034+time*0.24);
        let turnP=3.14159*floor(j/56.0)+9.74*u+1.11*time+0.23*sin(j);
        let r=0.19+u*(2.33+1.29*sq(sin(j)));
        let q=vec3f(fxPolar(turnP)*r,0.73+1.06*sin(j*11.319+u*3.41));
        if(dot(q-o,d)<hit.x){
            rgb+=mix(sun,ivory,sq(sin(j*1.94)))*fxStar(q-o,d,0.014+0.022*sq(sin(j)))*sin(u*3.14159);
        }
    }
    let center=fxRay(o-vec3f(0,0,0.26),d);
    rgb+=sun*fxGlow(center,0.19)+ivory*fxStar(vec3f(0,0,0.26)-o,d,0.139);
    return rgb+jade*0.21*exp(-sq(center/2.14));
}
