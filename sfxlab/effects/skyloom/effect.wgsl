// The shuttle, the advancing selvage and each free warp thread share one
// surface so the thread stays attached as the emerging cloth ripples.
fn woven(x:f32,y:f32,t:f32)->f32 {
    return (0.012*sin(24.0*x+9.0*y+t*1.72)+0.013*sin(16.0*y-t*2.21))*sin((y-0.071)*5.6);
}

fn weft(t:f32)->f32 {
    return 0.134+0.457*smoothstep(-0.89,0.86,-cos(1.05*t-0.07));
}

fn weaver(p:vec3f,t:f32)->vec2f {
    let u=abs(p.x);
    let end=weft(t);
    let x=0.20*sin(t*7.03);
    let post=fxBox(vec3f(u-0.272,p.y-0.33,p.z),vec3f(0.018,0.289,0.022))-0.007;
    let foot=fxBox(vec3f(u-0.272,p.y-0.023,p.z),vec3f(0.049,0.014,0.101))-0.007;
    let reel=max(abs(p.x)-0.333,length(vec2f(abs(p.y-0.35)-0.265,p.z))-0.029);
    let collar=length(vec2f(abs(u-0.256)-0.032,length(vec2f(abs(p.y-0.35)-0.265,p.z))-0.029))-0.011;
    let cap=length(vec3f(u-0.272,p.y-0.685,p.z))-0.031;
    let crown=max(abs(p.y-0.646)-0.012,length(vec2f(u-0.272,p.z))-0.038);
    let q=p-vec3f(x,end,woven(x,end,t)+0.036);
    let shuttle=(dot(abs(q),vec3f(0.41,1.0,0.80))-0.033)*0.71;
    let gem=length(vec3f(u-0.272,p.y-0.685,p.z-0.024))-0.014;
    let oak=min(post,reel);
    let gold=min(min(min(cap,crown),foot),min(collar,shuttle));
    var hit=select(vec2f(oak,1),vec2f(gold,2),gold<oak);
    let radius=length(vec2f(q.y,q.z));
    let threadEye=max(abs(q.x)-0.013,radius-0.032);
    let lum=min(gem,threadEye);
    if lum<hit.x {hit=vec2f(lum,3);}
    let paper=max(max(abs(p.x)-0.216,max(p.y-end,0.082-p.y)),abs(p.z-woven(p.x,p.y,t))-0.002);
    if paper<hit.x {hit=vec2f(paper*0.66,4);}
    return hit;
}

fn brocade(p:vec3f,t:f32)->vec3f {
    let q=vec2f(p.x,p.y-0.337);
    let r=length(q);
    let angle=atan2(q.y,q.x);
    let foreshortening=cos(24.0*p.x+9.0*p.y+t*1.72);
    let threads=0.80+0.08*cos(p.x*698.0)+0.08*cos(p.y*701.0);
    let tint=mix(vec3f(0.054,0.068,0.29),vec3f(0.44,0.14,0.61),0.49+0.40*foreshortening);
    var result=tint*threads;
    let rot=fxFold(q,8.0);
    let spoke=abs(rot.x*0.32+abs(rot.y)-0.037);
    let compass=max(spoke,0.028-rot.x);
    let diamond=abs(abs(abs(q.x)-0.182)+abs(fract(q.y*22.0)-0.5)/22.0-0.016);
    let trim=abs(abs(q.x)-0.205);
    let brass=vec3f(1.0,0.62,0.23);
    let drawing=min(min(compass,diamond),min(trim,abs(r-0.134)));
    result=mix(result,brass*threads,1.0-smoothstep(0.0014,0.0038,drawing));
    let light=fxGlow(r-0.027,0.0039)+fxGlow(r-0.119,0.0017)+fxGlow(r,0.011);
    let shine=1.0+0.33*cos(11*angle+4*t);
    result+=vec3f(0.19,0.82,0.97)*light*shine;
    result+=vec3f(0.98,0.42,0.11)*fxGlow(p.y-weft(t),0.0045)*0.9;
    return result;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let a=fxRotate(0.35+0.11*cos(1.8*t));
    let u=a*ro.xz;
    let v=a*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let span=boxRange(o,d,vec3f(-0.36,0,-0.114),vec3f(0.36,0.73,0.114));
    let light=vec3f(0.11,0.79,1);
    let amber=vec3f(1.0,0.54,0.13);
    var color=fxFloor(ro,rd,vec3f(0.10,0.057,0.16),0.32);
    var solid=5.0;
    var dist=span.x;
    for(var i=0;i<107 && dist<span.y;i++){
        let p=o+dist*d;
        let hit=weaver(p,t);
        if hit.x<0.00045 {
            solid=dist;
            if hit.y==4 { color=brocade(p,t); break; }
            let e=vec2f(0.00064,-0.00064);
            let n=normalize(e.xyy*weaver(p+e.xyy,t).x+e.yxy*weaver(p+e.yxy,t).x
                 +e.yyx*weaver(p+e.yyx,t).x+e.xxx*weaver(p+e.xxx,t).x);
            let grain=0.63+0.32*noise3(p*vec3f(258,20,130));
            color=fxBrass(n,d,select(vec3f(0.36,0.116,0.043)*grain,amber,hit.y>1));
            if hit.y==1 && p.y>0.137 && p.y<0.57 {
                let knot=abs(abs(abs(p.x)-0.272)+0.52*abs(fract(p.y*12.0)-0.5)/12.0-0.013);
                color+=amber*0.72*fxGlow(knot,0.0011);
            }
            if hit.y==3.0 {color=light*1.26;}
            break;
        }
        dist+=hit.x*0.84;
    }
    let height=weft(t);
    let endX=0.20*sin(t*7.03);
    let shuttle=vec3f(endX,height,woven(endX,height,t)+0.036);
    if dot(shuttle-o,d)<solid+0.033 {color+=light*fxStar(shuttle-o,d,0.015)*0.8;}
    for(var i=0;i<28;i++){
        let x=-0.211+f32(i)*0.01563;
        let free=fxTrail(o,d,vec3f(x,height,woven(x,height,t)),vec3f(x,0.618,0));
        if free.z<solid {
            let tint=select(light,amber,(i%4)<2);
            color+=tint*fxGlow(free.x,0.0015)*(0.42+0.22*sin(free.y*9+t*5+f32(i)*0.9));
        }
    }
    for(var i=0;i<16;i++){
        let k=f32(i);
        let age=fract(t*2.4+k*0.618);
        let past=t-age*0.34;
        let x=0.20*sin(past*7.03);
        let q=vec3f(x,weft(past)+age*0.081,0.039+0.034*cos(k*2.1))-o;
        if dot(q,d)<solid {color+=mix(amber,light,age)*fxStar(q,d,0.0021)*(1.0-age);}
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
