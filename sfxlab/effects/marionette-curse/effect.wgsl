// Intersect a wooden limb directly. Compare the finite cylinder and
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

// Solve a two-link joint in the plane of its preferred bend. The loose
// wrist and ankle positions are driven by the strings, not the camera.
fn joint(root: vec3f, end: vec3f, bend: vec3f, size: f32) -> vec3f {
    let axis=normalize(end-root);
    let side=normalize(bend-axis*dot(axis,bend));
    let height=sqrt(max(0.0,size*size-0.25*dot(end-root,end-root)));
    return 0.5*(root+end)+height*side;
}

fn puppet(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.39*sin(time*1.69);
    let xz=fxRotate(yaw)*ro.xz;
    let dir=fxRotate(yaw)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let swing=sin(3.37*time);
    let hip=vec3f(0.051*swing,0.263+0.027*cos(6.74*time),0.023*cos(3.37*time));
    let neck=hip+vec3f(-0.043*swing,0.135,0.012);
    let head=neck+vec3f(-0.027*swing,0.093,0.014);
    let red=vec3f(1.12,0.039,0.129);
    let gold=vec3f(1.09,0.619,0.21);
    let violet=vec3f(0.38,0.147,0.971);
    var hit=Surface(9.0,vec3f(0,1,0),0);
    hit=capsule(o,d,hip,neck,0.048,1,hit);
    hit=orb(o,d,hip,0.055,2,hit);
    hit=orb(o,d,head,0.073,4,hit);
    hit=capsule(o,d,neck,head,0.019,2,hit);
    let control=vec3f(0,0.649+0.013*cos(3.47*time),0);
    let right=normalize(vec3f(1,0.151*swing,0.31*cos(2.31*time)));
    let forward=normalize(cross(right,vec3f(0,1,0)));
    hit=capsule(o,d,control-0.301*right,control+0.301*right,0.013,1,hit);
    hit=capsule(o,d,control-0.139*forward,control+0.139*forward,0.013,1,hit);
    var threads: array<vec3f,5>;
    var anchors: array<vec3f,5>;
    threads[0]=head;
    anchors[0]=control;
    for(var i=0;i<12;i++){
        let phi=f32(i)*fxTau/12.0;
        let a=fxPolar(phi);
        let point=neck+vec3f(a.x*0.058,0.012+0.007*cos(phi*6.0),a.y*0.058);
        hit=orb(o,d,point,0.021,select(2.0,5.0,i%2==0),hit);
    }
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==1);
        let step=s*cos(3.37*time);
        let arm=neck+vec3f(0.069*s,-0.026+0.019*s*swing,0);
        let wrist=vec3f(0.211*s+0.041*swing,0.393+0.114*s*swing,0.046+0.081*step);
        let elbow=joint(arm,wrist,vec3f(0,-1,-0.33),0.124);
        let leg=hip+vec3f(0.038*s,-0.021,0);
        let ankle=vec3f(0.114*s-0.023*swing,0.063+0.096*max(0.0,step),0.119*s*swing);
        let knee=joint(leg,ankle,vec3f(s*0.21,0,1),0.132);
        hit=capsule(o,d,arm,elbow,0.019,1,hit);
        hit=capsule(o,d,elbow,wrist,0.016,2,hit);
        hit=capsule(o,d,leg,knee,0.022,1,hit);
        hit=capsule(o,d,knee,ankle,0.018,3,hit);
        hit=orb(o,d,arm,0.032,2,hit);
        hit=orb(o,d,elbow,0.024,3,hit);
        hit=orb(o,d,knee,0.028,2,hit);
        hit=orb(o,d,wrist,0.026,4,hit);
        hit=orb(o,d,ankle,0.024,2,hit);
        hit=capsule(o,d,ankle-vec3f(0,0.017,0),ankle+vec3f(0.011*s,-0.023,0.045),0.022,5,hit);
        let a=control+s*right*0.295;
        let b=control+s*right*0.109;
        hit=orb(o,d,a,0.019,2,hit);
        hit=orb(o,d,b,0.017,2,hit);
        threads[1+j]=wrist;
        anchors[1+j]=a;
        threads[3+j]=knee;
        anchors[3+j]=b;
        let ear=head+vec3f(0.07*s,0,0);
        hit=orb(o,d,ear,0.017,2,hit);
    }
    var color=fxFloor(ro,rd,violet*0.17,0.318);
    if hit.mat!=0 {
        let n=hit.n;
        let p=o+hit.t*d;
        let lit=max(0.0,dot(n,normalize(vec3f(-0.46,0.81,0.52))));
        let rim=pow(clamp(1.0+dot(n,d),0,1),2.37);
        let micro=fbm3(p*vec3f(91,21,79));
        let grain=sin(p.y*439.0+4.61*micro);
        color=vec3f(0.51,0.247,0.136)*(0.33+0.64*lit+0.13*grain);
        if hit.mat==1 && p.y>hip.y+0.019 && p.y<neck.y-0.013 {
            let torso=mix(hip,neck,clamp((p.y-hip.y)/0.135,0,1));
            let v=p.xz-torso.xz;
            if length(v)<0.052 {
                let theta=atan2(v.y,v.x)*7.0/fxTau;
                let y=(p.y-hip.y)*19.0;
                let diamond=abs(fract(theta)-0.5)+abs(fract(y)-0.5);
                let pattern=select(vec3f(0.079,0.049,0.168),red*0.74,diamond<0.5);
                color=pattern*(0.48+0.51*lit)+gold*fxGlow(diamond-0.5,0.031)*0.57;
            }
        }
        if hit.mat==2 {color=fxBrass(n,d,gold);}
        if hit.mat==3 {color=vec3f(0.061,0.051,0.127)*(0.48+lit);}
        if hit.mat==4 {
            color=vec3f(0.92,0.832,0.701)*(0.41+0.62*lit);
            let q=p-head;
            if q.z>0.039 && abs(q.y)<0.068 {
                let v=vec2f(abs(q.x),q.y);
                let eye=length(vec2f(v.x-0.028,(v.y-0.011)*0.72))-0.0106;
                let drop=abs(v.x-0.027)+0.44*abs(v.y+0.012)-0.0063;
                let lip=max(abs(v.y+0.036-8.3*v.x*v.x)-0.003,v.x-0.037);
                color=mix(color,vec3f(0.019,0.016,0.046),1.0-smoothstep(0,0.002,min(eye,drop)));
                color=mix(color,red,1.0-smoothstep(0.0,0.002,lip));
            }
        }
        if hit.mat==5 {color=red*(0.34+0.56*lit);}
        color+=violet*rim*0.39;
    }
    for(var i=0;i<5;i++){
        let v=fxTrail(o,d,threads[i],anchors[i]);
        if v.z<hit.t {
            let wave=0.52+0.42*pow(0.5+0.5*sin(time*7.8+12.0*v.y),4.0);
            color+=gold*fxGlow(v.x,0.0012)*wave;
        }
        let delta=anchors[i]-o;
        color+=gold*fxStar(delta,d,0.0037);
    }
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    if ground>0.0 && ground<hit.t {
        let p=(o+ground*d).xz;
        let r=length(p);
        let q=fxFold(fxRotate(0.33*time)*p,12.0);
        let spoke=abs(q.x-0.237)+abs(q.y)-0.052;
        color+=violet*(0.27*exp(-11.0*r*r)+0.7*fxGlow(r-0.301,0.0024));
        color+=red*0.54*fxGlow(r-0.17,0.0016);
        color+=gold*0.42*fxGlow(spoke,0.0017);
    }
    for(var j=0;j<53;j++){
        let id=f32(j);
        let age=fract(0.34*time+0.618*id);
        let point=fxPolar(id*1.87+age*2.38)*(0.172+0.155*hash21(vec2f(id,1.13)));
        let v=vec3f(point.x,0.625*age,point.y)-o;
        if dot(v,d)<hit.t {
            color+=mix(violet,red,age)*fxGlow(fxRay(v,d),0.0031)*sin(3.14159*age);
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.25*(dpdx(rd)+dpdy(rd));
    let origin=vec3f(0,0.335,0)+(ro-fxCenter)/0.873;
    return 0.5*(puppet(origin,normalize(rd+e),time)+puppet(origin,normalize(rd-e),time));
}
