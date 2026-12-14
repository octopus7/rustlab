// Coordinates of the two shorelines and the rear siphon are relative to the target.
// First the tips rise in open hooks, then the distal thirds coil around the joints.
fn rise(j:f32)->f32 {
    let t=g.eye_time.w;
    return window(t,0.648+0.021*j,0.855+0.011*j,3.196+0.018*j,3.457+0.021*j);
}
fn grip(j:f32)->f32 {
    return window(g.eye_time.w,0.844+0.012*j,1.082+0.009*j,3.10,3.365-0.016*j);
}
fn spline(a:vec3f,b:vec3f,c:vec3f,d:vec3f,t:f32)->vec3f {
    return b+0.5*t*((c-a)+t*(2.*a-5.*b+4.*c-d+t*(3.*(b-c)+d-a)));
}

fn bound(i:i32,j:f32)->vec3f {
    let t=g.eye_time.w;
    let s=i32(j);
    let flex=sin(5.*t+f32(i)*0.55+j*1.8);
    let sway=sin(4.8*t+j*1.87);
    if j<1.5 {
        let d=select(-1.,1.,s==1);
        let z=select(0.04,0.32,s==1);
        let high=select(0.,0.137,s==1);
        // The proximal limb makes an arch, leaving a gap above the pool.
        switch i {
            case 0: {return vec3f(0.73*d,-0.23,z-0.13);}
            case 1: {return vec3f(0.87*d,0.036,z-0.09);}
            case 2: {return vec3f((0.98+0.03*sway)*d,0.35+high*0.44,z-0.07);}
            case 3: {return vec3f((0.864+0.04*sway)*d,0.627+high+0.04*flex,z+0.038);}
            case 4: {return vec3f((0.674+0.024*sway)*d,0.54+high+0.02*flex,z+0.12);}
            case 5: {return vec3f(0.555*d,0.307+high*0.64,z+0.058);}
            default: {}
        }
        // Stay just outside the wood even as the knee bends.
        let f=enemy(4+s)-enemy(0)+vec3f(0.,0.096,0.);
        let knee=enemy(6+s)-enemy(0);
        let hip=enemy(1)-enemy(0)+vec3f(d*0.052,-0.018,d*0.1);
        let u=f32(i-6)/9.;
        let angle=1.48-7.85*u;
        let center=mix(f,knee,min(1.,0.30+u*0.89))+(hip-knee)*max(0.,u-0.77)*1.43;
        let amp=0.134-0.041*u+0.015*flex*u*u;
        return center+vec3f(d*cos(angle)*amp,0.020*flex*u*u+high*0.22,amp*sin(angle));
    }
    let hip=enemy(1)-enemy(0);
    switch i{
        case 0:{return vec3f(-0.32,-0.24,-0.82);}
        case 1:{return vec3f(-0.11,0.04,-0.87);}
        case 2:{return vec3f(0.23,0.712,-0.81);}
        case 3:{return vec3f(0.57+0.059*sway,1.366+0.078*flex,-0.66);}
        case 4:{return vec3f(0.94+0.066*sway,1.508+0.084*flex,-0.38);}
        case 5:{return vec3f(1.09+0.03*sway,1.151+0.066*flex,-0.14);}
        case 6:{return vec3f(0.76,hip.y+0.046,0.05);}
        case 7:{return hip+vec3f(0.356,-0.014,0.146);}
        default:{}
    }
    let u=f32(i-8)/7.;
    let angle=1.14+6.76*u;
    let center=mix(hip,enemy(2)-enemy(0),0.10+0.97*u);
    let amp=0.206-0.054*u+0.04*smoothstep(0.74,1.,u);
    return center+radial(angle)*amp+vec3f(-0.014,0.035*u*u*flex+0.064*smoothstep(0.82,1.,u),0.);
}
fn radius(u:f32,j:f32)->f32{
    let pinch=1.+0.065*sin(u*14.-g.eye_time.w*6.+1.1*j);
    return (0.0035+select(0.127,0.173,j>1.5)*pow(max(0.,1.-u),0.78))*rise(j)*pinch;
}
// Blend the arches, but wind the distal turns in polar coordinates. Blending
// the tip positions directly would push them through the legs and abdomen.
fn swing(i:i32,j:f32,k:f32)->vec3f{
    let t=g.eye_time.w;
    let wobble=sin(10.*t+0.41*f32(i)+j);
    if i<2 {return bound(i,j);}
    if j<1.5{
        let d=select(-1.,1.,j>0.5);
        let z=mix(-0.187,0.50,j);
        let peak=1.305+0.232*j;
        var p=vec3f(0.);
        switch i {
            case 2:{p=vec3f(0.988*d,0.49,z);}
            case 3:{p=vec3f(1.02*d,peak-0.37,z);}
            case 4:{p=vec3f(0.89*d,peak,z+0.107);}
            case 5:{p=vec3f(0.65*d,peak+0.031,z+0.128);}
            default:{
                let u=f32(i-6)/9.;
                let f=enemy(4+i32(j))-enemy(0);
                let amplitude=0.229-0.144*u;
                let center=vec3f((0.704+0.023*wobble)*d,peak-0.207-u*0.113,z+0.065);
                let angle=2.30+4.23*u;
                let hook=center+amplitude*vec3f(d*cos(angle),sin(angle),0.76*cos(angle));
                let closed=bound(i,j);
                let offset=closed-f;
                let arc=1.48-7.85*u;
                let start=atan2(hook.z-f.z,d*(hook.x-f.x)+0.00001);
                let wind=mix(start,arc,k);
                let r=mix(length(hook.xz-f.xz),length(offset.xz),k);
                let guided=f+vec3f(r*d*cos(wind),mix(hook.y,closed.y,k),r*sin(wind));
                let around=sin(PI*k)*sin(PI*u*0.77);
                let blend=mix(hook,closed,k);
                let contact=enemy(6+i32(j))-enemy(0);
                let off=blend.xz-contact.xz;
                let shift=max(0.,0.25-length(off))*around;
                return mix(blend+vec3f(d*shift,-0.08*around,0.13*around),guided,0.23*around);
            }
        }
        return mix(p+vec3f(0.042*wobble,0.,0.),bound(i,j),k);
    }
    var q=vec3f(0.);
    switch i{
        case 2:{q=vec3f(-0.58,0.805,-0.91);}
        case 3:{q=vec3f(-0.69,1.54,-0.72);}
        case 4:{q=vec3f(-0.14,2.022,-0.45);}
        case 5:{q=vec3f(0.50,1.97,-0.57);}
        case 6:{q=vec3f(0.82,1.626,-0.63);}
        case 7:{q=vec3f(0.80,1.33,-0.35);}
        default:{
            let u=f32(i-8)/7.;
            let b=u*4.87;
            let a=mix(-0.106+0.8*u,1.14+6.76*u,k);
            let r=mix(0.684+0.133*cos(b+1.26),0.206-0.054*u+0.04*smoothstep(0.74,1.,u),k);
            let h=enemy(1)-enemy(0);
            let center=mix(h,enemy(2)-enemy(0),0.10+0.97*u);
            let p=mix(vec3f(0.,1.34-0.148*sin(b+0.75),0.),center+vec3f(-0.014,0.,0.),k);
            let hook=smoothstep(0.,0.74,k)*(1.-k);
            return p+radial(a)*r+UP*(0.035*u*u*sin(5.*t+f32(i)*0.55+j*1.8)+0.064*smoothstep(0.82,1.,u)-0.33*hook);
        }
    }
    return mix(q+vec3f(0.04*wobble,0.,0.),bound(i,j),k);
}
fn point(i:i32,j:f32)->vec3f {
    let k=grip(j);
    let h=rise(j);
    let root=bound(1,j);
    var begin=bound(i,j);
    if k<0.99999 {begin=swing(i,j,k);}
    let release=smoothstep(3.10,3.34,g.eye_time.w)*(1.-k);
    let tail=f32(i)/15.;
    let drift=radial(2.35*j+3.*tail)*0.37*tail-UP*max(begin.y,0.)*(0.38+0.33*tail);
    let p=mix(root,begin+drift*release,h);
    return enemy(0)+vec3f(p.x,p.y-(1.-h)*0.174,p.z);
}
struct Tube { p:vec3f,dir:vec3f,a:vec3f,b:vec3f,r:f32 }
fn tube(u:f32,j:f32)->Tube{
    let f=u*15.;
    let i=min(i32(f),14);
    let v=f-f32(i);
    let a0=point(max(0,i-1),j);
    let b0=point(i,j);
    let c0=point(i+1,j);
    let d0=point(min(i+2,15),j);
    let p=spline(a0,b0,c0,d0,v);
    let slope=(c0-a0)+v*(2.*(2.*a0-5.*b0+4.*c0-d0)+v*3.*(3.*(b0-c0)+d0-a0));
    let dir=normalize(slope+vec3f(0.,0.000001,0.));
    let turn=grip(j)*smoothstep(0.27,0.44,u);
    let guide=mix(vec3f(-0.19,0.16,1.),UP,turn);
    let b=normalize(cross(guide,dir)+vec3f(0.00001));
    let n=cross(dir,b);
    let roll=0.96*sin(8.91*u-1.42*j+1.44)+0.18*sin(2.84*g.eye_time.w+u*4.)-0.57*turn;
    return Tube(p,dir,n*cos(roll)+b*sin(roll),b*cos(roll)-n*sin(roll),radius(u,j));
}
fn arm(s:vec3f)->Geo {
    let q=tube(s.x,s.z);
    let a=TAU*s.y;
    let n=q.a*cos(a)+q.b*sin(a);
    let flutes=0.025*cos(5.*a+2.*s.x)+0.022*sin(66.*s.x+cos(a)*3.);
    let r=q.r*(1.+flutes-0.105*pow(saturate(cos(a)),3.));
    return Geo(q.p+n*r,normalize(n+q.dir*0.033),s,vec3f(0.033,0.018,0.092),0.);
}

// Paired hollow cups, narrowing with the diameter of the arm.
// The lip and concave bowl are one continuous surface of revolution.
fn sucker(s:vec3f)->Geo{
    let j=floor(s.z/40.);
    let col=s.z-j*40.;
    let row=floor(col*0.5);
    let side=fract(col*0.5)*4.-1.;
    let u=0.077+row*0.042+0.009*side;
    let q=tube(u,j);
    let a=side*0.429;
    let n=q.a*cos(a)+q.b*sin(a);
    let lateral=normalize(cross(n,q.dir));
    let dir=q.dir*cos(s.x*TAU)+lateral*sin(s.x*TAU);
    let w=select(0.317,0.379,j>1.5)*(0.92+0.08*sin(6.*u));
    let curve=array<vec3f,8>(
       vec3f(1.08,0.735,0.01),vec3f(0.94,1.,0.25),vec3f(1.,1.115,0.42),
       vec3f(0.93,1.147,0.81),vec3f(0.739,1.179,1.),vec3f(0.557,1.144,0.72),
       vec3f(0.48,1.046,0.12),vec3f(0.,1.01,0.));
    let h=curve[u32(round(s.y*7.))];
    let p=q.p+q.r*(n*h.y+dir*w*h.x);
    let normal=normalize(n*max(0.16,h.z)+dir*(1.-h.z)*select(1.,-1.,s.y>0.6));
    return Geo(p,normal,vec3f(h.z,s.y,u),vec3f(0.066,0.22,0.24),1.);
}
fn skill_geo(s:vec3f,kind:f32)->Geo{
    // Collapse the complete grid before emergence and after submersion.
    if g.eye_time.w<0.648 || g.eye_time.w>=3.50 {
        return Geo(vec3f(0.,-0.25,0.),UP,vec3f(0.),vec3f(0.),kind);
    }
    if kind<0.5{return arm(s);}
    return sucker(s);
}
