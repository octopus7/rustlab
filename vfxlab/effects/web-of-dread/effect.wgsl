// Intersect a leg segment directly. Compare the finite cylinder and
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

fn silk(phi: f32, radius: f32, time: f32) -> vec3f {
    let dir=fxPolar(phi);
    let deflect=0.026*cos(3.0*phi+time*3.5+11.2*radius)*radius;
    let p=vec2f(0.406,0.309)*dir*radius;
    let depth=0.128*(1.0-radius*radius)+deflect;
    return vec3f(p.x,p.y-0.039*(1.0-radius),depth);
}

fn widow(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.39+0.12*sin(0.91*time);
    let u=vec3f(cos(yaw),0,-sin(yaw));
    let normal=vec3f(sin(yaw),0,cos(yaw));
    let tilt=0.25+0.092*sin(time*1.12);
    let basis=mat3x3f(u,vec3f(0,cos(tilt),0)-normal*sin(tilt),
        vec3f(0,sin(tilt),0)+normal*cos(tilt));
    let o=(ro-vec3f(0,0.324,0))*basis;
    let d=rd*basis;
    let crimson=vec3f(1.17,0.048,0.136);
    let ice=vec3f(0.19,0.56,0.92);
    let silkBlue=vec3f(0.38,0.43,0.98);
    let body=vec3f(0.047*cos(1.72*time),0.013+0.074*sin(1.83*time),0.174+0.012*sin(3.47*time));
    var h=Surface(9.0,vec3f(0,1,0),0);
    let abdomen=body+vec3f(0,0.105,0.014);
    h=orb(o,d,abdomen,0.099,1,h);
    h=orb(o,d,body,0.068,2,h);
    let head=body+vec3f(0,-0.058,0.038);
    h=orb(o,d,head,0.052,2,h);
    var glow=0.0;
    for(var side=0;side<2;side++){
        let s=select(1.0,-1.0,side==1);
        let tooth=head+vec3f(s*0.029,-0.044,0.018);
        h=capsule(o,d,tooth,tooth+vec3f(s*0.001,-0.018,0.011),0.011,3,h);
        h=capsule(o,d,tooth+vec3f(s*0.001,-0.018,0.011),tooth+vec3f(-s*0.014,-0.043,0.016),0.0062,3,h);
        for(var j=0;j<3;j++){
            let k=f32(j);
            let v=normalize(vec3f(0.33*s+k*0.27*s,k*0.43-0.43,0.97-0.066*k));
            let eye=head+0.051*v;
            h=orb(o,d,eye,0.011-0.002*k,4,h);
            if dot(eye-o,d)<h.t+0.016 {
                glow+=fxGlow(fxRay(eye-o,d),0.0055);
            }
        }
        for(var j=0;j<4;j++){
            let k=f32(j);
            let walk=sin(4.9*time+3.23*k+1.57*s);
            let bend=cos(4.9*time+3.23*k+1.57*s);
            let axis=fxPolar(1.21-k*0.786+0.096*walk);
            let dir=vec3f(axis.x*s,axis.y,0);
            let root=body+vec3f(0.048*s,0.033-0.024*k,0);
            let hip=root+0.091*dir+vec3f(0,0,0.034);
            let knee=body+dir*0.207+vec3f(0,0,0.073+0.031*bend);
            let spoke=select(2.0-k-round(k/2.0),4.0+k+round(k/2.0),side==1);
            let grip=0.875+0.065*walk+0.05*axis.y*sin(1.83*time);
            let stepUp=0.041*max(0.0,bend);
            let tip=silk(spoke*fxTau/13.0+0.112,grip,time)+vec3f(0,0,stepUp);
            let ankle=mix(knee,tip,0.67)+vec3f(0.035*s,0,0.005);
            h=capsule(o,d,root,hip,0.015,2,h);
            h=capsule(o,d,hip,knee,0.012,2,h);
            h=orb(o,d,knee,0.018,2,h);
            h=capsule(o,d,knee,ankle,0.0095,2,h);
            h=capsule(o,d,ankle,tip,0.0058,2,h);
            h=capsule(o,d,mix(hip,knee,0.61),mix(hip,knee,0.72),0.013,4,h);
            h=capsule(o,d,mix(knee,ankle,0.24),mix(knee,ankle,0.29),0.011,3,h);
        }
    }
    var col=fxFloor(ro,rd,vec3f(0.103,0.036,0.215),0.292);
    if h.mat>0 {
        let p=o+h.t*d;
        let n=h.n;
        let blue=vec3f(0.046,0.032,0.119);
        let rim=pow(clamp(1.0+dot(d,n),0,1),2.1);
        let gloss=fxBrass(n,d,blue);
        col=gloss+silkBlue*(rim*0.35+0.09*max(0.0,n.y));
        if h.mat==1 {
            let v=(p-abdomen)/0.099;
            let mark=max(abs(v.x)-abs(v.y)*0.61-0.039,abs(v.y)-0.571);
            let bevel=abs(v.x)-abs(v.y)*0.39;
            col+=ice*0.61*fxGlow(bevel-0.39,0.024)*smoothstep(-0.68,0.0,v.y);
            let shell=0.5+0.5*sin(52.0*v.y+3.4*abs(v.x));
            col+=vec3f(0.093,0.069,0.156)*shell*(1.0-smoothstep(0.4,0.77,abs(v.y)));
            col+=crimson*(1.0-smoothstep(-0.014,0.021,mark));
            col+=crimson*0.27*fxGlow(mark,0.048);
        }
        if h.mat==3 {col=fxBrass(n,d,vec3f(0.98,0.83,0.61));}
        if h.mat==4 {col=crimson*(1.1+rim*0.49);}
    }
    col+=crimson*glow;
    // Luminous radial threads support scalloped silk with a travelling pulse.
    var thread=0.0;
    var dew=vec3f(0);
    for(var j=0;j<13;j++){
        let phi=f32(j)*fxTau/13.0+0.112;
        let to=(f32(j)+1.0)*fxTau/13.0+0.112;
        var prior=silk(phi,0,time);
        for(var k=1;k<=8;k++){
            let v=f32(k)*0.125;
            let point=silk(phi,v,time);
            let pulse=0.56+0.38*pow(0.5+0.5*cos(8.6*v-3.9*time),4.0);
            let strand=fxTrail(o,d,prior,point);
            if strand.z<h.t {thread=max(thread,pulse*fxGlow(strand.x,0.00135));}
            if k>1 {
                let mid=silk(mix(phi,to,0.5),v*0.914,time);
                var start=point;
                for(var l=1;l<=4;l++) {
                    let u0=f32(l)*0.25;
                    let end=silk(mix(phi,to,u0),v*(1.0-0.344*u0*(1.0-u0)),time);
                    let arc=fxTrail(o,d,start,end);
                    if arc.z<h.t {thread=max(thread,pulse*0.73*fxGlow(arc.x,0.00125));}
                    start=end;
                }
                if (k+j)%3==0 && dot(mid-o,d)<h.t {
                    dew+=ice*pulse*fxStar(mid-o,d,0.0037);
                }
            }
            prior=point;
        }
    }
    col+=silkBlue*thread+dew;
    // Venom gathers and falls in staggered drops from each fang.
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==1);
        let age=fract(time*0.79+f32(j)*0.43);
        let mouth=head+vec3f(s*0.015,-0.087,0.034);
        let delta=mouth-o-vec3f(0,age*age*0.17,0);
        if dot(delta,d)<h.t {
            let intensity=smoothstep(0.0,0.19,age)*(1.0-smoothstep(0.71,1.0,age));
            let line=fxTrail(o,d,o+delta,o+delta+vec3f(0,0.016*age,0));
            col+=crimson*intensity*fxGlow(line.x,0.0044);
        }
    }
    return col;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(widow(ro,normalize(rd+e),time)+widow(ro,normalize(rd-e),time));
}
