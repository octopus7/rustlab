// An openwoven knot of two independently moving strips. Local width is
// parallel-transported through the return bend, allowing a visible half twist.
fn vow(path: f32, side: f32, time: f32, across: f32) -> vec3f {
    let u=clamp(path,0.0,1.0);
    let loopPhase=min(u/0.624,1.0);
    let a=loopPhase*3.141593;
    let b=clamp((u-0.624)/0.376,0.0,1.0);
    let flutter=sin(3.2*time+11.0*b+side);
    let swing=0.024*cos(2.2*time+side);
    let high=0.074+0.024*sin(time*2.7+side);
    let lateral=0.308+swing;
    var q=vec3f(side*lateral*sin(a),0.105*sin(a)+high*sin(2.0*a),
                0.022*cos(a)*side + 0.026*sin(a)*sin(a+time*2.0));
    let derivative=vec2f(side*lateral*cos(a),0.105*cos(a)+2.0*high*cos(2.0*a));
    var direction=normalize(vec2f(-derivative.y,derivative.x));
    var tilt=0.39*sin(2.0*a+time*2.0)-a*0.85;
    if u>0.624 {
        let x=0.22*b+0.048*sin(6.2*b+1.1*time)*b;
        q+=vec3f(side*x,-0.267*b+0.027*flutter*b,0.075*sin(time*2.6+side+4.2*b)*b);
        direction=normalize(vec2f(-0.267,-side*(0.22+0.33*b*cos(6.2*b+1.1*time))));
        tilt=-2.61+0.85*sin(6.0*b+time*2.41);
    }
    let width=0.010+0.033*sin(a)+0.046*smoothstep(0.0,0.45,b);
    let ribbon=vec3f(direction*cos(tilt),sin(tilt));
    return q + across*width*ribbon;
}

fn wovenFacet(ro: vec3f, d: vec3f, a: vec3f,b: vec3f,c: vec3f) -> vec3f {
    let v=b-a;
    let w=c-a;
    let p=cross(d,w);
    let det=dot(p,v);
    if abs(det)<0.00000002 {return vec3f(20,0,0);}
    let s=ro-a;
    let q=cross(s,v);
    let u=dot(s,p)/det;
    let t=dot(q,d)/det;
    if min(u,t)< -0.00001 || u+t>1.00001 {return vec3f(20,0,0);}
    return vec3f(dot(q,w)/det,u,t);
}

fn satin(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let tilt=fxRotate(0.14*sin(time*1.7));
    let spin=fxRotate(0.52*cos(1.3*time));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-0.347-0.043*sin(time*2.7)),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.69,0.27);
    let pink=vec3f(0.97,0.042,0.16);
    let blue=vec3f(0.072,0.26,0.86);
    var color=fxFloor(ro,rd,vec3f(0.17,0.058,0.12),0.35);
    var nearest=20.0;
    var uv=vec2f(0);
    var n=vec3f(0);
    var signX=1.0;
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        var p0=vow(0,side,time,-1);
        var p1=vow(0,side,time,1);
        for(var k=1;k<=54;k++){
            let u=f32(k)/54.0;
            let q0=vow(u,side,time,-1);
            let q1=vow(u,side,time,1);
            let A=wovenFacet(o,d,p0,p1,q0);
            let B=wovenFacet(o,d,q1,q0,p1);
            if min(A.x,B.x)<nearest {
                let first=A.x<B.x;
                let param=select(vec2f(1.0)-B.yz,A.yz,first);
                let candidate=vec2f(param.x,u+(param.y-1.0)/54.0);
                if candidate.y < 0.936+0.128*abs(candidate.x-0.5) {
                    nearest=min(A.x,B.x);
                    uv=candidate;
                    signX=side;
                }
            }
            p0=q0; p1=q1;
        }
    }
    if nearest<10.0 {
        let across=uv.x*2.0-1.0;
        let tangent=vow(uv.y+0.002,signX,time,across)-vow(uv.y-0.002,signX,time,across);
        n=normalize(cross(vow(uv.y,signX,time,1)-vow(uv.y,signX,time,-1),tangent));
        let ink=select(pink,blue,signX>0.0);
        let light=abs(dot(n,normalize(vec3f(-0.48,0.74,0.58))));
        let silk=pow(abs(dot(n,normalize(vec3f(-0.55,0.42,0.91)-d))),8.0);
        let trim=fxGlow(abs(uv.x-0.5)-0.412,0.022);
        let stitch=0.5+0.5*cos(uv.y*733.0);
        let spec=mix(vec3f(1),ink,0.44)*silk;
        color=ink*(0.41+0.53*light)+spec*0.69+gold*trim*(0.61+0.21*stitch);
        let pulse=exp(-72.0*abs(uv.y-fract(time*0.81)));
        color+=gold*pulse*0.37;
    }
    let shell=fxBall(o,d,0.119);
    var t=shell.x;
    for(var i=0;i<53 && t<min(nearest,shell.y);i++){
        let p=o+d*t;
        let domain=length(p.xy)-0.062;
        let h=length(vec2f(domain,p.z*0.31))-0.022;
        if h<0.00054 {
            nearest=t;
            let m=normalize(vec3f(normalize(p.xy)*domain,p.z*0.0961));
            color=fxBrass(m,d,gold);
            let inlay=abs(abs(p.z)-0.033);
            color+=gold*fxGlow(inlay,0.0028)*0.44;
            break;
        }
        t+=h*0.93;
    }
    let core=fxRay(-o,d);
    color+=mix(pink,blue,0.43)*fxGlow(core,0.056)*0.56;
    color+=gold*fxStar(-o,d,0.011)*(0.73+0.26*sin(time*5.0))*smoothstep(-0.083,0.005,nearest-dot(-o,d));
    for(var i=0;i<30;i++){
        let k=f32(i);
        let f=fract(0.67*time+k*0.618);
        let side=select(1.0,-1.0,i%2==0);
        let particle=vow(f,side,time,0.0)+vec3f(fxPolar(k*2.4+time)*0.066,0.046*cos(k));
        let delta=particle-o;
        if dot(delta,d)<nearest {
            color+=gold*fxStar(delta,d,0.0022)*sin(3.14159*f)*0.80;
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (satin(ro, normalize(rd + diagonal), time)
                + satin(ro, normalize(rd - diagonal), time));
}
