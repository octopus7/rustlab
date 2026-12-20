const gold=vec3f(1,0.56,0.114);
const mint=vec3f(0.16,0.92,0.69);
const lacquer=vec3f(0.41,0.083,0.107);

struct Hit {
    depth:f32,
    color:vec3f
}

fn stem(hit:ptr<function,Hit>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,r:f32,tone:vec3f,shine:f32){
    let s=fxTrail(o,d,a,b);
    if s.x>r || s.z-r>(*hit).depth {return;}
    let depth=s.z-sqrt(max(0.0,r*r-s.x*s.x));
    if depth>=(*hit).depth {return;}
    let p=o+d*depth;
    let n=normalize(p-mix(a,b,s.y));
    let material=tone*(0.66+0.39*n.y+0.26*n.z)*(0.84+0.29*noise3(p*151.0));
    (*hit).color=mix(material,fxBrass(n,d,tone),shine);
    (*hit).depth=depth;
}

fn shaft(h:f32)->vec3f {
    return vec3f(-0.144+0.49*h,0.023*sin(6.81*h)-0.014*h,0.021*cos(h*4.1));
}

fn broom(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(0.49*sin(1.41*t));
    let pitch=fxRotate(-0.44+0.24*sin(t*2.71));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(pitch*vec2f(a.x,ro.y-0.326-0.042*sin(t*3.23)),a.y);
    let d=vec3f(pitch*vec2f(b.x,rd.y),b.y);
    var hit=Hit(9.0,fxFloor(ro,rd,vec3f(0.094,0.099,0.083),0.34));
    var wake=vec3f(0);
    for(var j=0;j<37;j++){
        let h=f32(j)/37.0;
        let trim=(j%4==0 && j>25) || j==8;
        let paint=select(lacquer,gold,trim);
        let radius=select(0.014+0.004*cos(h*8.2),0.021,trim);
        stem(&hit,o,d,shaft(h),shaft(h+1.0/37.0),radius,paint,select(0.22,0.91,trim));
    }
    let root=shaft(0);
    for(var j=0;j<91;j++) {
        let k=f32(j);
        let angle=k*2.41+0.14*sin(t*3.51+k);
        let radius=sqrt(hash21(vec2f(k,1.12)));
        let u=fxPolar(angle)*radius;
        let p=root+vec3f(0.011,0.022*u);
        let elbow=root+vec3f(-0.086,0.084*u+vec2f(0.011,0));
        let tip=root+vec3f(-0.141-0.077*hash21(vec2f(2.3,k)),0.114*u)
                     +vec3f(0,0.037*sin(t*5.43+u.y),0.022*cos(t*3.9+u.x));
        let tone=mix(vec3f(0.42,0.17,0.074),vec3f(1,0.72,0.26),hash21(vec2f(4.13,k)));
        stem(&hit,o,d,p,elbow,0.0081,tone,0.061);
        stem(&hit,o,d,elbow,tip,0.0041+0.002*cos(k),tone,0.079);
        if j%6==0 && dot(tip-o,d)<hit.depth+0.028 {wake+=gold*fxStar(tip-o,d,0.0034);}
    }
    stem(&hit,o,d,root-vec3f(0.016,0,0),root+vec3f(0.006,0,0),0.043,gold,1.0);
    stem(&hit,o,d,root-vec3f(0.013,0,0),root+vec3f(0.003,0,0),0.047,mint,0.57);
    for(var j=0;j<2;j++){
        let p=root+vec3f(-0.025+0.042*f32(j),0,0);
        stem(&hit,o,d,p,p+vec3f(0.003,0,0),0.043,gold,0.91);
    }
    let cap=shaft(1);
    stem(&hit,o,d,cap,cap+vec3f(0.014,0,0),0.029,gold,0.93);
    stem(&hit,o,d,cap+vec3f(0.014,0,0),cap+vec3f(0.037,0,0),0.018,mint,0.74);
    wake+=mint*fxStar(cap+vec3f(0.038,0,0)-o,d,0.011);
    for(var j=0;j<2;j++){
        var prior=vec3f(0);
        var energy=0.0;
        for(var m=0;m<=61;m++){
            let h=f32(m)/61.0;
            let r=0.051+0.129*h;
            let p=vec3f(0.354-0.714*h,fxPolar(h*15.4-4.11*t+f32(j)*3.14159)*r);
            if m>0 {
                let s=fxTrail(o,d,prior,p);
                if s.z<hit.depth {
                    energy=max(energy,fxGlow(s.x,0.0028)*sin(3.14159*(h+(s.y-1.0)/61.0)));
                }
            }
            prior=p;
        }
        wake+=select(mint,gold,j==1)*energy;
    }
    for(var j=0;j<73;j++){
        let k=f32(j);
        let h=fract(1.12*t+hash21(vec2f(1.72,k)));
        let axis=fxPolar(k*2.4+1.1*h);
        let p=vec3f(0.313-h*0.641,axis*(0.056+0.159*hash21(vec2f(k,3))));
        let s=fxTrail(o,d,p,p+vec3f(0.107,0,0));
        if s.z<hit.depth {
            wake+=mix(gold,mint,0.5+0.5*sin(k))*fxGlow(s.x,0.0019)*(1.0-s.y)*sin(3.14159*h);
        }
    }
    return hit.color+wake;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(broom(ro,normalize(rd+r),time)+broom(ro,normalize(rd-r),time));
}
