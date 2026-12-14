fn instrument(p:vec3f,extension:f32)->vec2f {
    let pivot=vec3f(0.136,0.231,0);
    let a=normalize(vec3f(-0.816,0.578,0.117));
    let along=dot(p-pivot,a);
    let axis=length(p-pivot-along*a);
    let leg=fxFold(p.xz-vec2f(pivot.x,0),3.0);
    let bottom=vec3f(0.148,0.009,0);
    let legP=vec3f(leg.x,p.y,leg.y);
    let shaft=fxRod(legP,bottom,vec3f(0,0.215,0));
    let tripod=shaft-0.011;
    let foot=length(legP-bottom)-0.015;
    let joint=length(p-pivot+vec3f(0,0.041,0))-0.047;
    var result=vec2f(tripod,1);
    let ring=min(foot,joint);
    if ring<result.x {result=vec2f(ring,2);}
    // Three concentric sections extend from a sliding eye tube.
    let eyepiece=max(axis-0.022,abs(along+0.128)-0.073);
    let first=max(axis-0.042,abs(along+0.036)-0.089);
    let reach=0.061+0.033*extension;
    let second=max(axis-0.057,abs(along-reach)-0.062);
    let tube=min(first,second);
    if tube<result.x {result=vec2f(tube,3);}
    let rim=min(max(axis-0.029,abs(along+0.19)-0.008),max(axis-0.049,abs(along+0.12)-0.011));
    let front=max(axis-0.068,abs(along-reach-0.055)-0.011);
    let back=max(axis-0.06,abs(along-reach+0.061)-0.009);
    let collars=min(eyepiece,min(rim,min(front,back)));
    if collars<result.x {result=vec2f(collars,2);}
    let lens=max(axis-0.054,abs(along-reach-0.067)-0.004);
    if lens<result.x {result=vec2f(lens,4);}
    return result;
}

fn starGlass(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.32*sin(0.81*time));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let unfold=0.5+0.5*cos(1.78*time);
    let pivot=vec3f(0.136,0.231,0);
    let forward=normalize(vec3f(-0.816,0.578,0.117));
    let orange=vec3f(1.0,0.54,0.13);
    let blue=vec3f(0.13,0.65,1.0);
    var c=fxFloor(ro,rd,vec3f(0.036,0.071,0.154),0.369);
    let box=boxRange(o,d,vec3f(-0.096,-0.004,-0.226),vec3f(0.352,0.438,0.226));
    var t=box.x;
    var end=8.0;
    for(var i=0;i<81 && t<box.y;i++){
        let q=o+d*t;
        let hit=instrument(q,unfold);
        if hit.x<0.00047 {
            end=t;
            let e=vec2f(0.0009,-0.0009);
            let n=normalize(e.xyy*instrument(q+e.xyy,unfold).x+e.yxy*instrument(q+e.yxy,unfold).x+e.yyx*instrument(q+e.yyx,unfold).x+e.xxx*instrument(q+e.xxx,unfold).x);
            c=fxBrass(n,d,orange);
            if hit.y<1.5 {c=vec3f(0.37,0.137,0.039)*(0.61+noise3(q*99))*saturate(0.68+0.48*n.x);}
            if hit.y==3 {
                let pattern=0.5+0.5*sin(dot(q-pivot,forward)*428.0);
                c=fxBrass(n,d,vec3f(0.046,0.256,0.32))+orange*smoothstep(0.932,0.999,pattern)*0.29;
            }
            if hit.y>3.5 {
                let normal=normalize(q-pivot-forward*0.092);
                let glass=fxBrass(normal,d,blue);
                c=mix(blue*0.81,glass,0.46)+vec3f(0.42,0.65,0.79)*fxGlow(length(q-pivot-forward*(0.128+0.033*unfold))-0.047,0.002);
            }
            break;
        }
        t+=hit.x*0.88;
    }
    let lens=pivot+forward*(0.131+0.033*unfold);
    let world=pivot+forward*(0.424+0.031*unfold);
    let radius=0.088+0.013*unfold;
    let ball=fxBall(o-world,d,radius);
    if ball.x<ball.y && ball.x<end {
        end=ball.x;
        let n=normalize(o+d*end-world);
        let spin=fxRotate(0.74*time)*n.xz;
        let storm=fbm3(vec3f(spin.x,n.y*4.0,spin.y)*4.6);
        let bands=sin((n.y+0.21*n.x)*28+5.7*storm);
        let tint=mix(vec3f(0.27,0.135,0.52),vec3f(0.98,0.64,0.28),smoothstep(-0.95,0.81,bands));
        c=tint*(0.33+0.89*saturate(dot(n,normalize(vec3f(-0.6,0.73,0.57)))))+vec3f(0.27*storm);
    }
    let ringN=normalize(vec3f(0.36,1,0.26+0.32*sin(time*0.91)));
    let ringT=fxPlane(o-world,d,ringN,0.0);
    if ringT>0.0 && ringT<end {
        let disk=length(o+d*ringT-world)/radius;
        let band=smoothstep(1.18,1.27,disk)*(1.0-smoothstep(1.59,1.64,disk));
        c+=orange*(band*(0.57+0.32*cos(disk*81))+fxGlow(disk-1.748,0.015)*0.52);
    }
    c+=blue*fxGlow(fxRay(o-world,d)-radius,0.0036)*0.65;
    let beam=fxTrail(o,d,lens,world);
    if beam.z<end {
        c+=blue*(fxGlow(beam.x,0.006)*0.77+0.19*fxGlow(beam.x,0.037+0.058*beam.y));
        c+=blue*fxStar(lens-o,d,0.013);
    }
    for(var j=0;j<34;j++){
        let idx=f32(j);
        let theta=idx*2.4+0.59*time;
        let h=hash21(vec2f(idx,0.07));
        let drift=fxPolar(theta)*0.16;
        let p=world+vec3f(drift.x,(h-0.5)*0.325,drift.y);
        if dot(p-o,d)<end {c+=mix(blue,orange,h)*fxStar(o-p,d,0.0031)*(0.65+0.32*cos(idx+time*2));}
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let du=0.252*(dpdx(rd)+dpdy(rd));
    return 0.5*(starGlass(ro,normalize(rd+du),time)+starGlass(ro,normalize(rd-du),time));
}
