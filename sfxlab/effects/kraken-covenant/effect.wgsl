// Intersect a tentacle segment directly. Compare the finite cylinder and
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

// Follow the spine of each arm from the summoning pool to its curled tip.
fn arm(id: f32, u: f32, time: f32) -> vec3f {
    let phase=2.44*time+id*1.57;
    let angle=id*fxTau/7.0+u*(0.83+0.43*cos(phase+2.14*u))+0.11*sin(time*0.74);
    let length0=0.413+0.136*sin(2.21*id+0.68*time);
    let curl=clamp((u-0.54)/0.46,0,1);
    let width=0.147+0.137*sin(3.84*u)+0.074*curl*cos(5.91*curl+phase);
    let orbit=fxPolar(angle)*width;
    let y=0.026+length0*u+0.096*curl*sin(4.87*curl+phase);
    return vec3f(orbit.x,y,orbit.y);
}

fn pact(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let sea=vec3f(0.037,0.72,0.767);
    let violet=vec3f(0.41,0.078,0.96);
    let gold=vec3f(1.02,0.56,0.137);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var hit=Surface(select(9.0,ground,ground>0),vec3f(0,1,0),0);
    let center=vec3f(0,0.467+0.038*cos(time*2.41),0);
    hit=orb(ro,rd,center,0.091,4,hit);
    var glow=0.0;
    for(var j=0;j<7;j++){
        let id=f32(j);
        var prev=arm(id,0,time);
        var radialAxis=normalize(vec3f(prev.x,0,prev.z));
        for(var k=1;k<=24;k++){
            let u=f32(k)/24.0;
            let point=arm(id,u,time);
            let width=0.005+0.069*(1.0-u);
            let trail=fxTrail(ro,rd,prev,point);
            let tangent=normalize(point-prev);
            radialAxis=normalize(radialAxis-tangent*dot(tangent,radialAxis));
            if trail.x<width*1.71 && trail.z<hit.t+width*2.0 {
                hit=capsule(ro,rd,prev,point,width,1,hit);
                let normal=radialAxis;
                let binormal=cross(tangent,normal);
                let theta=0.34*sin(id*1.91)+u*3.17+0.49*sin(2.91*time+id);
                for(var side=0;side<2;side++){
                    let a=theta+select(0.34,-0.34,side==0);
                    let radial=normal*cos(a)+binormal*sin(a);
                    let cup=point+radial*width*0.971;
                    let size=min(0.0125,width*0.28);
                    let aperture=fxBall(ro-cup,rd,size);
                    if aperture.y>0 && aperture.x<hit.t {
                        let n=normalize(ro+aperture.x*rd-cup);
                        let face=dot(n,radial);
                        hit=Surface(aperture.x,n,select(2.0,3.0,face>0.71));
                    }
                }
                if trail.z<hit.t+0.023 {glow+=fxGlow(trail.x-width,0.0022)*0.047;}
            }
            if k==24 { hit=orb(ro,rd,point,0.011,5,hit); }
            prev=point;
        }
    }
    var color=studio(rd);
    if hit.mat==0 && ground>0 {
        let p=(ro+ground*rd).xz;
        let r=length(p);
        let q=fxRotate(1.82*time+7.7*r)*p;
        let mist=fbm3(vec3f(q*14.72,time*0.38));
        let wave=0.5+0.5*cos(154.0*r+4.71*time+6.43*mist);
        let fade=1.0-smoothstep(0.267,0.416,r);
        let gap=r+0.053*(mist-0.5)-0.293;
        color+=fade*(violet*mist*(0.29+0.41*wave)+sea*mist*wave*0.53);
        color+=sea*fxGlow(gap,0.0031);
    } else if hit.mat!=0 {
        let n=hit.n;
        let p=ro+rd*hit.t;
        let edge=pow(clamp(1.0+dot(n,rd),0,1),1.84);
        let spec=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.71,0.57,0.39)))),12.0);
        let key=max(0.0,dot(n,normalize(vec3f(-0.56,0.71,0.64))));
        let grain=fbm3(p*61.0+vec3f(time*0.38,0.56*time,0));
        let stripe=fxGlow(grain-0.56,0.036);
        let coat=vec3f(0.057,0.019,0.126)+violet*(0.28*grain+0.124*stripe);
        color=coat*(0.34+0.71*key)+sea*(0.33*edge+0.41*spec);
        if hit.mat==2 {
            color=sea*(0.52+0.47*key+0.53*edge);
        }
        if hit.mat==3 {color=vec3f(0.018,0.081,0.097)+sea*0.081*edge;}
        if hit.mat==5 {color=fxBrass(n,rd,gold)+gold*0.27;}
        if hit.mat==4 {
            let rotation=fxRotate(1.17*time);
            let q=rotation*n.xz;
            let flow=fbm3(vec3f(q*4.2,n.y*4.2+time*0.56));
            color=violet*(0.21+0.68*flow)+gold*(edge+0.53*spec);
            let mark=fxFold(n.xy,7.0);
            let rune=0.49*mark.x+abs(mark.y)-0.35;
            color+=gold*fxGlow(rune,0.019);
        }
    }
    color+=sea*glow;
    color+=violet*exp(-57.0*pow(fxRay(center-ro,rd),2.0))*0.27;
    for(var i=0;i<68;i++){
        let id=f32(i);
        let age=fract(time*0.41+id*0.618);
        let orbit=fxPolar(id*1.73+age*3.42)*(0.294+0.086*hash21(vec2f(id,0.341)));
        let bubble=vec3f(orbit.x,0.521*age,orbit.y);
        let p=bubble-ro;
        if dot(p,rd)<hit.t {
            let r=0.002+0.008*pow(hash21(vec2f(id,2.41)),3.0);
            color+=sea*fxGlow(fxRay(p,rd)-r,0.0015)*sin(3.14159*age);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(pact(ro,normalize(rd+e),time)+pact(ro,normalize(rd-e),time));
}
