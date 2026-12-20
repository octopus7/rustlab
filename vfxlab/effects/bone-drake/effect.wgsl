fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}
// Intersect a rounded bone directly. Compare the finite cylinder and
// both spherical ends to retain stable silhouettes even looking down a limb.
struct Surface {
    t: f32,
    n: vec3f,
    mat: f32,
}

fn orb(o: vec3f, d: vec3f, a: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let range=fxBall(o-a,d,r);
    if range.x<0 || range.x>=hit.t || range.y<0 { return hit; }
    return Surface(range.x,(o+d*range.x-a)/r,mat);
}

fn capsule(o: vec3f, d: vec3f, a: vec3f, b: vec3f, r: f32, mat: f32, hit: Surface) -> Surface {
    let span=fxTrail(o,d,a,b);
    if span.x>r { return hit; }
    let v=normalize(b-a);
    let delta=o-a;
    let p=delta-dot(delta,v)*v;
    let q=d-dot(d,v)*v;
    let A=dot(q,q);
    let B=dot(q,p);
    let C=dot(p,p)-r*r;
    let det=B*B-A*C;
    if det>=0.0 && A>1e-7 {
        let t=(-B-sqrt(det))/A;
        let h=dot(delta+t*d,v);
        if h>0.0 && h<length(b-a) && t>0.0 && t<hit.t {
            return Surface(t,normalize(p+t*q),mat);
        }
    }
    return orb(o,d,a,r,mat,orb(o,d,b,r,mat,hit));
}

fn wyrmHead(p: vec3f, gape: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let skull=length((q-vec3f(0,0.016,0))*vec3f(1.07,1.16,0.92))-0.098;
    let bridge=fxRod(q,vec3f(0,0.028,0.035),vec3f(0,0.007,0.161))-0.047;
    let cheek=fxRod(q,vec3f(0.075,-0.003,0.009),vec3f(0.037,-0.008,0.117))-0.032;
    let brow=fxRod(q,vec3f(0.041,0.048,0.077),vec3f(0.097,0.069,-0.037))-0.019;
    let eye=q-vec3f(0.078,0.027,0.057);
    let socket=length(eye*vec3f(0.97,1.21,0.92))-0.042;
    let nose=length((q-vec3f(0.032,0.03,0.167))*vec3f(0.98,1,0.73))-0.015;
    let upper=smoothMin(smoothMin(skull,bridge,0.024),min(cheek,brow),0.012);
    let shaped=max(max(upper,-min(nose,socket)),min(-0.029-q.y,q.z-0.021));
    let hinge=fxRotate(-gape)*vec2f(q.y+0.033,q.z-0.013);
    let jaw=vec3f(q.x,hinge.x,hinge.y);
    let lower=fxRod(jaw,vec3f(0.042,-0.016,0.008),vec3f(0.024,-0.021,0.157))-0.021;
    let chin=length(jaw-vec3f(0,-0.026,0.143))-0.031;
    var h=vec2f(min(min(chin,lower),shaped)*0.76,1);
    let i=round(clamp((q.z-0.063)/0.024,0,4));
    let toothX=0.056-0.0071*i;
    let fang=length(vec2f(q.x-toothX,q.z-0.063-0.024*i))-0.009+(-q.y-0.021)*0.19;
    let teeth=max(fang,abs(q.y+0.042)-0.024);
    h=unite(h,vec2f(teeth*0.83,1));
    let gem=length(eye+vec3f(0.017,0,0.013))-0.022;
    h=unite(h,vec2f(gem,4));
    let t=clamp((-q.z-0.014)/0.181,0,1);
    let peak=vec2f(0.067+0.067*t,0.048+0.102*t*t);
    let horn=length(q.xy-peak)-0.032*(1.0-t);
    let spike=max(horn,abs(q.z+0.104)-0.091);
    return unite(h,vec2f(spike*0.56,2));
}

fn coil(u: f32,time: f32) -> vec3f {
    let angle=2.11+(1.0-u)*8.53+0.21*sin(time*1.37-5.7*u);
    let radius=0.203+0.033*sin(6.1*u+0.97*time);
    let orbit=fxPolar(angle)*radius;
    return vec3f(orbit.x,0.089+0.396*u+0.032*sin(time*2.61+7.13*u),orbit.y);
}

fn dragon(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let breath=pow(0.5+0.5*cos(time*2.78+0.41),1.84);
    let gape=0.146+0.43*breath;
    let center=coil(1,time);
    let yaw=1.11+0.29*sin(time*2.15);
    let forward=normalize(vec3f(sin(yaw),-0.13+0.093*sin(1.86*time),cos(yaw)));
    let right=normalize(cross(vec3f(0,1,0),forward));
    let basis=mat3x3f(right,cross(forward,right),forward);
    let o=(ro-center)*basis;
    let d=rd*basis;
    let ice=vec3f(0.116,0.759,1.12);
    let violet=vec3f(0.245,0.083,0.71);
    let bone=vec3f(0.857,0.774,0.571);
    let span=fxBall(o,d,0.311);
    var hit=Surface(8.0,vec3f(0,1,0),0);
    var t=span.x;
    for(var i=0;i<109 && t<span.y;i++){
        let p=o+t*d;
        let h=wyrmHead(p,gape);
        if h.x<0.00041 {
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*wyrmHead(p+e.xyy,gape).x+e.yyx*wyrmHead(p+e.yyx,gape).x
                +e.yxy*wyrmHead(p+e.yxy,gape).x+e.xxx*wyrmHead(p+e.xxx,gape).x);
            hit=Surface(t,basis*n,h.y);
            break;
        }
        t+=h.x*0.79;
    }
    // Joint frames are rebuilt from neighbouring points of the moving spine.
    var prev=coil(0,time);
    for(var j=1;j<=31;j++){
        let u=f32(j)/31.0;
        let p=coil(u,time);
        let width=0.013+0.031*u;
        if fxRay(p-ro,rd)<0.162 {
            let tangent=normalize(p-prev);
            let side=normalize(cross(vec3f(0,1,0),tangent));
            let up=cross(tangent,side);
            hit=capsule(ro,rd,prev,p,width*0.48,4,hit);
            hit=orb(ro,rd,p,width,1,hit);
            let tip=p+up*(0.021+0.06*u)-tangent*0.031;
            hit=capsule(ro,rd,p,tip,width*0.34,2,hit);
            if j<30 && j>4 {
                for(var k=0;k<2;k++){
                    let s=select(-1.0,1.0,k==1);
                    let elbow=p+side*s*width*1.73;
                    let bend=p+side*s*width*2.27-up*width*0.73-tangent*0.012;
                    let end=p+side*s*width*1.82-up*width*1.91-tangent*0.028;
                    hit=capsule(ro,rd,p,elbow,width*0.41,1,hit);
                    hit=capsule(ro,rd,elbow,bend,width*0.33,1,hit);
                    hit=capsule(ro,rd,bend,end,width*0.24,1,hit);
                    hit=orb(ro,rd,end,width*0.33,2,hit);
                }
            }
        }
        prev=p;
    }
    var color=fxFloor(ro,rd,violet*0.47,0.338);
    if hit.mat>0 {
        let p=ro+rd*hit.t;
        let n=hit.n;
        let rim=pow(clamp(1.0+dot(n,rd),0,1),2.03);
        let key=max(0.0,dot(n,normalize(vec3f(0.47,0.81,0.46))));
        let fleck=fbm3(p*41.0);
        color=bone*(0.19+0.71*key)*(0.61+0.63*fleck)+ice*rim*0.49;
        let skull=(p-center)*basis;
        let eye=length((vec3f(abs(skull.x),skull.y,skull.z)-vec3f(0.078,0.027,0.057))*vec3f(0.97,1.21,0.92));
        color*=0.14+0.86*smoothstep(0.043,0.047,eye);
        if hit.mat==2 {color=fxBrass(n,rd,vec3f(0.84,0.47,0.14));}
        if hit.mat==4 {color=ice*(0.62+0.74*rim+0.26*key);}
    }
    for(var j=0;j<2;j++){
        let a=vec3f(select(-0.061,0.061,j==0),0.027,0.044)-o;
        if dot(a,d)<hit.t+0.028 {color+=ice*fxStar(a,d,0.0086);}
    }
    // The stream falls as it travels away from the jaw. Turbulence is
    // carried along the stream, steepening as the jaw opens.
    let mouth=center+basis*vec3f(0,-0.039-gape*0.064,0.146);
    let plume=boxRange(ro,rd,vec3f(-0.467,0.012,-0.467),vec3f(0.467,mouth.y+0.045,0.467));
    let extent=min(plume.y,hit.t)-plume.x;
    if extent>0.0 && breath>0.0001 {
        let ds=extent/83.0;
        for(var k=0;k<83;k++){
            let p=ro+(plume.x+(f32(k)+0.5)*ds)*rd;
            let age=(mouth.y-p.y)/max(0.164,mouth.y-0.013);
            let u=clamp(age,0.0,1.0);
            // Turn the breath toward the centre of the coil as it descends.
            let path=mouth.xz*(1.0-0.81*u*u)+forward.xz*0.168*(1.0-exp(-5.4*u));
            let centerline=path*min(1.0,0.316/max(0.01,length(path)));
            let wobble=0.019*u*fxPolar(time*4.37-14.1*u);
            let radius=length(p.xz-centerline-wobble);
            if radius>0.143 {continue;}
            let mist=fbm3(p*vec3f(21,11,21)+vec3f(0,time*4.67,0));
            let body=0.028+0.042*u+0.064*(mist-0.53)-radius;
            let heat=smoothstep(-0.023,0.029,body)*(1.0-smoothstep(0.62,1.0,u))*smoothstep(-0.064,0.03,age);
            let pressure=1.0+1.9*exp(-5.0*u);
            color+=ds*heat*breath*pressure*(violet*8.9+ice*heat*13.7);
        }
    }
    let throat=mouth-ro;
    if dot(throat,rd)<hit.t+0.024 {
        color+=ice*breath*fxGlow(fxRay(throat,rd),0.022);
    }
    // Each vertebra leaves a short-lived cinder as the coil turns.
    for(var j=0;j<76;j++){
        let id=f32(j);
        let u=fract(time*0.34+id*0.618);
        let angle=1.94*id+u*6.3;
        let orbit=fxPolar(angle)*(0.257+0.128*hash21(vec2f(id,1.2)));
        let point=vec3f(orbit.x,0.033+0.581*u,orbit.y);
        let v=point-ro;
        if dot(v,rd)<hit.t {color+=mix(violet,ice,u)*fxStar(v,rd,0.0025)*sin(3.14159*u);}
    }
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 && floorT<hit.t {
        let pos=ro+rd*floorT;
        let r=length(pos.xz);
        let cloud=fbm3(vec3f(fxRotate(time*1.39+4.18*r)*pos.xz*9.2,time*0.64));
        color+=violet*(0.46+0.31*breath)*fxGlow(r-0.208+0.13*(cloud-0.5),0.034)*cloud;
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=fxCenter+(ro-fxCenter)/0.934;
    return 0.5*(dragon(origin,normalize(rd+e),time)+dragon(origin,normalize(rd-e),time));
}
