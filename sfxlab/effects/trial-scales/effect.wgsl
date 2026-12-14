// A rigid yoke rotates about a bearing while gravity keeps the pans level.
const meridian = vec3f(0.0,0.558,0.0);
const gilt = vec3f(1.0,0.62,0.205);

fn fulcrum(p:vec3f, swing:f32)->vec2f {
    let r=length(p.xz);
    let orb=length(p-meridian)-0.037;
    let spindle=max(r-0.018,abs(p.y-0.32)-0.237);
    let collar=length(vec2f(r-0.024,abs(p.y-0.283)-0.157))-0.010;
    let column=min(spindle,collar);
    let fold=fxFold(p.xz,8.0);
    let relief=max(fold.x-0.112+0.42*p.y,abs(p.y-0.046)-0.034);
    let base=max(fold.x-0.124,abs(p.y-0.013)-0.010);
    let lip=length(vec2f(r-0.079,p.y-0.081))-0.010;
    let crown=length(vec2f(length((p-meridian).xy)-0.088,p.z))-0.008;
    let jewel=length(vec3f(p.x,p.y-0.644,p.z))-0.016;
    let finial=max(r-0.009,abs(p.y-0.60)-0.049);
    let stem=min(min(column,orb),min(base,min(lip,min(crown,finial))));
    var hit=vec2f(stem,1.0);
    if relief<hit.x {hit=vec2f(relief,2);}
    if jewel<hit.x {hit=vec2f(jewel,3);}
    let rot=fxRotate(-swing);
    let arm=abs(rot*(p-meridian).xy);
    let girder=fxBox(vec3f(arm,p.z),vec3f(0.291,0.008,0.014))-0.001;
    let strut=length(vec2f(arm.y-0.041*sin(arm.x*11.2),p.z))-0.005;
    let bridge=min(girder,max(strut,arm.x-0.277));
    if bridge<hit.x {hit=vec2f(bridge,1);}
    let signX=select(-1.0,1.0,p.x>0.0);
    let eye=meridian+vec3f(fxPolar(swing)*0.274*signX,0);
    let q=p-eye;
    let ring=length(vec2f(length(q.xy)-0.017,q.z))-0.005;
    let radius=length(q.xz);
    let bowl=max(abs(q.y+0.266-2.3*radius*radius)-0.006,radius-0.113);
    let handle=length(vec2f(radius-0.113,q.y+0.236))-0.0065;
    let s=fxFold(q.xz,3.0);
    let rope=fxRod(vec3f(s.xy,q.y),vec3f(0,0,-0.012),vec3f(0.113,0,-0.236))-0.0028;
    let pan=min(min(ring,bowl),min(rope,handle));
    if pan<hit.x {hit=vec2f(pan,1);}
    return hit;
}

fn balance(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let angle=0.31*sin(2.1*t);
    let turn=fxRotate(0.24*sin(0.82*t));
    let v=turn*ro.xz;
    let w=turn*rd.xz;
    let o=vec3f(v.x,ro.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    let box=boxRange(o,d,vec3f(-0.423,0,-0.15),vec3f(0.423,0.705,0.15));
    var depth=20.0;
    var color=fxFloor(ro,rd,vec3f(0.125,0.084,0.113),0.36);
    let landing=fxPlane(o,d,vec3f(0,1,0),0.0);
    if landing>0 {
        let p=(o+landing*d).xz;
        let foot=fxFold(p,8.0);
        let side=select(-1.0,1.0,p.x>0.0);
        let pigment=select(vec3f(0.64,0.15,1.0),vec3f(1.0,0.60,0.16),side>0.0);
        let intensity=0.56-0.32*side*sin(t*2.1);
        let separation=length(p-vec2f(side*0.272*cos(angle),0));
        let mark=fxGlow(separation-0.108,0.0027)+fxGlow(separation-0.083,0.0017);
        color+=pigment*intensity*(0.77*mark+0.46*exp(-67.0*separation*separation));
        color*=0.25+0.75*smoothstep(0.093,0.158,foot.x);
    }
    var k=box.x;
    for(var i=0;i<131 && k<box.y;i++){
        let p=o+k*d;
        let dist=fulcrum(p,angle);
        if dist.x<0.00035 {
            depth=k;
            let e=vec2f(0.00041,-0.00041);
            let n=normalize(e.xyy*fulcrum(p+e.xyy,angle).x+e.yyx*fulcrum(p+e.yyx,angle).x
                           +e.yxy*fulcrum(p+e.yxy,angle).x+e.xxx*fulcrum(p+e.xxx,angle).x);
            color=fxBrass(n,d,gilt)*(0.87+0.23*noise3(173.0*p));
            if dist.y>1.5 || (abs(p.y-0.283)<0.144 && length(p.xz)<0.028) {color=fxBrass(n,d,vec3f(0.09,0.25,0.27))+vec3f(0.024,0.14,0.143)*(0.57+0.41*n.x);}
            if dist.y>2.5 {color=vec3f(0.24,0.98,0.87);}
            break;
        }
        k+=dist.x*0.80;
    }
    let sy=sin(2.1*t);
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==1);
        let eye=meridian+vec3f(fxPolar(angle)*0.274*side,0);
        let pos=eye-vec3f(0,0.164,0);
        let radius=0.051-0.015*sy*side;
        let a=fxBall(o-pos,d,radius);
        let ink=select(vec3f(0.59,0.132,1.0),vec3f(1.0,0.62,0.11),j==1);
        if a.x<a.y && a.x<depth {
            depth=a.x;
            let n=normalize(o+d*depth-pos);
            let noise=fbm3(n*3.7+vec3f(0,1.31*t,3.0));
            let intensity=pow(1.0-clamp(-dot(n,d),0,1),2.0);
            let dark=0.21+0.82*pow(smoothstep(0.34,0.84,noise),2.0);
            let bright=0.67+0.76*noise;
            color=ink*(select(dark,bright,j==1)+intensity);
            if j==1 {color+=vec3f(0.22,0.25,0.32)*noise;}
        }
        let ray=fxRay(pos-o,d);
        if dot(pos-o,d)<depth+radius+0.012 {
            color+=ink*fxGlow(ray-radius,0.0058)*0.63;
        }
        for(var i=0;i<24;i++){
            let f=f32(i);
            let age=fract(0.71*t+f*0.618);
            let run=select(age,1.0-age,j==0);
            let q=fxPolar(f*1.7+run*3.14)*sin(3.14159*run)*0.061;
            let point=pos+vec3f(q.x,run*0.18,q.y);
            let delta=point-o;
            if dot(delta,d)<depth {
                color+=ink*fxStar(delta,d,0.0021)*sin(3.14159*age);
            }
        }
    }
    let tip=meridian+vec3f(0,0.085,0);
    color+=vec3f(0.34,0.96,0.84)*fxStar(tip-o,d,0.006);
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let x=dpdx(rd);
    let y=dpdy(rd);
    return (balance(ro,normalize(rd+0.29*x+0.13*y),time)
          + balance(ro,normalize(rd-0.21*x+0.22*y),time)
          + balance(ro,normalize(rd-0.16*x-0.32*y),time))/3.0;
}
