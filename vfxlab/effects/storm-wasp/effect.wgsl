struct Insect {
    depth:f32,
    color:vec3f
}

const gold=vec3f(0.98,0.59,0.098);
const black=vec3f(0.077,0.064,0.121);
const honey=vec3f(1.0,0.87,0.17);
const cyan=vec3f(0.11,0.78,1.0);

fn plate(insect:ptr<function,Insect>,o:vec3f,d:vec3f,base:vec3f,radius:vec3f,paint:vec3f,kind:i32){
    let p=(o-base)/radius;
    let v=d/radius;
    let s=fxBall(p,normalize(v),1.0);
    let near=s.x/length(v);
    if s.x>=s.y || near>=(*insect).depth {return;}
    let local=p+v*near;
    let n=normalize(local/radius);
    let coat=fxBrass(n,d,paint);
    let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.32);
    var color=coat*0.84+paint*(0.27+0.24*n.y);
    if kind==1 {
        let q=vec2f(atan2(local.y,local.z)*7.0,atan2(local.x,local.z)*6.0);
        let facet=0.71+0.29*abs(cos(q.x)*cos(q.y));
        color=coat*0.65+cyan*facet*(0.77+0.26*n.y);
    }
    if kind==2 {
        let wave=cos(13.7*local.z+1.71*local.y);
        let trim=mix(black,gold,smoothstep(-0.16,0.13,wave));
        color=fxBrass(n,d,trim)*0.82+trim*0.6;
    }
    (*insect).color=color+vec3f(0.63,0.67,0.78)*rim*0.52;
    (*insect).depth=near;
}

fn joint(insect:ptr<function,Insect>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,w:f32,tint:vec3f) {
    let s=fxTrail(o,d,a,b);
    let r=w*(1.0-0.37*s.y);
    if s.z>=(*insect).depth || s.x>=r {return;}
    let p=s.z-sqrt(max(0.0,r*r-s.x*s.x));
    let n=normalize(o+d*p-mix(a,b,s.y));
    (*insect).color=tint*0.28+fxBrass(n,d,tint);
    (*insect).depth=p;
}

fn wing(insect:ptr<function,Insect>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,width:f32,side:f32,t:f32) {
    let long=normalize(b-a);
    let wide=normalize(cross(vec3f(0,side,0),long));
    let normal=cross(long,wide);
    let s=fxPlane(o-a,d,normal,0.0);
    if s<=0.0 || s>=(*insect).depth {return;}
    let local=o+d*s-a;
    let u=dot(local,long)/length(b-a);
    let v=dot(local,wide)/width;
    let h=2.0*u-1.0;
    let r=length(vec2f(h,v+0.22*h));
    if r>1.0 {return;}
    let branch=u+0.22*v*v+0.18*abs(v);
    let vein=abs(fract(branch*5.5)-0.5)/5.5;
    let ribs=min(vein,abs(v+0.21*h)*0.128);
    let tint=mix(cyan,vec3f(0.85,0.57,1),0.5+0.5*sin(9.0*u+3.0*v+t*5.0));
    let gloss=pow(1.0-abs(dot(d,normal)),2.1);
    let lacquer=tint*(0.51+0.71*gloss+0.27*abs(v));
    let trim=1.0-smoothstep(0.014,0.062,1.0-r);
    let etch=1.0-smoothstep(0.0019,0.0064,ribs);
    (*insect).color=(*insect).color*0.45+lacquer*(0.57+0.65*etch)+honey*trim;
}

fn swarmRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let beat=sin(t*21.42+2.24);
    let yaw=fxRotate(0.53+0.43*cos(1.46*t+2.43));
    let pitch=fxRotate(-0.26+0.19*sin(t*2.13));
    let x=yaw*ro.xz;
    let y=yaw*rd.xz;
    let o=vec3f(x.x,pitch*vec2f(ro.y-0.308-0.043*sin(t*4.33),x.y));
    let d=vec3f(y.x,pitch*vec2f(rd.y,y.y));
    var bee=Insect(9.0,fxFloor(ro,rd,vec3f(0.117,0.109,0.048),0.29));
    plate(&bee,o,d,vec3f(0,0,0.011),vec3f(0.078,0.088,0.093),gold,0);
    plate(&bee,o,d,vec3f(0,-0.028,-0.131),vec3f(0.076,0.079,0.141),black,2);
    joint(&bee,o,d,vec3f(0,-0.031,-0.234),vec3f(0,-0.084,-0.32),0.014,gold);
    plate(&bee,o,d,vec3f(0,0.022,0.117),vec3f(0.096,0.073,0.071),black,0);
    plate(&bee,o,d,vec3f(0,-0.006,0.156),vec3f(0.054,0.046,0.044),gold,0);
    var spark=vec3f(0);
    let spread=0.091+0.014*cos(t*5.2);
    let level=0.18+0.022*sin(t*5.73);
    for(var i=0;i<2;i++){
        let side=2.0*f32(i)-1.0;
        let eye=vec3f(0.066*side,0.041,0.151);
        plate(&bee,o,d,eye,vec3f(0.044,0.055,0.046),black,1);
        plate(&bee,o,d,eye+vec3f(0.013*side,0.024,0.037),vec3f(0.009),vec3f(1.2),0);
        let brow=vec3f(0.027*side,0.083,0.142);
        let knuckle=vec3f(0.04*side,0.14,0.17);
        let feeler=vec3f(spread*side,level,0.226);
        joint(&bee,o,d,brow,knuckle,0.008,black);
        joint(&bee,o,d,knuckle,feeler,0.0061,gold);
        plate(&bee,o,d,feeler,vec3f(0.012),gold,0);
        spark+=honey*fxStar(feeler-o,d,0.0088);
        for(var j=0;j<3;j++){
            let k=f32(j);
            let root=vec3f(0.045*side,-0.024,0.056-0.051*k);
            let thigh=root+vec3f(0.073*side,-0.056,0.041-0.053*k);
            let shin=thigh+vec3f(0.015*side,-0.079+0.026*cos(t*5.1+k),-0.043);
            joint(&bee,o,d,root,thigh,0.011,gold);
            joint(&bee,o,d,thigh,shin,0.0095,black*2.21);
            plate(&bee,o,d,thigh,vec3f(0.011),honey,0);
            joint(&bee,o,d,shin,shin+vec3f(-0.007*side,-0.017,0.045),0.006,gold);
        }
        let socket=vec3f(0.047*side,0.055,0.024);
        let tip=vec3f((0.363-0.061*beat*beat)*side,0.106+0.176*beat,-0.039);
        let tip2=vec3f((0.247-0.013*beat*beat)*side,0.061+0.143*beat,-0.214);
        joint(&bee,o,d,socket,tip,0.0051,gold);
        wing(&bee,o,d,socket,tip,0.077,side,t);
        wing(&bee,o,d,socket,tip2,0.056,side,t);
        spark+=cyan*fxStar(tip-o,d,0.0057);
    }
    var last=vec3f(-spread,level,0.226);
    var near=1.0;
    for(var i=1;i<=21;i++) {
        let h=f32(i)/21.0;
        let delta=sin(h*3.14159)*(noise3(vec3f(f32(i),9.12,t*9.27))-0.33);
        let p=vec3f(spread*(2.0*h-1.0),level+0.075*delta,0.226+0.04*delta);
        near=min(near,fxTrail(o,d,last,p).x);
        last=p;
    }
    for(var j=0;j<47;j++){
        let k=f32(j);
        let h=fract(t*1.46+hash21(vec2f(k,0.65)));
        let signum=select(1.0,-1.0,j%2==0);
        let p=vec3f(signum*(0.129+0.183*hash21(vec2f(9.1,k))),
                    0.114+0.17*cos(k*2.41)-0.24*h,0.067-0.39*h);
        let q=p+vec3f(-signum*0.013,0.036,0.061);
        let trail=fxTrail(o,d,p,q);
        if trail.z<bee.depth {
            let dye=mix(honey,cyan,0.5+0.5*sin(k));
            spark+=dye*sin(3.14159*h)*(1.0-trail.y)*fxGlow(trail.x,0.00156)*0.84;
        }
    }
    return bee.color+spark+cyan*fxGlow(near,0.0062)+vec3f(1)*fxGlow(near,0.0021);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(swarmRay(ro,normalize(rd+delta),time)+swarmRay(ro,normalize(rd-delta),time));
}
