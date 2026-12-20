// A single arch bends under the weight of five pendulous flowers. Their
// pearl drops accelerate as they fall and turn into ground waves at impact.
fn branchAt(f:f32,t:f32)->vec3f {
    return vec3f(-0.193+0.110*f+0.012*cos(2.41*t),0.672-0.021*(f+0.48)*(f+0.48),0.032*sin(f*2.83));
}

fn bellPos(f:f32,t:f32)->vec3f {
    let knot=branchAt(f,t);
    let swing=0.57*sin(2.41*t-0.81*f);
    return knot+vec3f(0.081*sin(swing),-0.081*cos(swing),0.029*cos(2.19*t+f));
}

fn flower(p:vec3f,t:f32)->vec3f {
    let h=clamp(p.y/0.672,0.0,1.0);
    let stem=vec3f(-0.078-0.215*h-0.095*sin(3.14159*h)+0.012*cos(2.41*t)*h,p.y,-0.078*h);
    let cane=max(max(-p.y,p.y-0.674),length((p-stem).xz)-0.014+0.004*h);
    var hit=vec3f(cane,1.0,0);
    var prev=vec3f(-0.293+0.012*cos(2.41*t),0.672,-0.078);
    for(var i=0;i<5;i++){
        let f=f32(i);
        let knot=branchAt(f,t);
        let bulb=bellPos(f,t);
        let stick=min(fxRod(p,prev,knot)-0.009,fxRod(p,knot,bulb)-0.004);
        prev=knot;
        if stick<hit.x {hit=vec3f(stick,1,0);}
        let tilt=fxRotate(-0.57*sin(2.41*t-0.81*f));
        let local=p-bulb;
        let point=vec3f(tilt*local.xy,local.z);
        let r=length(point.xz);
        let b=atan2(point.z,point.x);
        let u=clamp((-point.y+0.025)/0.112,0.0,1.0);
        let radius=0.042+0.011*sin(u*4.74)+0.035*u*u*u+0.004*u*u*cos(b*6.0);
        let shell=max(abs(r-radius)-0.0038,max(point.y-0.027,-point.y-0.078+0.011*cos(6.0*b)));
        let top=max(length(point-vec3f(0,0.014,0))-0.045,-point.y+0.021);
        let petal=min(shell*0.63,top);
        if petal<hit.x {hit=vec3f(petal,2,u);}
        let thread=fxRod(point,vec3f(0,0.016,0),vec3f(0,-0.084,0))-0.0029;
        let pearl=length(point+vec3f(0,0.086,0))-0.018;
        if min(pearl,thread)<hit.x {hit=vec3f(min(pearl,thread),3,f);}
    }
    let fan=fxFold(fxRotate(0.11)*(p.xz+vec2f(0.078,0)),6.0);
    let u=fan.x/0.242;
    let azimuth=atan2(p.z,p.x+0.078);
    let peak=0.121+0.038*sin(azimuth*2.0);
    let y=0.006+peak*sin(u*2.44)-0.29*abs(fan.y)+0.013*u*sin(3.11*t+azimuth);
    let leaf=max(max(-u,u-1.0)*0.18,max(abs(p.y-y)-0.004,abs(fan.y)-0.045*sin(3.14*u)));
    if leaf<hit.x {hit=vec3f(leaf,4,fan.y);}
    return hit;
}

fn lilies(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let ivory=vec3f(0.96,0.86,1.0);
    let blue=vec3f(0.21,0.57,1.0);
    let gold=vec3f(1.0,0.65,0.21);
    var color=fxFloor(ro,rd,vec3f(0.071,0.064,0.21),0.33);
    let region=boxRange(ro,rd,vec3f(-0.415,0,-0.287),vec3f(0.407,0.711,0.293));
    var z=region.x;
    var stop=5.0;
    for(var i=0;i<118 && z<region.y;i++){
        let p=ro+rd*z;
        let m=flower(p,t);
        if m.x<0.00049{
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*flower(p+e.xyy,t).x+e.yyx*flower(p+e.yyx,t).x
                   +e.yxy*flower(p+e.yxy,t).x+e.xxx*flower(p+e.xxx,t).x);
            let light=0.39+0.63*max(0.0,dot(n,normalize(vec3f(-0.47,0.73,0.58))));
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.1);
            let dirt=fbm3(p*91.0);
            color=vec3f(0.081,0.61,0.34)*light+vec3f(0.38,0.49,0.13)*dirt*0.51;
            if m.y==2.0 {
                let tint=mix(vec3f(0.26,0.114,0.79),ivory,m.z);
                color=tint*(0.44+0.53*light)+ivory*0.51*rim;
                if m.z>0.704 && m.z<0.754 {color=fxBrass(n,rd,gold);}
                color+=blue*fxGlow(m.z-0.82,0.040)*0.52;
            }
            if m.y==3.0 {color=gold*(1.04+0.44*sin(4.2*t+m.z))+0.35*rim;}
            if m.y==4.0 {color+=vec3f(0.21,0.63,0.27)*fxGlow(m.z,0.0016);}
            color+=ivory*0.25*rim;
            stop=z;
            break;
        }
        z+=m.x*0.59;
    }
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.001);
    for(var j=0;j<5;j++){
        let f=f32(j);
        let age=fract(0.71*t-f*0.20);
        let start=t-age/0.71;
        let knot=bellPos(f,start);
        let swing=0.57*sin(2.41*start-0.81*f);
        let release=knot+vec3f(0.086*sin(swing),-0.086*cos(swing),0.0);
        let point=release+vec3f(0.041*cos(3.1*f)*age,-release.y*age*age,0.04*age);
        let drop=point-ro;
        if dot(drop,rd)<stop {
            color+=mix(gold,blue,age)*fxGlow(fxRay(drop,rd),0.008)*(0.72+0.45*age);
            color+=ivory*0.55*fxStar(drop,rd,0.0057);
            let streak=fxTrail(vec3f(0),rd,drop,drop+vec3f(0,0.084*age,0));
            color+=blue*0.61*fxGlow(streak.x,0.0024)*(1.0-streak.y);
        }
        let last=start-1.0/0.71;
        let fromStem=bellPos(f,last);
        let oldSwing=0.57*sin(2.41*last-0.81*f);
        let impact=fromStem.xz+vec2f(0.086*sin(oldSwing)+0.041*cos(3.1*f),0.04);
        if ground<stop && ground>0.0 {
            let r=length((ro+ground*rd).xz-impact);
            color+=blue*(fxGlow(r-age*0.207,0.0028)+0.52*fxGlow(r-age*0.15,0.0018))*(1.0-age*age);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let jitter=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(lilies(ro,normalize(rd+jitter),t)+lilies(ro,normalize(rd-jitter),t));
}
