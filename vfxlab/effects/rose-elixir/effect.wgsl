fn roundedHeart(v: vec3f) -> f32 {
    let p=vec2f(abs(v.x),v.y+0.186)/0.36;
    let stem=p - vec2f(0.5*max(p.x+p.y,0.0));
    let notch=p - vec2f(0.0,1.0);
    var d=sqrt(min(dot(notch,notch),dot(stem,stem)))*sign(p.x-p.y);
    if p.x+p.y>1.0 { d=length(p-vec2f(0.25,0.75))-0.3535534; }
    return length(vec2f(max(d*0.36+0.088,0.0),v.z))-0.093;
}

fn flask(p: vec3f) -> vec2f {
    let heart=roundedHeart(p);
    let r=length(p.xz);
    let throat=max(r-0.043,abs(p.y-0.205)-0.080);
    let m=clamp(0.5 + 0.5*(heart-throat)/0.012,0.0,1.0);
    let glass=mix(heart,throat,m)-0.012*m*(1.0-m);
    let collar=max(r-0.057,abs(p.y-0.270)-0.021)-0.003;
    let bands=length(vec2f(r-0.059,abs(p.y-0.27)-0.021))-0.006;
    let cork=max(r-0.039-(p.y-0.27)*0.094,abs(p.y-0.306)-0.029)-0.002;
    let crown=fxFold(p.xz,8.0);
    let gem=length(vec3f(crown.x-0.060,p.y-0.270,crown.y))-0.012;
    var hit=vec2f(glass,0);
    if min(collar,bands)<hit.x { hit=vec2f(min(collar,bands),1); }
    if cork<hit.x {hit=vec2f(cork,2);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return hit;
}

fn elixir(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let lift=0.274+0.019*sin(t*2.1);
    let spin=fxRotate(-0.43*cos(1.07*t));
    let tilt=fxRotate(0.081*sin(1.71*t));
    let u=spin*ro.xz;
    let v=spin*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,ro.y-lift),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let rose=vec3f(1.0,0.072,0.28);
    let ivory=vec3f(1.0,0.78,0.53);
    var c=fxFloor(ro,rd,rose*0.24,0.29);
    let hit=boxRange(o,d,vec3f(-0.23,-0.21,-0.12),vec3f(0.23,0.345,0.12));
    var s=hit.x;
    var opacity=1.0;
    var first=3.0;
    var layer=vec3f(0);
    for(var j=0;j<126 && s<hit.y;j++){
        let p=o+d*s;
        let h=flask(p);
        if h.x<0.00042 {
            first=min(first,s);
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*flask(p+e.xyy).x+e.yyx*flask(p+e.yyx).x
                +e.yxy*flask(p+e.yxy).x+e.xxx*flask(p+e.xxx).x);
            if h.y>0.5 {
                c=fxBrass(n,d,vec3f(1,0.65,0.26));
                if h.y>1.5 {
                    let cork=vec3f(0.81,0.43,0.21)*(0.67+0.41*noise3(p*241.0));
                    c=cork*(0.64+0.39*n.y-0.21*n.x);
                }
                if h.y>2.5 { c=fxBrass(n,d,rose)+0.32*rose; }
                break;
            }
            let reflected=reflect(d,n);
            let edge=pow(clamp(1.0-abs(dot(n,d)),0.0,1.0),2.6);
            let strip=exp(-120.0*(reflected.x+0.72)*(reflected.x+0.72))*max(0.0,reflected.y+0.54);
            let bulb=pow(max(dot(reflected,normalize(vec3f(0.91,0.3,0.65))),0.0),50.0);
            layer+=vec3f(0.98,0.76,0.88)*(0.026+0.36*strip+0.67*edge+0.79*bulb);
            var depth=s+0.0016;
            var liquid=0.0;
            let crest=0.040+0.019*sin(t*2.4);
            for (var k=0;k<94 && depth<hit.y;k++) {
                let q=o+depth*d;
                let wall=roundedHeart(q);
                if wall>0.001 {break;}
                let swell=0.018*sin(19.0*q.x+3.7*t)+0.009*cos(45.0*q.z+t*4.4);
                let level=q.y-crest-swell;
                if wall< -0.008 && level<0.002 {
                    let medium=(1.0-smoothstep(-0.013,-0.008,wall))*(1.0-smoothstep(-0.003,0.002,level));
                    let whirl=fxRotate(21.0*q.y-t*2.8)*q.xz;
                    let plume=fbm3(vec3f(whirl*28.0,19.0*q.y-2.1*t));
                    let tir=exp(-max(0.0,-level)*191.0);
                    let colour=mix(vec3f(0.76,0.015,0.092),vec3f(1.24,0.21,0.51),plume);
                    layer+=medium*opacity*(colour+vec3f(0.52,0.56,0.48)*tir)*0.111;
                    opacity*=1.0-medium*0.11;
                    liquid+=0.004*medium;
                }
                depth+=0.004;
            }
            layer+=rose*(0.08+0.04*sin(3.1*t))*smoothstep(0.0,0.018,liquid);
            // Hairline filigree follows the actual outer glass, not the camera.
            let gold=fxBrass(n,d,vec3f(1.0,0.66,0.17));
            let ring=abs(abs(p.z)-0.046);
            let diamond=abs(abs(p.x)*0.70+abs(p.y+0.148)*0.51-0.017);
            let spine=abs(abs(p.x)-0.182);
            let crown=abs((p.y-0.083)*3.6);
            let braid=min(diamond,abs(diamond-0.006));
            let accent=min(braid,ring+max(0.0,p.y-0.199));
            let stud=max(spine,crown);
            let metal=1.0-smoothstep(0.0007,0.0028,min(accent,stud));
            layer=mix(layer,gold+ivory*0.21,metal);
            opacity*=1.0-metal;
            layer+=rose*0.11+vec3f(0.053,0.056,0.091)*opacity;
            break;
        }
        s+=h.x*0.82;
    }
    c=c*opacity+layer;
    for(var i=0;i<66;i++) {
        let f=f32(i);
        let seed=hash21(vec2f(f,0.8));
        let age=fract(f*0.61803+t*(0.29+seed*0.37));
        let dir=fxPolar(f*2.41+4.1*age);
        let inner=i<42;
        let r=select(0.22+seed*0.123,0.06+seed*0.112,inner);
        let orb=vec3f(r*dir.x,select(0.66,0.23,inner)*age-select(0.24,0.122,inner),dir.y*r*0.46);
        let delta=orb-o;
        let depth=dot(delta,d);
        if (inner && roundedHeart(orb)> -0.012) || (!inner && depth>first) {continue;}
        let fade=sin(3.14159*age);
        let tint=mix(rose,ivory,seed);
        let width=select(0.0035,0.0022,inner);
        c+=tint*fade*fxStar(delta,d,width)*select(1.0,0.39,inner);
    }
    let halo=fxRay(-o,d);
    return c+rose*0.132*exp(-halo*halo*16.0);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(elixir(ro,normalize(rd+offset),time)+elixir(ro,normalize(rd-offset),time));
}
