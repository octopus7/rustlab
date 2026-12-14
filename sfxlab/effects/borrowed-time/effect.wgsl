// The sand narrows at the glass neck. Its apparent flow reverses when
// the sign of the oscillator changes, as do the orbits of the brass ticks.
fn hourglass(p: vec3f, level: f32) -> vec2f {
    let y = abs(p.y);
    let r = length(p.xz);
    let steps = max(r-0.150, abs(y-0.241)-0.017);
    let bead = length(vec2f(r-0.159,abs(y-0.244)-0.013))-0.008;
    let cap = min(steps,min(bead,max(r-0.124,abs(y-0.264)-0.009)));
    let sector = fxFold(p.xz,4.0);
    let u = length(sector.xy-vec2f(0.144,0.0));
    let posts = min(u-0.007,length(vec2f(u-0.011,abs(y-0.196)-0.012))-0.008);
    let frameD = min(cap,max(posts,y-0.24));
    let glass = (r-0.008-0.126*smoothstep(0.0,0.215,y))*0.68;
    let height = select(0.113 + level,0.165 + level,p.y>0.0);
    let bed = select(-height-0.48*r,height,p.y>0.0);
    let sand = max(max(glass+0.005,p.y-bed),y-0.232);
    let stem = max(r-0.0034,y-0.182);
    let grains = min(sand,stem);
    if grains < frameD {return vec2f(grains,2);}
    return vec2f(frameD,1);
}

fn hourRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let incline = fxRotate(0.22*sin(0.6*time)-0.28);
    let spin = fxRotate(-0.34*time);
    let q = incline*(ro-fxCenter).xy;
    let v = incline*rd.xy;
    let a = spin*vec2f(q.x,ro.z);
    let b = spin*vec2f(v.x,rd.z);
    let o = vec3f(a.x,q.y,a.y);
    let d = vec3f(b.x,v.y,b.y);
    let level = sin(1.4*time)*0.048;
    let domain = boxRange(o,d,vec3f(-0.19,-0.28,-0.19),vec3f(0.19,0.28,0.19));
    var t = domain.x;
    var glass = vec3f(0.0);
    var closest = 5.0;
    var result = fxFloor(ro,rd,vec3f(0.13,0.074,0.018),0.32);
    for (var i=0;i<102 && t<domain.y;i++) {
        let p = o+d*t;
        let hit = hourglass(p,level);
        let y = abs(p.y);
        let r = length(p.xz);
        let wall = abs(r-0.008-0.126*smoothstep(0.0,0.215,y))*0.68;
        if hit.x<0.00039 {
            closest = t;
            if hit.y>1.5 {
                let grain = noise3(p*394.0+vec3f(0,mix(126.0,5.0,smoothstep(0.002,0.018,r))*sin(1.4*time),0));
                let brightness = 0.41+grain*0.45+0.35*max(0.0,dot(normalize(p.xz+0.00001),vec2f(-0.8,0.6)));
                result = mix(vec3f(0.97,0.45,0.02),vec3f(1.0,0.88,0.47),grain)*brightness;
            } else {
                let e=vec2f(0.0005,-0.0005);
                let n=normalize(e.xyy*hourglass(p+e.xyy,level).x+e.yyx*hourglass(p+e.yyx,level).x
                    +e.yxy*hourglass(p+e.yxy,level).x+e.xxx*hourglass(p+e.xxx,level).x);
                let gold=vec3f(0.95,0.61,0.24);
                let inlay=abs(y-0.244)<0.006 && r>0.148;
                result=fxBrass(n,d,select(gold,vec3f(0.04,0.29,0.27),inlay));
                if y>0.270 {
                    let fold = fxFold(p.xz,12.0);
                    let sun = min(abs(r-0.035),abs(abs(fold.x-0.064)*0.23+abs(fold.y)-0.008));
                    let trim = min(sun, abs(r-0.104));
                    result *= vec3f(0.21,0.38,0.46)*(0.84+0.22*noise3(p*230.0));
                    result += gold*fxGlow(trim,0.0018)*0.67;
                }
                if inlay {
                    let relief = fxFold(p.xz,28.0);
                    result += vec3f(1,0.64,0.21) * (1.0-smoothstep(0.003,0.006,abs(y-0.244)+abs(relief.y)));
                }
            }
            break;
        }
        if wall<0.001 && y<0.224 {
            let m = clamp(y/0.215,0.0,1.0);
            let n = normalize(vec3f(p.x,-sign(p.y)*r*3.51*m*(1.0-m),p.z));
            let reflected = reflect(d,n);
            let edge=pow(max(0.0,1.0-abs(dot(n,d))),3.0);
            let sheet=exp(-65.0*(reflected.x+0.65)*(reflected.x+0.65));
            glass += vec3f(0.53,0.82,0.92)*(0.017+0.19*sheet*abs(reflected.z)+0.31*edge);
        }
        t += max(0.0016,min(hit.x*0.93,wall*0.88));
    }
    result+=min(glass,vec3f(0.77));
    let stroke=fxTrail(o,d,vec3f(0,-0.172,0),vec3f(0,0.115,0));
    if stroke.z < closest+0.012 { result+=vec3f(1.0,0.56,0.14)*0.69*fxGlow(stroke.x,0.006); }
    let tempo = sin(1.4*time);
    for(var j=0;j<60;j++){
        let f = f32(j);
        let angle = fxTau*f/60.0+0.27*tempo;
        let u = fxPolar(angle);
        let big = j%5==0;
        let ra = select(0.335,0.307,big);
        let delta = vec3f(u.x,-0.47*u.y,u.y*0.88);
        let s = fxTrail(o,d,delta*ra,delta*0.354);
        if s.z < closest && s.x<0.052 {
            let col = select(vec3f(0.27,0.68,0.77),vec3f(1,0.63,0.24),big);
            result+=col*fxGlow(s.x,select(0.0013,0.0027,big));
        }
        if big {
            let star = delta*0.376-o;
            if dot(star,d)<closest { result+=vec3f(1,0.69,0.31)*fxStar(star,d,0.0024); }
        }
    }
    let band = fxPlane(o,d,vec3f(0,1,0.47/0.88),0.0);
    if band>0 && band<closest {
        let pos=o+band*d;
        let radius=length(vec2f(pos.x,pos.z/0.88));
        result+=vec3f(1.0,0.65,0.28)*0.64*fxGlow(radius-0.326,0.0014);
    }
    for(var i=0; i<62; i++){
        let f=f32(i);
        let age=fract(f*0.618 + 0.45*tempo);
        let pos=fxPolar(f*2.327+age*4.2)*(0.16+age*0.081);
        let offset=vec3f(pos.x,0.63*(age-0.5),pos.y)-o;
        if dot(offset,d)>closest {continue;}
        let sep=fxRay(offset,d);
        result+=vec3f(1,0.59,0.17)*sin(3.14159*age)*0.69*fxGlow(sep,0.0017+0.0012*hash21(vec2f(f,3)));
    }
    return result;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(hourRay(ro,normalize(rd+delta),time)+hourRay(ro,normalize(rd-delta),time));
}
