fn rabbitForm(p: vec3f, r: vec3f) -> f32 {
    return (length(p/r)-1.0)*min(min(r.x,r.y),r.z);
}

fn rabbitPose(t: f32) -> vec2f {
    let age=fract(t/4.75);
    let pop=smoothstep(0.15,0.36,age)*(1.0-smoothstep(0.76,0.92,age));
    let spring=max(0.0,age-0.31)*15.0;
    return vec2f(-0.007+0.409*pop+0.029*sin(spring*3.8)*exp(-spring),pop);
}

fn conjuring(p: vec3f, time: f32, lift: vec2f) -> vec2f {
    let r=length(p.xz);
    let ring=abs(r-0.14+0.085*(p.y-0.165))-0.012;
    let hat=max(ring,abs(p.y-0.152)-0.119);
    let floorHat=max(r-0.154,abs(p.y-0.036)-0.009);
    let brim=max(abs(r-0.187)-0.065,abs(p.y-0.274)-0.008)-0.004;
    var out=vec2f(min(hat,min(brim,floorHat)),1);
    let gold=min(length(vec2f(r-0.255,p.y-0.274))-0.006,
                 length(vec2f(r-0.154,abs(p.y-0.167)-0.093))-0.006);
    let band=max(abs(p.y-0.221)-0.029,abs(r-0.15)-0.012);
    let jewel=dot(vec3f(abs(p.x),abs(p.y-0.224),abs(p.z-0.159)),vec3f(0.55,0.72,0.83))-0.022;
    if band<out.x {out=vec2f(band,2);}
    if min(gold,jewel)<out.x {out=vec2f(min(gold,jewel),3);}

    let q=vec3f(abs(p.x),p.y-lift.x,p.z);
    // Ears twitch independently with a small phase change across the head.
    let twitch=0.20+0.125*sin(time*5.6+sign(p.x));
    let e=fxRotate(twitch)*(q.xy-vec2f(0.043,0.077));
    let ear=rabbitForm(vec3f(e.x,e.y-0.072,p.z+0.011),vec3f(0.030,0.117,0.024));
    let innerEar=rabbitForm(vec3f(e.x,e.y-0.071,p.z-0.004),vec3f(0.019,0.093,0.015));
    let head=rabbitForm(q,vec3f(0.111,0.103,0.098));
    let body=rabbitForm(q+vec3f(0,0.116,0.014),vec3f(0.087,0.12,0.090));
    let cheek=length(q-vec3f(0.026,-0.027,0.091))-0.031;
    let arm=fxRod(q,vec3f(0.061,-0.105,0.033),vec3f(0.077,-0.090,0.123))-0.023;
    let paw=min(arm,rabbitForm(q-vec3f(0.076,-0.091,0.135),vec3f(0.029,0.026,0.044)));
    let bunny=max(max(0.283-p.y,0.01-lift.y),min(min(head,body),min(min(ear,cheek),paw)));
    if bunny<out.x {out=vec2f(bunny,4);}
    let nose=rabbitForm(q-vec3f(0,-0.012,0.121),vec3f(0.014,0.009,0.008));
    let eye=rabbitForm(q-vec3f(0.047,0.012,0.087),vec3f(0.014,0.019,0.01));
    if min(innerEar,nose)<out.x && p.y>0.284 {out=vec2f(min(innerEar,nose),5);}
    if eye<out.x && p.y>0.284 {out=vec2f(eye,6);}
    return out;
}

fn rabbitRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let rot=fxRotate(0.59*sin(1.47*time));
    let u=rot*ro.xz;
    let v=rot*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let gold=vec3f(1.0,0.67,0.25);
    let coral=vec3f(0.92,0.09,0.32);
    let lift=rabbitPose(time);
    let bound=boxRange(o,d,vec3f(-0.268,0.0,-0.268),vec3f(0.268,0.704,0.268));
    var color=fxFloor(ro,rd,vec3f(0.22,0.067,0.13),0.28);
    var depth=8.0;
    var t=bound.x;
    for(var i=0;i<109 && t<bound.y;i++) {
        let p=o+d*t;
        let dist=conjuring(p,time,lift);
        if dist.x<0.0004 {
            depth=t;
            let e=vec2f(0.00045,-0.00045);
            let n=normalize(e.xyy*conjuring(p+e.xyy,time,lift).x+e.yyx*conjuring(p+e.yyx,time,lift).x+
                            e.yxy*conjuring(p+e.yxy,time,lift).x+e.xxx*conjuring(p+e.xxx,time,lift).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.67,1.0,0.62))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.8);
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.46,0.6,0.84)))),34.0);
            let fuzz=noise3(p*247.0);
            let ao=0.21+0.79*smoothstep(0.279,0.345,p.y);
            if dist.y<1.5 {
                color=vec3f(0.069,0.046,0.143)*(0.94+0.76*key+0.33*fuzz)+rim*vec3f(0.32,0.16,0.44);
                if p.y>0.25 {
                    let a=fxFold(p.xz,14.0);
                    let stamp=abs(abs(a.x-0.204)+abs(a.y)-0.011);
                    color+=gold*0.41*fxGlow(stamp,0.0021);
                }
            } else if dist.y<2.5 {
                color=coral*(0.52+0.54*key)+0.11*rim+0.16*shine;
            } else if dist.y<3.5 {
                color=fxBrass(n,d,gold);
            } else if dist.y<5.5 {
                let fur=select(vec3f(0.91,0.88,1.0),vec3f(1.0,0.43,0.53),dist.y>4.5);
                color=fur*(0.53+0.48*key+0.086*fuzz)*ao+0.20*rim;
            } else {
                color=vec3f(0.024,0.024,0.055)+vec3f(0.85)*shine+0.14*rim;
            }
            break;
        }
        t+=dist.x*0.81;
    }
    if lift.x>0.34 {
        for(var k=0; k<6; k++){
            let side=select(-1.0,1.0,k>=3);
            let strand=f32(k%3)-1.0;
            let start=vec3f(side*0.036,lift.x-0.027,0.117);
            let end=start+vec3f(side*0.103,strand*0.017+0.004*cos(time*4.1),-0.018);
            let line=fxTrail(o,d,start,end);
            if line.z<depth {
                color+=vec3f(0.95,0.78,0.83)*0.51*fxGlow(line.x,0.00092)*(1.0-0.54*line.y);
            }
        }
    }
    for(var j=0;j<62;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f,2.4));
        let age=fract(0.416*time+f*0.618034);
        let a=f*2.497+age*1.26;
        let q=fxPolar(a)*(0.129+age*(0.177+0.085*seed));
        let h=0.282+(1.11+0.394*seed)*age-1.68*age*age;
        let offset=vec3f(q.x,h,q.y)-o;
        if dot(offset,d)>depth || h<0.04 {continue;}
        let fade=smoothstep(0.04,0.21,h)*sin(3.14159*age);
        let c=select(select(gold,coral,j%3==0),vec3f(0.18,0.84,1.0),j%3==1);
        if j%4==0 {color+=c*fade*fxStar(offset,d,0.0036);}
        else {
            let theta=age*12.0+f;
            let b=fxPolar(theta)*0.007;
            let s=fxTrail(o,d,o+offset-vec3f(b,0),o+offset+vec3f(b,0));
            color+=c*fade*fxGlow(s.x,0.0027);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(rabbitRay(ro, normalize(rd+offset), time) + rabbitRay(ro, normalize(rd-offset), time));
}
