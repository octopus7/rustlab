struct Plumage {
    t: f32,
    rgb: vec3f,
}

// A flight feather in the bird's articulated wing frame.
fn plume(o: vec3f, d: vec3f, start: vec3f, end: vec3f, axis: vec3f,
         width: f32, shade: f32, h: Plumage) -> Plumage {
    let delta=end-start;
    let u=normalize(delta);
    let n=normalize(cross(axis,u));
    let v=cross(u,n);
    let t=fxPlane(o-start,d,n,0.0);
    if t<0.0 || t>=h.t {return h;}
    let p=o+t*d-start;
    let y=dot(p,u)/length(delta);
    if y<0.0 || y>1.0 {return h;}
    let x=dot(p,v)/width;
    let mask=0.92-1.02*pow(y,3.1)+0.12*sin(3.14*y);
    if abs(x)>mask {return h;}
    let edge=fxGlow(abs(x)-mask,0.091);
    let gloss=pow(abs(dot(reflect(d,n),normalize(vec3f(0.3,0.82,0.5)))),6.0);
    let shaft=fxGlow(x,0.053)*(1.0-y);
    let purple=vec3f(0.265,0.245,0.596);
    let shade0=0.41+0.43*shade+0.47*gloss+0.12*x;
    let base=mix(vec3f(0.036,0.022,0.078),purple,shade0*y)+purple*shaft*0.52;
    return Plumage(t,base+mix(vec3f(0.158,0.22,0.437),vec3f(0.94,0.124,0.44),y*y)*edge*0.52);
}

fn anatomy(o: vec3f,d: vec3f,center: vec3f,radii: vec3f,c: vec3f,h: Plumage) -> Plumage {
    let v=d/radii;
    let ray=v/length(v);
    let depth=fxBall((o-center)/radii,ray,1);
    let t=depth.x/length(v);
    if depth.y<0.0 || t>=h.t {return h;}
    let p=(o+t*d-center)/radii;
    let n=normalize(p/radii);
    let key=dot(n,normalize(vec3f(-0.47,0.81,0.39)));
    let rim=pow(clamp(1.0+dot(n,d),0,1),1.93);
    let texture=fbm3(p*6.0);
    return Plumage(t,c*(0.42+0.47*max(0.0,key)+0.38*texture)+vec3f(0.29,0.19,0.57)*rim);
}

fn crow(o: vec3f, d: vec3f, flap: f32, h0: Plumage) -> Plumage {
    let black=vec3f(0.108,0.079,0.197);
    var h=anatomy(o,d,vec3f(0),vec3f(0.049,0.048,0.113),black,h0);
    h=anatomy(o,d,vec3f(0,0.029,0.102),vec3f(0.04,0.041,0.047),black,h);
    // The beak tapers and hooks down at the tip.
    let span=boxRange(o,d,vec3f(-0.03,0.007,0.127),vec3f(0.03,0.049,0.203));
    if span.y>span.x {
        var t=span.x;
        for(var k=0;k<24 && t<min(h.t,span.y);k++){
            let p=o+d*t;
            let u=clamp((p.z-0.13)/0.069,0,1);
            let y=p.y+0.017*u*u-0.033;
            let size=length(vec2f(p.x*0.68,y))-0.016*(1.0-u);
            if size<0.0004 {
                let edge=fxGlow(y+0.002,0.0013);
                h=Plumage(t,vec3f(0.48,0.36,0.34)*(0.74+31.0*y-0.27*edge));
                break;
            }
            t+=size*0.81;
        }
    }
    for(var j=0;j<7;j++){
        let s=f32(j)-3.0;
        h=plume(o,d,vec3f(0,0,-0.064),vec3f(s*0.024,-0.047,-0.258+0.003*s*s),
            vec3f(1,0,0),0.021,f32(j)*0.079,h);
    }
    for(var side=0;side<2;side++){
        let signX=select(-1.0,1.0,side==0);
        let eye=vec3f(signX*0.034,0.043,0.118);
        h=anatomy(o,d,eye,vec3f(0.009),vec3f(1.5,0.043,0.031),h);
        let hinge=vec3f(signX*cos(flap),sin(flap),0);
        let wrist=hinge*0.137+vec3f(0,0.028,0.055);
        let elbow=hinge*0.099+vec3f(0,0.017,-0.019);
        let spread=vec3f(signX*cos(flap-0.41),sin(flap-0.41),0);
        let forward=vec3f(0,0,1);
        for(var j=0;j<10;j++){
            let u=f32(j)/9.0;
            let root=mix(wrist,elbow,u);
            let end=elbow+spread*(0.277-0.228*u*u)+forward*(0.057-0.236*u);
            h=plume(o,d,root,end,forward+spread*0.29,0.031,0.5+0.45*cos(4.71*u),h);
        }
        for(var j=0;j<10;j++){
            let u=f32(j)/9.0;
            let root=vec3f(0,0.011,0.036)+wrist*u*0.92;
            let end=elbow*u+spread*(0.046+0.122*u)-forward*(0.15-0.051*u);
            h=plume(o,d,root,end,hinge,0.036,0.24+0.17*u,h);
        }
        h=plume(o,d,vec3f(0,0.021,0.036),wrist+0.126*spread,forward,0.048,0.72,h);
    }
    return h;
}

fn flight(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o=ro-fxCenter;
    let haze=vec3f(0.38,0.061,0.61);
    let rose=vec3f(1.1,0.039,0.268);
    var h=Plumage(8.0,fxFloor(ro,rd,haze*0.35,0.32));
    var eyes=vec3f(0);
    for(var j=0;j<7;j++){
        let id=f32(j);
        let phase=1.61*time+id*2.40-2.05;
        let dir=fxPolar(phase);
        let radius=select(0.248,0.181,j==0)+0.032*sin(time*1.68+id*3.21);
        let y=0.148-0.047*id+0.043*sin(phase*1.5+id);
        let center=vec3f(dir.x*radius,y,dir.y*radius);
        let scale=select(0.351+0.078*cos(id*3.23),0.694,j==0);
        if fxRay(center-o,rd)>0.44*scale {continue;}
        let front=normalize(vec3f(-dir.y,0.24*cos(1.5*phase+id),dir.x));
        let across=normalize(cross(vec3f(0,1,0),front));
        let up=cross(front,across);
        let bank=0.31+0.26*cos(1.51*time+id);
        let basis=mat3x3f(across*cos(bank)+up*sin(bank),up*cos(bank)-across*sin(bank),front);
        let p=(o-center)*basis/scale;
        let d=rd*basis;
        let flap=0.18+0.95*sin(9.17*time+id*3.57+2.21);
        let hit=crow(p,d,flap,Plumage(h.t/scale,h.rgb));
        h=Plumage(hit.t*scale,hit.rgb);
        for(var k=0;k<2;k++){
            let e=vec3f(select(-0.034,0.034,k==1),0.043,0.118)-p;
            if dot(e,d)<hit.t+0.018 {eyes+=rose*fxGlow(fxRay(e,d),0.0066);}
        }
    }
    var col=h.rgb+eyes;
    // Thin traces follow the elliptical paths of the near and far birds.
    for(var j=0;j<7;j++){
        let id=f32(j);
        var prev=vec3f(0);
        var mark=0.0;
        for(var k=0;k<=17;k++){
            let u=f32(k)/17.0;
            let past=time-0.58*u;
            let phase=1.61*past+id*2.40-2.05;
            let radius=select(0.248,0.181,j==0)+0.032*sin(past*1.68+id*3.21);
            let y=0.148-0.047*id+0.043*sin(phase*1.5+id);
            let xz=fxPolar(phase)*radius;
            let point=vec3f(xz.x,y,xz.y);
            if k>0 {
                let ray=fxTrail(o,rd,prev,point);
                if ray.z<h.t {
                    mark=max(mark,fxGlow(ray.x,0.0016+0.006*u)*pow(1.0-u,1.1));
                }
            }
            prev=point;
        }
        col+=mix(rose,haze,0.41)*mark*0.53;
    }
    // A column of black vapour gathers where the ravens turn.
    let b=boxRange(o,rd,vec3f(-0.39,-0.3,-0.39),vec3f(0.39,0.452,0.39));
    let extent=min(b.y,h.t)-b.x;
    if extent>0.0 {
        let ds=extent/53.0;
        for(var i=0;i<53;i++){
            let p=o+rd*(b.x+(f32(i)+0.5)*ds);
            let yaw=7.44*p.y-time*2.9;
            let ring=fxRotate(yaw)*p.xz;
            let r=length(ring);
            let influence=exp(-29.0*r*r)*(1.0-smoothstep(0.16,0.43,p.y));
            let cloud=fbm3(vec3f(9.7*ring,p.y*4.0-time*1.4));
            let smoke=smoothstep(0.35,0.81,cloud);
            col+=ds*influence*smoke*(haze*2.51+rose*2.03*exp(-5.7*r));
        }
    }
    for(var j=0;j<65;j++){
        let id=f32(j);
        let u=fract(time*0.37+0.618*id);
        let q=fxPolar(1.93*id+5.9*u)*(0.087+0.28*hash21(vec2f(id,1.72)));
        let delta=vec3f(q.x,0.643*u-0.29,q.y)-o;
        if dot(delta,rd)<h.t {col+=rose*fxGlow(fxRay(delta,rd),0.0021)*sin(3.14159*u);}
    }
    return col;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    let origin=fxCenter+(ro-fxCenter)/0.94;
    return 0.5*(flight(origin,normalize(rd+e),time)+flight(origin,normalize(rd-e),time));
}
