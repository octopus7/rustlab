// Enamel music box and a porcelain dancer turning en pointe.
fn museScene(p: vec3f, clock: f32) -> vec2f {
    let r=length(p.xz);
    let base=fxFold(p.xz,12.0);
    let drum=max(base.x-0.213,abs(p.y-0.102)-0.065);
    let plate=max(r-0.22,abs(abs(p.y-0.102)-0.069)-0.008);
    let rail=length(vec2f(r-0.222,abs(p.y-0.102)-0.069))-0.011;
    let bezel=length(vec2f(base.x-0.214,abs(p.y-0.102)-0.043))-0.004;
    let feet=fxFold(p.xz,4.0);
    let ball=length(vec3f(feet.xy-vec2f(0.194,0),p.y-0.029))-0.027;
    let post=length(vec3f(base.x-0.208,abs(base.y)-0.055,max(0.0,abs(p.y-0.102)-0.062)))-0.011;
    let plinth=max(r-0.066,abs(p.y-0.186)-0.010);
    let setting=0.707*max(abs(base.x-0.214)-0.009,abs(base.y)+abs(p.y-0.102)-0.032);
    let gem=0.707*max(abs(base.x-0.22)-0.009,abs(base.y)+abs(p.y-0.102)-0.021);
    var h=vec2f(drum,1);
    let frame=min(min(rail,plate),min(min(bezel,ball),min(plinth,min(post,setting))));
    if frame<h.x {h=vec2f(frame,2);}
    if gem<h.x {h=vec2f(gem,3);}
    let shaft=fxRod(p,vec3f(0.191,0.104,0),vec3f(0.303,0.104,0))-0.011;
    let key=fxRotate(1.19*clock)*(p.yz-vec2f(0.104,0));
    let holes=length(vec2f(length(vec2f(p.x-0.303,abs(key.x)-0.033))-0.032,key.y))-0.007;
    if min(shaft,holes)<h.x {h=vec2f(min(shaft,holes),2);}
    if p.y<0.162 {return h;}
    let turn=fxRotate(-1.59*clock-2.81);
    let q=vec3f(turn*p.xz,p.y-0.396).xzy;
    let port=0.028*cos(3.18*clock);
    let waist=vec3f(0,0,0);
    let chest=vec3f(0.011,0.096,0);
    let head=vec3f(0.012,0.153,0.008);
    let tied=length(q-vec3f(0.012,0.185,-0.021))-0.026;
    let hair=max(length((q-head)*vec3f(1.0,0.885,1.0))-0.045,q.z+q.y*(-0.64)+0.089);
    let face=length((q-head)*vec3f(1.0,0.881,1.0))-0.041;
    let neck=fxRod(q,chest,head)-0.014;
    let torso=fxRod(q,waist,chest)-0.026-0.011*smoothstep(0.046,0.088,q.y);
    let left=vec3f(-0.031,0.092,0);
    let right=vec3f(0.051,0.092,0);
    let elbow=vec3f(-0.106,0.102+port,0.023);
    let wrist=vec3f(-0.185,0.083+1.76*port,0.039);
    let up=vec3f(0.085,0.163,-0.019);
    let over=vec3f(0.028+0.47*port,0.231,-0.036);
    let arms=min(min(fxRod(q,left,elbow),fxRod(q,elbow,wrist)),
                 min(fxRod(q,right,up),fxRod(q,up,over)))-0.011;
    let bracelets=min(length(q-mix(elbow,wrist,0.844)),length(q-mix(up,over,0.839)))-0.0147;
    if bracelets<h.x {h=vec2f(bracelets,2);}
    let shoulders=fxRod(q,left,right)-0.016;
    let ankle=vec3f(0,-0.172,0);
    let knee=vec3f(0.11,-0.066+port,0.027);
    let toe=vec3f(0.204,-0.079+1.8*port,0.061);
    let leg=min(fxRod(q,waist,ankle),min(fxRod(q,waist,knee),fxRod(q,knee,toe)))-0.015;
    let shoe=min(fxRod(q,ankle,vec3f(0,-0.194,0)),fxRod(q,toe,toe+vec3f(0.018,0.014,0)))-0.017;
    let skin=min(min(min(arms,shoulders),leg),min(face,neck));
    if skin<h.x {h=vec2f(skin,4);}
    if min(hair,tied)<h.x {h=vec2f(min(hair,tied),5);}
    let crown=length(vec2f(length(q.xz-head.xz)-0.035,q.y-0.179))-0.005;
    let belt=length(vec2f(r-0.028,q.y-0.02))-0.006;
    if min(crown,belt)<h.x {h=vec2f(min(crown,belt),2);}
    let a=atan2(q.z,q.x);
    let flounce=0.009*sin(15.0*a+clock*1.2);
    let y=q.y-(0.016-r*0.43+flounce*smoothstep(0.018,0.135,r));
    let tutu=0.57*max(abs(y)-0.005,r-0.139);
    let tulle=0.57*max(abs(y+0.014)-0.005,r-0.116);
    let silk=min(min(tutu,tulle),min(torso,shoe));
    if silk<h.x {h=vec2f(silk,6);}
    return h;
}

fn clockwork(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let gold=vec3f(1.0,0.66,0.235);
    let stone=vec3f(0.063,0.43,0.47);
    let blush=vec3f(1.0,0.26,0.52);
    var color=fxFloor(ro,rd,blush*0.148,0.324);
    let span=boxRange(ro,rd,vec3f(-0.26,0,-0.26),vec3f(0.35,0.645,0.26));
    var t=span.x;
    var depth=10.0;
    for(var i=0;i<141 && t<span.y;i++){
        let p=ro+rd*t;
        let h=museScene(p,time);
        if h.x<0.0004 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xxx*museScene(p+e.xxx,time).x+e.xyy*museScene(p+e.xyy,time).x+
                e.yxy*museScene(p+e.yxy,time).x+e.yyx*museScene(p+e.yyx,time).x);
            let lit=0.63+0.37*dot(n,normalize(vec3f(-0.34,0.76,0.62)));
            let shine=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(0.36,0.75,0.72)))),18.0);
            let r=length(p.xz);
            let a=atan2(p.z,p.x);
            color=fxBrass(n,rd,stone);
            if h.y==2.0 {
                color=fxBrass(n,rd,gold);
                if abs(p.y-0.179)<0.002 && r>0.068 && r<0.209 {
                    let star=0.117+0.035*cos(8.0*a);
                    color=mix(stone*0.62,gold,1.0-smoothstep(0.0,0.010,abs(r-star)));
                }
            }
            if h.y==3.0 {color=fxBrass(n,rd,blush)+blush*0.69*pow(0.5+0.5*cos(3.0*a-4.77*time),5.0);}
            if h.y==4.0 {
                color=vec3f(1,0.833,0.75)*lit+0.26*shine;
                let q=fxRotate(-1.59*time-2.81)*p.xz;
                if p.y>0.498 && q.y>0.012 {
                    let eye=vec2f(abs(q.x-0.012)-0.018,p.y-0.547);
                    let lash=abs(eye.y-22.0*eye.x*eye.x);
                    color=mix(color,vec3f(0.17,0.044,0.02),1.0-smoothstep(0.0008,0.0028,max(lash,abs(eye.x)-0.009)));
                    color=mix(color,blush,0.36*exp(-14400.0*dot(eye+vec2f(-0.005,0.009),eye+vec2f(-0.005,0.009))));
                }
            }
            if h.y==5.0 {color=vec3f(0.265,0.085,0.049)*lit+gold*0.26*shine;}
            if h.y==6.0 {
                color=mix(blush,vec3f(1,0.77,0.76),smoothstep(0.0,0.156,r))*lit+0.27*shine;
                if p.y>0.312 && p.y<0.405 && (abs(r-0.131)<0.004 || abs(r-0.109)<0.003) {color=gold;}
            }
            depth=t;
            break;
        }
        t+=h.x*0.96;
    }
    for(var i=0;i<86;i++){
        let k=f32(i);
        let q=fract(k*0.618034+0.293*time);
        let r=0.186+0.083*sin(3.14159*q);
        let a=fxPolar(k*1.893-time*1.59+3.22*q);
        let p=vec3f(a.x*r,0.179+0.464*q,a.y*r);
        let v=p-ro;
        if dot(v,rd)<depth {
            let tint=mix(blush,gold,cos(k)*0.5+0.5);
            color+=tint*(1.0-q)*fxStar(v,rd,0.0035);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(clockwork(ro,normalize(rd+0.23*(du+dv)),time)
             + clockwork(ro,normalize(rd-0.23*(du+dv)),time));
}
