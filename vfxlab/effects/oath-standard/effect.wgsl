// The free end has two travelling folds. u measures distance from the
// staff; both derivatives vanish at the seam to keep the attachment fixed.
fn clothPoint(p: vec3f, t: f32) -> vec3f {
    let u = p.x / 0.504;
    let v = 0.617 - p.y;
    let flap = 0.065*sin(8.7*u-5.2*t+v*4.7)+0.028*cos(16.4*u-7.6*t-v*6.4);
    let flutter=0.041*cos(5.3*u-3.8*t)-0.046*sin(2.4*u);
    return vec3f(p.x,v+u*flutter,p.z-u*flap);
}

fn pageDistance(p: vec3f,t: f32)-> f32 {
    let q=clothPoint(p,t);
    let u=q.x;
    let v=q.y;
    let end = 0.421+0.56*abs(v-0.152);
    let edge=max(max(0.003-u,u-end),max(-v,v-0.305));
    return max(edge*0.83,(abs(q.z)-0.00135)*0.47);
}

fn banner(p: vec3f,t: f32)->vec2f {
    let woven=pageDistance(p,t);
    let r=length(p.xz);
    let y=p.y;
    let post=max(r-0.010,abs(y-0.340)-0.320);
    let fillet=length(vec2f(r-0.013,abs(y-0.465)-0.164))-0.006;
    let leather=max(r-0.014,abs(y-0.18)-0.052);
    let brass=min(min(max(r-0.016,abs(y-0.642)-0.019),fillet),leather);
    let orb=length(vec3f(p.x,(y-0.680)*0.84,p.z))-0.027;
    let crown=max(abs(y-0.689)-0.058,r-0.008);
    let folds=fxFold(p.xz,8.0);
    let foot=max(folds.x-0.109+y*0.82,abs(y-0.04)-0.04);
    let stepD=max(folds.x-0.113,abs(y-0.014)-0.009);
    let collar=max(r-0.026,abs(y-0.094)-0.024);
    var hit=vec2f(post,1.0);
    let iron=min(min(brass,crown),min(stepD,collar));
    if iron<hit.x {hit=vec2f(iron,2);}
    if foot<hit.x {hit=vec2f(foot,3);}
    if orb<hit.x {hit=vec2f(orb,4);}
    if woven<hit.x {hit=vec2f(woven,5);}
    return hit;
}

// A double row of braid and a heraldic sunbird worked in metallic thread.
fn brocade(q: vec2f, n: vec3f, d: vec3f, t:f32)->vec3f {
    let uv=vec2f(q.x-0.22,0.1525-q.y);
    let border=min(min(q.x,0.421+0.56*abs(uv.y)-q.x),0.1525-abs(uv.y));
    let braid=abs(border-0.019)-0.0019;
    let a=vec2f(abs(uv.x),uv.y-0.008);
    var mark=min(abs(length(a-vec2f(0,0.036))-0.029)-0.0025,
                 length(a-vec2f(0,0.036))-0.018);
    let rays=fxFold(a-vec2f(0,0.036),12.0);
    mark=min(mark,abs(rays.y)+0.50*abs(rays.x-0.042)-0.0057);
    for(var i=0;i<4;i++){
        let f=f32(i);
        let tip=vec2f(0.126-0.017*f,0.058-f*0.035);
        let base=vec2f(0.012,-0.023-f*0.009);
        let u=clamp((a.x-base.x)/(tip.x-base.x),0.0,1.0);
        let dy=abs(a.y-mix(base.y,tip.y,u)+0.018*sin(u*3.14159));
        mark=min(mark,max(max(base.x-a.x,a.x-tip.x),dy-0.009*(1.0-0.79*u)));
    }
    mark=min(mark,a.x+abs(a.y+0.052)*0.39-0.021);
    let trim=min(min(mark,braid),border-0.0065);
    let nLight=abs(dot(n,normalize(vec3f(0.82,0.42,0.62))));
    let grain=0.945+0.074*noise3(vec3f(q*398.0,2.0));
    let scarlet=mix(vec3f(0.21,0.008,0.035),vec3f(0.84,0.054,0.11),0.41+0.46*nLight);
    let thread=fxBrass(n,d,vec3f(1.0,0.69,0.25))+vec3f(0.51,0.27,0.064);
    let shine=exp(-177.0*pow(abs(q.x-0.55*fract(0.43*t)),2.0));
    return mix(scarlet,thread+vec3f(0.69,0.61,0.34)*shine,
               1.0-smoothstep(-0.0009,0.0013,trim))*grain;
}

fn standardRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let rot=fxRotate(0.25+0.09*sin(0.7*t));
    let a=rot*ro.xz*1.137+vec2f(0.172,0);
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y*1.137,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let domain=boxRange(o,d,vec3f(-0.12,0,-0.20),vec3f(0.535,0.76,0.20));
    var color=fxFloor(ro,rd,vec3f(0.146,0.051,0.026),0.34);
    let plane=fxPlane(o,d,vec3f(0,1,0),0.001);
    if plane>0 {
        let p=(o+d*plane).xz;
        let phase=fract(t*0.75);
        let r=length(p);
        color+=vec3f(1,0.47,0.11)*(0.61*fxGlow(r-0.145,0.002)+
            (1.0-phase)*fxGlow(r-0.146-phase*0.134,0.0038));
    }
    var depth=12.0;
    var k=domain.x;
    for(var i=0;i<129 && k<domain.y;i++){
        let p=o+k*d;
        let hit=banner(p,t);
        if hit.x<0.00041 {
            depth=k;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*banner(p+e.xyy,t).x+e.yyx*banner(p+e.yyx,t).x
                           +e.yxy*banner(p+e.yxy,t).x+e.xxx*banner(p+e.xxx,t).x);
            let gold=vec3f(1.0,0.60,0.20);
            color=fxBrass(n,d,gold);
            if hit.y<1.5 {
                color=color*vec3f(0.67,0.53,0.47)*(0.67+0.5*noise3(p*193.0))+vec3f(0.106,0.041,0.023);
            } else if hit.y>4.5 {
                color=brocade(clothPoint(p,t).xy,n,d,t);
            } else if hit.y>3.5 {
                color+=gold*0.63;
            } else if hit.y>2.5 {
                color=vec3f(0.26,0.19,0.18)*(0.28+max(0.0,dot(n,normalize(vec3f(-0.64,0.87,0.6)))))
                    *(0.65+0.62*fbm3(p*131.0));
            }
            break;
        }
        k+=0.88*hit.x;
    }
    let orb=vec3f(0,0.686,0)-o;
    color+=vec3f(1.0,0.56,0.12)*fxStar(orb,d,0.0095)*(0.73+0.23*sin(t*3.2));
    for(var j=0;j<51;j++){
        let f=f32(j);
        let life=fract((0.36+0.18*hash21(vec2f(f,2.6)))*t+hash21(vec2f(f,4.3)));
        let ring=fxPolar(2.41*f+life*1.6)*(0.136+0.071*hash21(vec2f(f,5)));
        let path=ring + vec2f(life*life*0.44,0);
        let tip=vec3f(path.x,0.021+(0.34+0.41*hash21(vec2f(f,11)))*life,path.y);
        let trail=fxTrail(o,d,tip,tip-vec3f(0.014*life,0.016,0));
        if trail.z<depth {
            color+=vec3f(1.0,0.62,0.21)*fxGlow(trail.x,0.0024)*(1.0-0.74*trail.y)*sin(3.14159*life);
        }
    }
    // The slipstream leaves two trails of light at the forked tips.
    for(var i=0;i<2;i++){
        let v=f32(i)*0.305;
        var tail=vec3f(0.0);
        for(var j=0;j<=10;j++){
            let f=f32(j)/10.0;
            let past=t-f*0.4;
            let x=0.505+0.115*f;
            let y=0.617-v+0.041*cos(5.3-3.8*past)-0.046*sin(2.4)+0.082*f*f;
            let z=0.065*sin(8.7-5.2*past+v*4.7)+0.028*cos(16.4-7.6*past-v*6.4);
            let tip=vec3f(x,y,z);
            if j>0 {
                let s=fxTrail(o,d,tail,tip);
                if s.z<depth {
                    color+=vec3f(1,0.36,0.09)*fxGlow(s.x,0.0028)*(1-f)*0.48;
                }
            }
            tail=tip;
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(standardRay(ro,normalize(rd+dx),time)+standardRay(ro,normalize(rd-dx),time));
}
