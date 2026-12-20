const ruby=vec3f(1.0,0.069,0.15);
const ember=vec3f(1.0,0.49,0.038);
const hot=vec3f(1.0,0.91,0.87);

fn path(u:f32,t:f32)->vec3f {
    let theta=10.52*u-2.18*t;
    let radius=sin(3.14159*u)*0.187;
    let x=-0.273+0.554*u+0.127*sin(theta)*sin(3.14159*u);
    let y=0.318+radius*cos(theta)+0.107*u*sin(4.5*t+12.1*u);
    let z=radius*sin(theta)+0.121*u*cos(3.71*t+9.2*u);
    return vec3f(x,y,z);
}

fn circle(o:vec3f,d:vec3f,t:f32)->vec3f {
    let pivot=path(0.0,t);
    let up=normalize(vec3f(0.53,0.21,0.82));
    let x=normalize(cross(vec3f(0,1,0),up));
    let y=cross(up,x);
    let n=fxPlane(o-pivot,d,up,0.0);
    if n<0 {return vec3f(0);}
    let delta=o+d*n-pivot;
    let r=length(delta);
    let q=fxRotate(-t*1.25)*vec2f(dot(delta,x),dot(delta,y));
    let glyph=fxFold(q,6.0);
    let rhombus=abs(abs(glyph.y)+abs(glyph.x-0.084)*0.59-0.026);
    let edge=min(abs(r-0.15),abs(r-0.14));
    let ring=fxFold(fxRotate(t*2.45)*q,39.0);
    let mark=abs(ring.y)+0.39*abs(ring.x-0.126);
    let aa=0.00235;
    return ruby*(0.69*fxGlow(edge,aa)+0.87*fxGlow(r-0.063,aa)+exp(-342.0*r*r))
         +ember*(0.91*fxGlow(rhombus,aa)+0.47*fxGlow(mark,aa*1.42));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.48*sin(time*1.113));
    let u=yaw*ro.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var col=fxFloor(ro,rd,vec3f(0.19,0.041,0.045),0.33);
    let start=path(0.0,time);
    let end=path(1.0,time);
    col+=circle(o,d,time)+ember*fxStar(start-o,d,0.013);
    col+=ruby*fxStar(end-o,d,0.022)+hot*fxStar(end-o,d,0.008);
    for(var j=0;j<5;j++){
        let k=f32(j);
        var prior=start;
        var core=0.0;
        var cloud=0.0;
        var fringe=0.0;
        for(var m=1;m<=81;m++){
            let h=f32(m)/81.0;
            let radial=sin(3.14159*h);
            let angle=27.0*h+1.57*k-time*6.5;
            let axis=vec3f(cos(angle*0.86),sin(angle),cos(angle));
            let p=vec3f(time*8.3,k,f32(m));
            let jitter=vec3f(noise3(p),noise3(p.zxy+1.93),noise3(p.yzx+6.1))-0.5;
            let width=select(0.031,0.0,j==0);
            let center=path(h,time-0.012*k*radial);
            let q=center+radial*(axis*width+jitter*(0.009+k*0.012));
            let s=fxTrail(o,d,prior,q);
            if s.x<0.141 {
                let progress=h+(s.y-1.0)/81.0;
                let bright=(0.27+0.73*pow(0.5+0.5*cos(14.71*progress-9.71*time+k),2.0))*(1.0-smoothstep(0.067,0.14,s.x));
                let w=select(0.0018,0.0031+0.006*(1.0-progress),j==0);
                core=max(core,fxGlow(s.x,w)*bright);
                cloud=max(cloud,fxGlow(s.x,w*3.6)*bright);
                fringe=max(fringe,fxGlow(s.x-w*2.8,w*0.44)*bright);
            }
            prior=q;
        }
        let dye=mix(ruby,ember,0.16*k);
        col+=dye*(cloud*0.66+fringe*0.37)+core*mix(hot,dye,k*0.19);
    }
    for(var j=0;j<81;j++){
        let k=f32(j);
        let h=fract(time*1.93+hash21(vec2f(6.1,k)));
        let source=path(0.17+0.83*hash21(vec2f(k,1.31)),time-0.16*h);
        let theta=fxPolar(k*2.41);
        let r=0.061+0.091*hash21(vec2f(0.46,k));
        let axis=vec3f(0.03*sin(k),theta*r);
        let p=source+h*axis-vec3f(0,0.077*h*h,0);
        let hit=fxTrail(o,d,p,p-0.172*axis);
        col+=mix(ruby,ember,0.5+0.5*sin(k))*fxGlow(hit.x,0.0019)*(1.0-hit.y)*(1.0-h);
    }
    return col;
}
