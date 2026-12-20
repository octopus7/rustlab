// Links alternate orthogonal planes along four radial chains. The anchor and
// the moving attachment are common to all links within an arm.
fn chainDistance(p: vec3f, lift: f32) -> vec2f {
    let sector = fxFold(fxRotate(0.59)*p.xz,4.0).xy;
    let foot = vec3f(sector.x-0.355,p.y-0.024,sector.y);
    let socket = fxBox(foot,vec3f(0.036,0.019,0.041))-0.005;
    let band = fxBox(vec3f(foot.x,abs(foot.y)-0.011,foot.z),vec3f(0.042,0.0013,0.047))-0.001;
    let button = length(vec3f(abs(foot.x)-0.027,foot.y-0.022,abs(foot.z)-0.031))-0.005;
    let edge = vec2f(0.248,-0.203-lift);
    let u = normalize(edge);
    let v = vec2f(sector.x-0.107,p.y-0.257-lift);
    let axis = vec3f(dot(v,u),dot(v,vec2f(-u.y,u.x)),sector.y);
    let spacing = length(edge)/7.0;
    // A link straddles the side of the cell. Check both parities.
    var bound = socket;
    for (var j=0; j<2; j++) {
        let k = clamp(round((axis.x/spacing - f32(j))*0.5),0.0,3.0)*2.0+f32(j);
        let yz = select(axis.yz,axis.zy,j==1);
        let halfLink = max(abs(axis.x-k*spacing)-0.016,0.0);
        let tube = length(vec2f(length(vec2f(halfLink,yz.x))-0.019,yz.y))-0.007;
        bound = min(bound,tube);
    }
    return select(vec2f(bound,4.0),vec2f(min(band,button),1.0),min(band,button)<bound);
}

fn shackle(p: vec3f, lift: f32, unrotate: mat2x2f) -> vec2f {
    let q = p-vec3f(0,0.288+lift,0);
    let plate = fxBox(q,vec3f(0.126,0.098,0.054))-0.018;
    let casing = fxBox(vec3f(q.xy,abs(q.z)-0.072),vec3f(0.112,0.081,0.0005))-0.008;
    // A domed arch tangent to two straight legs.
    let arch = length(vec2f(length(vec2f(q.x,max(0.0,q.y-0.159)))-0.084,q.z))-0.021;
    let rim = max(arch,0.104-q.y);
    let lock = min(rim,plate);
    let face = vec3f(abs(q.x)-0.094,abs(q.y)-0.067,abs(q.z)-0.081);
    let stud = length(face)-0.0095;
    var hit = vec2f(min(lock,stud),1);
    if casing<hit.x {hit=vec2f(casing,2);}
    let hole = min(length(q.xy-vec2f(0,0.016))-0.029,
                   max(abs(q.x)+0.18*q.y-0.012,abs(q.y+0.025)-0.026));
    let cutout = max(hole,abs(q.z)-0.085);
    if cutout<hit.x {hit=vec2f(cutout,3);}
    let base = unrotate*p.xz;
    let chains = chainDistance(vec3f(base.x,p.y,base.y),lift);
    if chains.x<hit.x {hit=chains;}
    return hit;
}

fn bindingRay(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let beat = pow(0.5+0.5*sin(4.6*time),3.0);
    let lift = 0.023*beat + 0.006*sin(11.4*time);
    let rotate = fxRotate(0.17*sin(time*1.6));
    let a = rotate*ro.xz;
    let b = rotate*rd.xz;
    let o = vec3f(a.x,ro.y,a.y);
    let d = vec3f(b.x,rd.y,b.y);
    let gold = vec3f(1.0,0.58,0.21);
    let heat = vec3f(1.0,0.20,0.045);
    var result=fxFloor(o,d,heat*(0.17+0.20*beat),0.38);
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    if ground>0.0 {
        let g=(o+d*ground).xz;
        let r=length(g);
        let rune=fxFold(g,12.0);
        let knot=abs(abs(rune.x-0.228)*0.93+abs(rune.y)-0.026);
        let seal=min(min(abs(r-0.192),abs(r-0.265)),knot);
        result+=heat*fxGlow(seal,0.0023)*(0.62+0.35*beat);
    }
    let clip=boxRange(o,d,vec3f(-0.427,0.0,-0.427),vec3f(0.427,0.64,0.427));
    var t=clip.x;
    var stop=5.0;
    for(var i=0;i<100 && t<clip.y;i++){
        let p=o+d*t;
        let h=shackle(p,lift,transpose(rotate));
        if h.x<0.00045 {
            stop=t;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*shackle(p+e.xyy,lift,transpose(rotate)).x+e.yyx*shackle(p+e.yyx,lift,transpose(rotate)).x
                    +e.yxy*shackle(p+e.yxy,lift,transpose(rotate)).x+e.xxx*shackle(p+e.xxx,lift,transpose(rotate)).x);
            let q=p-vec3f(0,0.288+lift,0);
            let grain=0.80+0.22*noise3(p*154.0);
            let highlight=max(0.0,dot(n,normalize(vec3f(0,0.21,0)-p)));
            result=fxBrass(n,d,gold)*grain;
            if h.y==2 {
                result=fxBrass(n,d,vec3f(0.077,0.113,0.164))*grain;
                let diamond=abs(abs(q.x)*0.78+abs(q.y)-0.067);
                result+=gold*fxGlow(diamond,0.0017)*0.77;
            }
            if h.y==3 {result=gold+vec3f(0.0,0.14,0.09)*beat;}
            if h.y==4 {
                let spark=pow(0.5+0.5*cos(59.0*p.y+9.2*time),3.0);
                result=fxBrass(n,d,vec3f(0.4,0.45,0.54))*grain;
                result+=heat*(0.17+spark*0.55)*(0.3+0.7*highlight);
            }
            result+=heat*max(-n.y,0.0)*0.13;
            break;
        }
        t+=h.x*0.87;
    }
    let focus=vec3f(0,0.296+lift,select(0.093,-0.093,d.z>0))-o;
    let visible = smoothstep(-0.09,0.043,stop-dot(focus,d)) * smoothstep(0.10,0.57,abs(d.z));
    result+=heat*fxGlow(fxRay(focus,d),0.043)*(0.49+beat*0.36)*visible;
    for(var i=0;i<34;i++){
        let f=f32(i);
        let u=fract(f*0.6592+time*(0.51+hash21(vec2f(0.3,f))*0.49));
        let point=fxPolar(f*2.91+0.47*u)*(0.29-0.14*u);
        let delta=vec3f(point.x,0.12+0.52*u,point.y)-o;
        if dot(delta,d)<stop {result+=gold*sin(u*3.14159)*fxGlow(fxRay(delta,d),0.0024);}
    }
    return result;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (bindingRay(ro, normalize(rd + diagonal), time)
                + bindingRay(ro, normalize(rd - diagonal), time));
}
