const arc=vec3f(0.103,0.56,1.0);
const electric=vec3f(0.86,0.87,1);
const hot=vec3f(1.0,0.37,0.041);

struct Surface {
    depth:f32,
    color:vec3f
}

// Clip a ray by the eight planes of an irregular charged octahedron.
fn shard(hit:ptr<function,Surface>,o:vec3f,d:vec3f,point:vec3f,basis:mat3x3f,r:vec3f,charge:f32) {
    let v=transpose(basis)*(o-point)/r;
    let w=transpose(basis)*d/r;
    var near=0.0;
    var far=(*hit).depth;
    var normal=vec3f(0);
    for(var i=0;i<8;i++){
        let plane=vec3f(f32(i%2)*2.0-1.0,f32((i/2)%2)*2.0-1.0,f32(i/4)*2.0-1.0);
        let a=dot(plane,w);
        let b=1.0-dot(plane,v);
        if abs(a)<0.00001 {
            if b<0 {return;}
        } else if a>0.0 {far=min(far,b/a);}
        else if b/a>near {near=b/a; normal=plane;}
        if far<=near {return;}
    }
    let q=abs(v+near*w);
    let n=normalize(basis*(normal/r));
    let trim=min(q.x,min(q.y,q.z));
    let seam=1.0-smoothstep(0.012,0.075,trim);
    let stone=fxBrass(n,d,vec3f(0.097,0.153,0.248));
    (*hit).color=stone+mix(arc,hot,charge)*(0.073+seam*0.94+0.3*q.y+0.21*fxGlow(q.y-0.73,0.041));
    (*hit).depth=near;
}

fn shock(o:vec3f,d:vec3f,t:f32)->vec3f {
    let center=vec3f(0,0.321,0);
    var hit=Surface(10.0,fxFloor(o,d,vec3f(0.046,0.137,0.22),0.31));
    let beat=0.5+0.5*cos(t*3.13);
    var tips:array<vec3f,18>;
    var powers:array<f32,18>;
    let ray=o-center;
    for(var j=0;j<18;j++){
        let k=f32(j);
        let spread=(k+0.5)/9.0-1.0;
        let theta=k*2.4+t*0.97;
        let z=fxPolar(theta)*sqrt(1.0-spread*spread);
        let axis=vec3f(z.x,spread,z.y);
        let u=normalize(cross(axis,vec3f(0,1,0)));
        let w=cross(axis,u);
        let phase=k*0.81+t*2.41;
        let turn=cos(phase)*u+sin(phase)*w;
        let basis=mat3x3f(turn,axis,cross(turn,axis));
        let movement=0.5+0.5*cos(t*3.13+0.67*cos(k*0.79));
        let radius=0.164+0.135*movement+0.041*hash21(vec2f(k,1.65));
        let p=radius*axis;
        let heat=pow(0.5+0.5*cos(7.1*t-k*0.87),2.0);
        let size=0.71+0.34*hash21(vec2f(8,k));
        shard(&hit,ray,d,p,basis,vec3f(0.031,0.063,0.031)*size,heat);
        tips[j]=p-axis*0.056*size;
        powers[j]=heat;
    }
    let ball=fxBall(ray,d,0.056+0.019*(1.0-beat));
    if ball.x<ball.y && ball.x<hit.depth {
        let p=ray+d*ball.x;
        let n=normalize(p);
        let f=fbm3(vec3f(p.x*47.0,p.y*47.0-2.81*t,p.z*47.0));
        let caustic=fxGlow(abs(f-0.5),0.031);
        hit.color=arc*(0.24+0.72*f)+electric*caustic+hot*fxGlow(length(n.xy)-0.91,0.043);
        hit.depth=ball.x;
    }
    var light=vec3f(0);
    for(var j=0;j<18;j++) {
        let k=f32(j);
        let end=tips[j];
        let heat=powers[j];
        let tint=mix(arc,hot,heat);
        var prior=vec3f(0);
        var dist=1.0;
        for(var l=1;l<=24;l++){
            let h=f32(l)/24.0;
            let p=vec3f(k,f32(l),t*8.1);
            let delta=vec3f(noise3(p),noise3(p+vec3f(5,13,6)),noise3(p+vec3f(2,3,8)))-0.5;
            let q=end*h+delta*0.065*sin(h*3.14159);
            let s=fxTrail(ray,d,prior,q);
            if s.z<hit.depth {dist=min(dist,s.x);}
            if l==15 && heat>0.29 {
                let start=q+vec3f(-end.z,0.11,end.x)*0.21;
                let branch=fxTrail(ray,d,q,start+delta*0.037);
                let spike=fxTrail(ray,d,start+delta*0.037,start+end*0.14);
                if branch.z<hit.depth {
                    light+=0.57*heat*tint*fxGlow(min(branch.x,spike.x),0.00171);
                }
            }
            prior=q;
        }
        if dot(end-ray,d)<hit.depth+0.01 {light+=tint*fxStar(end-ray,d,0.0051);}
        light+=(0.19+0.51*heat)*(tint*fxGlow(dist,0.0059)+electric*fxGlow(dist,0.0019));
    }
    for(var j=0;j<96;j++){
        let k=f32(j);
        let h=fract(t*1.42+hash21(vec2f(0.172,k)));
        let u=fxPolar(k*2.411+t*0.21);
        let y=1.91*hash21(vec2f(k,0.29))-0.95;
        let axis=normalize(vec3f(u.x,y*1.6,u.y));
        let p=axis*(0.084+0.31*h);
        let s=fxTrail(ray,d,p,p-0.069*h*axis);
        if s.z<hit.depth {
            light+=mix(arc,hot,0.5+0.5*cos(k))*fxGlow(s.x,0.00157)*(1.0-s.y)*sin(h*3.14159);
        }
    }
    return hit.color+light+arc*exp(-13.7*fxRay(-ray,d))*0.41;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(shock(ro,normalize(rd+r),time)+shock(ro,normalize(rd-r),time));
}
